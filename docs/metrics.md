# Metrics

> 10 PRINT "PROMETHEUS, MEET 1964"

`GET /metrics` answers in the Prometheus text format (0.0.4), and it is written in BASIC:
`app/Http/Controllers/MetricsController.BAS`, lines 24000-24999.

```
$ curl -s localhost:8000/metrics
# HELP laravel_basic_build_info Version, interpreter and environment. Always 1, like the first line of a program.
# TYPE laravel_basic_build_info gauge
laravel_basic_build_info{version="1.1.0",interpreter="bwBASIC",env="production"} 1
# TYPE laravel_basic_uptime_seconds gauge
laravel_basic_uptime_seconds 1
# TYPE laravel_basic_http_requests_total counter
laravel_basic_http_requests_total{method="GET",route="/users",status="200"} 1
laravel_basic_http_requests_total{method="GET",route="/users/{id}",status="200"} 1
laravel_basic_http_requests_total{method="GET",route="(unmatched)",status="404"} 1
laravel_basic_http_requests_total{method="GET",route="/api/users",status="200"} 1
# TYPE laravel_basic_http_request_duration_milliseconds histogram
laravel_basic_http_request_duration_milliseconds_bucket{le="50"} 3
laravel_basic_http_request_duration_milliseconds_bucket{le="100"} 4
laravel_basic_http_request_duration_milliseconds_bucket{le="+Inf"} 4
laravel_basic_http_request_duration_milliseconds_sum 164
laravel_basic_http_request_duration_milliseconds_count 4
laravel_basic_source_lines 471
laravel_basic_local_variables 0
```

(Trimmed. The real output has every `# HELP` line and every bucket.)

![curl /metrics, real output](screenshots/metrics.png)

## What you get

| Metric | Type | What it is |
|---|---|---|
| `laravel_basic_build_info{version,interpreter,env}` | gauge | Always 1 |
| `laravel_basic_start_time_seconds` | gauge | When `./gosubtisan serve` started, Unix time |
| `laravel_basic_uptime_seconds` | gauge | Seconds since then |
| `laravel_basic_http_requests_total{method,route,status}` | counter | Requests, by route **pattern** (`/users/{id}`, never `/users/3`) |
| `laravel_basic_http_request_duration_milliseconds` | histogram | Buckets 5, 10, 25, 50, 100, 250, 500, 1000, 2500, 5000 ms |
| `laravel_basic_metrics_log_lines` | gauge | Lines in the request log |
| `laravel_basic_source_lines` | gauge | Lines in `build/APP.BAS`. The app counts itself |
| `laravel_basic_metrics_series_dropped_total` | counter | Lines that did not fit in 60 series (`DIM` is forever) |
| `laravel_basic_local_variables` | gauge | 0. It will always be 0 |

Unmatched requests are counted as `route="(unmatched)"`, so a scanner trying a thousand
URLs adds one series, not a thousand. `promtool check metrics` accepts the output and
suggests seconds instead of milliseconds. bwBASIC prints integers better than decimals,
so milliseconds it is.

## How it works

BASIC has no shared memory and no way to ask the filesystem anything, so:

1. `bootstrap/handle.sh` appends one line per request to `storage/logs/laravel-basic.log`:
   `[time] METHOD TARGET STATUS 45ms ROUTE`. The route pattern comes from BASIC itself:
   the router stores it and `framework/HTTP.BAS` writes a `ROUTE` line next to `STATUS`.
2. `handle.sh` also writes four extra lines into the request file: the current Unix time,
   when the server started (`storage/logs/.started`, written by `./gosubtisan serve`),
   the log path if it is readable and the metrics cache paths.
3. `/metrics` reads the log with `LINE INPUT`, splits each line with `INSTR`, and adds
   things up in arrays.

Parsing in BASIC is slow: about 0.4 ms per log line. So `/metrics` keeps a cache in
`storage/logs/metrics.cache` with the totals and the number of lines already counted.
The next scrape skips those lines (reading is cheap, about 40 ms per 5,000 lines) and only
parses the new ones. Measured inside the container: 2.1 s for the first scrape of a
5,000-line log, under 0.1 s for the next one.

The cache resets itself when the log gets shorter (rotation) or when the file is not
valid (a scrape interrupted halfway). If two scrapes write it at the same time, the worst
case is one full re-parse.

## Prometheus

```yaml
scrape_configs:
  - job_name: laravel-basic
    scrape_interval: 30s
    static_configs:
      - targets: ["laravel-basic:8000"]
```

## Security

`/metrics` has no authentication, like most `/metrics` endpoints. It does not expose paths,
query strings or IPs, only route patterns, methods and status codes. Still: keep it on an
internal network, or block it in your reverse proxy:

```nginx
location = /metrics { allow 10.0.0.0/8; deny all; proxy_pass http://laravel-basic:8000; }
```

Logs live in a tmpfs in the Docker setup, so a restart resets every counter. Prometheus
handles counter resets. So did the C64.
