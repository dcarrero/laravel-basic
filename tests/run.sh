#!/usr/bin/env bash
# The test suite. PHPUnit has assertions. We have curl and grep.
set -u
cd "$(dirname "$0")/.." || exit 1
PORT="${TEST_PORT:-8099}"; B="http://127.0.0.1:$PORT"; PASS=0; FAIL=0
./gosubtisan build >/dev/null || exit 1
date +%s > storage/logs/.started 2>/dev/null || true   # what serve does, so /metrics has an uptime
socat "TCP-LISTEN:$PORT,bind=127.0.0.1,reuseaddr,fork" EXEC:"$PWD/bootstrap/handle.sh" & SRV=$!
trap 'kill $SRV 2>/dev/null' EXIT; sleep 0.5

it() { # description, url, expected status, expected substring
  local body code; body=$(curl -s -w '\n%{http_code}' "$B$2"); code=${body##*$'\n'}; body=${body%$'\n'*}
  if [ "$code" = "$3" ] && grep -qF -- "$4" <<<"$body"; then PASS=$((PASS+1)); printf '  \033[32mPASS\033[0m %s\n' "$1"
  else FAIL=$((FAIL+1)); printf '  \033[31mFAIL\033[0m %s (got %s)\n' "$1" "$code"; fi
}

echo "RUN"
it "home page loads"                 /                 200 'LOAD "LARAVEL",8,1'
it "app name has a sane default"     /                 200 '<td>APP</td><td>Laravel BASIC</td>'
it "users index lists users"         /users            200 'Ada Byte'
it "route parameters work"           /users/3          200 'Amstrad CPC 464'
it "missing model is a 404"          /users/999        404 "?UNDEF'D STATEMENT ERROR IN 404"
it "unknown route is a 404"          /nope             404 "?UNDEF'D STATEMENT ERROR"
it "output is HTML-escaped"          "/hello?name=%3Cscript%3E" 200 'HELLO, &lt;script&gt;!'
it "query strings are URL-decoded"   "/hello?name=Jos%C3%A9" 200 'HELLO, José!'
it "api index returns json"          /api/users        200 '"name":"Rick Spectrum"'
it "api show returns json"           /api/users/2      200 '{"data":{"id":2'
it "api 404 returns json"            /api/users/77     404 '"message"'
it "trailing slash is tolerated"     /users/           200 'LIST USERS'
it "metrics speak prometheus"        /metrics          200 '# TYPE laravel_basic_http_requests_total counter'
it "metrics label routes, not paths" /metrics          200 'route="/users/{id}",status="200"'
it "metrics count the 404s too"      /metrics          200 'route="(unmatched)",status="404"'
it "metrics know the uptime"         /metrics          200 'laravel_basic_uptime_seconds '
it "metrics have a histogram"        /metrics          200 'laravel_basic_http_request_duration_milliseconds_bucket{le="+Inf"}'
it "metrics count local variables"   /metrics          200 'laravel_basic_local_variables 0'
ctype=$(curl -s -o /dev/null -w '%{content_type}' "$B/metrics")
if [[ "$ctype" == "text/plain; version=0.0.4"* ]]; then PASS=$((PASS+1)); echo "  PASS metrics content type is what Prometheus expects"; else FAIL=$((FAIL+1)); echo "  FAIL metrics content type ($ctype)"; fi
loc=$(curl -s -o /dev/null -w '%{redirect_url}' "$B/goto")
if [ "$loc" = "$B/goto" ]; then PASS=$((PASS+1)); echo "  PASS 10 GOTO 10 redirects to itself"; else FAIL=$((FAIL+1)); echo "  FAIL goto"; fi
hdr=$(curl -s -I "$B/")
if grep -qi 'x-content-type-options: nosniff' <<<"$hdr" && grep -qi 'content-security-policy' <<<"$hdr"; then PASS=$((PASS+1)); echo "  PASS security headers are present"; else FAIL=$((FAIL+1)); echo "  FAIL security headers"; fi

printf '\n%d PASSED, %d FAILED\n' "$PASS" "$FAIL"
if [ "$FAIL" -eq 0 ]; then echo "READY."; else echo "?TEST FAILED ERROR"; exit 1; fi
