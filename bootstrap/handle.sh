#!/usr/bin/env bash
# ------------------------------------------------------------------
#  bootstrap/handle.sh - the HTTP adapter.
#  BASIC cannot open sockets. Neither could your Commodore 64.
#  socat hands us one connection on stdin/stdout; we write the request
#  to a file, RUN the app, and turn its PRINT #9 output into HTTP.
# ------------------------------------------------------------------
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1
# .env never overrides real environment variables (so Docker's APP_DEBUG=false wins)
if [ -f .env ]; then
  while IFS='=' read -r k v; do
    [[ "$k" =~ ^[A-Z_][A-Z0-9_]*$ ]] || continue
    [ -n "${!k+x}" ] && continue
    v="${v%\"}"; v="${v#\"}"; export "$k=$v"
  done < .env
fi
LOG="storage/logs/laravel-basic.log"
# bwBASIC returns garbage for ENVIRON$ of an unset variable (it does not return ""),
# so the defaults live here, where strings still behave.
export APP_NAME="${APP_NAME:-Laravel BASIC}" APP_ENV="${APP_ENV:-production}"

reason() { case "$1" in 200) echo OK;; 302) echo Found;; 400) echo Bad Request;; 404) echo Not Found;;
  405) echo Method Not Allowed;; 414) echo URI Too Long;; 500) echo Internal Server Error;; 504) echo Gateway Timeout;; *) echo Unknown;; esac; }
esc() { sed -e 's/&/\&amp;/g' -e 's/</\&lt;/g' -e 's/>/\&gt;/g' -e 's/"/\&quot;/g'; }

send() { # status, content-type, body-file, [extra header]
  local len; len=$(wc -c < "$3" | tr -d ' ')
  printf 'HTTP/1.1 %s %s\r\n' "$1" "$(reason "$1")"
  printf 'Content-Type: %s\r\nContent-Length: %s\r\nConnection: close\r\n' "$2" "$len"
  printf 'X-Powered-By: Laravel BASIC (bwBASIC)\r\nX-Ready: READY.\r\n'
  # The serious part. Courtesy of reading opensecurity.es.
  printf "X-Content-Type-Options: nosniff\r\nX-Frame-Options: DENY\r\nReferrer-Policy: strict-origin-when-cross-origin\r\n"
  printf "Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; img-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'\r\n"
  [ -n "${4:-}" ] && printf '%s\r\n' "$4"
  printf '\r\n'
  cat "$3"
}

fail_page() { # status, title, detail
  local f="$TMP/err.html" detail=""
  if [ "${APP_DEBUG:-false}" = "true" ] && [ -n "${3:-}" ]; then detail="<pre>$(printf '%s' "$3" | esc)</pre>"; fi
  awk -v c="$1" -v t="$2" -v d="$detail" '{ gsub(/__CODE__/, c); gsub(/__TITLE__/, t); gsub(/__DETAIL__/, d); print }' \
    resources/views/errors/500.html > "$f"
  send "$1" "text/html; charset=utf-8" "$f"
  log "$1"
}

# one line per request: [time] METHOD TARGET STATUS 45ms ROUTE. /metrics reads it back.
log() { printf '[%s] %s %s %s %sms %s\n' "$(date -u +%FT%TZ)" "${method:--}" "${target:--}" "$1" "$(( ($(date +%s%N) - START) / 1000000 ))" "${route:-(unmatched)}" >> "$LOG" 2>/dev/null || true; }

START=$(date +%s%N)
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
method=""; target=""; route=""

IFS= read -r -t 10 line || exit 0
line=${line%$'\r'}
method=${line%% *}; rest=${line#* }; target=${rest%% *}
while IFS= read -r -t 10 h; do h=${h%$'\r'}; [ -z "$h" ] && break; done

[[ "$method" =~ ^[A-Z]{3,7}$ ]] && [[ "$target" == /* ]] || { fail_page 400 "?SYNTAX ERROR IN REQUEST"; exit 0; }
[ ${#target} -le 2000 ] || { fail_page 414 "?STRING TOO LONG ERROR"; exit 0; }
[ "$method" = "HEAD" ] && method_is_head=1 || method_is_head=0
[ "$method" = "HEAD" ] && method="GET"

path=${target%%\?*}; query=""
[[ "$target" == *\?* ]] && query=${target#*\?}
[ "$path" != "/" ] && path=${path%/}

# the request file: method, path, query, now, server start, log, metrics cache in, metrics cache out.
# Empty means "not available". BASIC cannot ask the filesystem, so we ask for it.
CACHE="storage/logs/metrics.cache"
logpath=""; [ -r "$LOG" ] && logpath="$LOG"
cachein=""; [ -r "$CACHE" ] && cachein="$CACHE"
cacheout=""; [ -w storage/logs ] && cacheout="$CACHE"
printf '%s\n%s\n%s\n%s\n%s\n%s\n%s\n%s\n' "$method" "$path" "$query" "$(date +%s)" \
  "$(cat storage/logs/.started 2>/dev/null)" "$logpath" "$cachein" "$cacheout" > "$TMP/request"
out=$(LB_REQUEST="$TMP/request" LB_RESPONSE="$TMP/response" timeout "${APP_TIMEOUT:-5}" bwbasic build/APP.BAS </dev/null 2>&1); rc=$?

if [ $rc -eq 124 ]; then fail_page 504 "?BREAK IN LINE ${APP_TIMEOUT:-5}000" "Execution exceeded ${APP_TIMEOUT:-5}s. Someone wrote 10 GOTO 10."; exit 0; fi
if grep -q 'ERROR in line' <<<"$out" || ! grep -qx 'BODY' "$TMP/response" 2>/dev/null; then
  fail_page 500 "?SYNTAX ERROR" "$(grep -m1 'ERROR' <<<"$out")"; exit 0
fi

status=$(sed -n 's/^STATUS //p;/^BODY$/q' "$TMP/response" | head -n1)
ctype=$(sed -n 's/^TYPE //p;/^BODY$/q' "$TMP/response" | head -n1)
extra=$(sed -n 's/^HEADER //p;/^BODY$/q' "$TMP/response" | head -n1)
route=$(sed -n 's/^ROUTE //p;/^BODY$/q' "$TMP/response" | head -n1)
sed '1,/^BODY$/d' "$TMP/response" > "$TMP/body"
[ "$method_is_head" -eq 1 ] && : > "$TMP/body"
send "${status:-200}" "${ctype:-text/html}" "$TMP/body" "$extra"
log "${status:-200}"
