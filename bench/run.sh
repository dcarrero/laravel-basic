#!/usr/bin/env bash
# bench/run.sh - runs inside the loader container (Debian + hey).
# GET /users on every contender, no keep-alive (Laravel BASIC closes every connection,
# so everybody does), for BENCH_DURATION per run, at each concurrency, BENCH_RUNS times.
# Prints the median of the runs and the min-max of req/s, so you can see the noise.
set -euo pipefail
DUR="${BENCH_DURATION:-10s}"
RUNS="${BENCH_RUNS:-3}"
read -r -a CONC <<< "${BENCH_CONCURRENCY:-1 4 16}"
TARGETS=(
  "Laravel BASIC|http://basic:8000/users"
  "bash + socat (no BASIC)|http://bash:8000/users"
  "Python 3.14 http.server|http://python:8000/users"
  "Node.js 24 http|http://node:8000/users"
  "PHP 8.5 php -S|http://php:8000/users"
)
RAW="/results/raw-$(date -u +%Y%m%dT%H%M%SZ).tsv"

for t in "${TARGETS[@]}"; do
  url=${t#*|}
  for _ in $(seq 1 60); do curl -fsS -o /dev/null "$url" && break; sleep 1; done
  curl -fsS -o /dev/null "$url" || { echo "?DEVICE NOT PRESENT ERROR: $url"; exit 1; }
done

printf 'name\tc\trun\trps\tavg_ms\tp50_ms\tp95_ms\tp99_ms\tok\tbad\tbytes\n' > "$RAW"
for run in $(seq 1 "$RUNS"); do
  for c in "${CONC[@]}"; do
    for t in "${TARGETS[@]}"; do
      name=${t%%|*}; url=${t#*|}
      hey -n 20 -c 2 -disable-keepalive "$url" >/dev/null   # warm up
      out=$(hey -z "$DUR" -c "$c" -disable-keepalive "$url")
      bytes=$(curl -fsS "$url" | wc -c)
      awk -v n="$name" -v c="$c" -v r="$run" -v b="$bytes" '
        BEGIN { p50 = p95 = p99 = -1 }   # hey skips a percentile when there are too few samples
        /Requests\/sec:/ { rps = $2 }
        /Average:/ && !avg { avg = $2 * 1000 }
        /^ *50% in/ { p50 = $3 * 1000 } /^ *95% in/ { p95 = $3 * 1000 } /^ *99% in/ { p99 = $3 * 1000 }
        /^ *\[200\]/ { ok = $2 } /^ *\[[0-9]+\]/ && !/\[200\]/ { bad += $2 } /Error distribution/ { err = 1 } err && /^ *\[[0-9]+\]/ { bad += $2 }
        END { printf "%s\t%s\t%s\t%.1f\t%.2f\t%.2f\t%.2f\t%.2f\t%d\t%d\t%d\n", n, c, r, rps, avg, p50, p95, p99, ok, bad, b }' <<< "$out" >> "$RAW"
      tail -n1 "$RAW" | awk -F'\t' '{ printf "  run %s  c=%-3s %-26s %8s req/s  p50 %7s ms\n", $3, $2, $1, $4, $6 }'
    done
  done
done

# one table per concurrency: median of the runs, and the min-max of req/s
awk -F'\t' 'NR > 1 { print $2 }' "$RAW" | sort -n | uniq > /tmp/cs
printf '\n  GET /users, no keep-alive, %s x %s runs, median of runs\n' "$DUR" "$RUNS"
while read -r c; do
  printf '\n| Concurrency %s | req/s (min-max) | avg ms | p50 ms | p95 ms | p99 ms | bytes | non-200 |\n|---|---:|---:|---:|---:|---:|---:|---:|\n' "$c"
  awk -F'\t' -v c="$c" 'NR > 1 && $2 == c' "$RAW" | awk -F'\t' '
    { k = $1; if (!(k in n)) ord[++m] = k; n[k]++; for (i = 4; i <= 8; i++) v[k, i, n[k]] = $i; bad[k] += $10; b[k] = $11 }
    function med(k, i,   cnt, a, j, x, y, t) { cnt = n[k]; for (j = 1; j <= cnt; j++) a[j] = v[k, i, j] + 0
      for (x = 1; x <= cnt; x++) for (y = x + 1; y <= cnt; y++) if (a[y] < a[x]) { t = a[x]; a[x] = a[y]; a[y] = t }
      return (cnt % 2) ? a[(cnt + 1) / 2] : (a[cnt / 2] + a[cnt / 2 + 1]) / 2 }
    function ext(k, want,   j, r) { r = v[k, 4, 1] + 0; for (j = 2; j <= n[k]; j++) { if (want == "min" && v[k, 4, j] + 0 < r) r = v[k, 4, j] + 0; if (want == "max" && v[k, 4, j] + 0 > r) r = v[k, 4, j] + 0 } return r }
    function f(x) { return x < 0 ? "n/a" : sprintf("%.1f", x) }
    END { for (j = 1; j <= m; j++) { k = ord[j]
      printf "| %s | %.0f (%.0f-%.0f) | %s | %s | %s | %s | %d | %d |\n", k, med(k, 4), ext(k, "min"), ext(k, "max"), f(med(k, 5)), f(med(k, 6)), f(med(k, 7)), f(med(k, 8)), b[k], bad[k] } }'
done < /tmp/cs
printf '\n  RAW: %s\n  READY.\n' "${RAW#/}"
