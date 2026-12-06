# Testing

> 10 REM PHPUNIT HAS ASSERTIONS. WE HAVE CURL AND GREP.

## Locally

Needs `bash`, `bwbasic`, `socat` and `curl`.

```bash
./gosubtisan test
TEST_PORT=8123 ./gosubtisan test   # if 8099 is busy
```

`tests/run.sh` builds the app, starts socat on `127.0.0.1:${TEST_PORT:-8099}`, runs
the checks and kills the server on exit. Each check is one line:

```bash
it "output is HTML-escaped"  "/hello?name=%3Cscript%3E" 200 'HELLO, &lt;script&gt;!'
#   description               URL                        status  expected substring
```

Current suite, 21 tests:

```
RUN
  PASS home page loads
  PASS app name has a sane default
  PASS users index lists users
  PASS route parameters work
  PASS missing model is a 404
  PASS unknown route is a 404
  PASS output is HTML-escaped
  PASS query strings are URL-decoded
  PASS api index returns json
  PASS api show returns json
  PASS api 404 returns json
  PASS trailing slash is tolerated
  PASS metrics speak prometheus
  PASS metrics label routes, not paths
  PASS metrics count the 404s too
  PASS metrics know the uptime
  PASS metrics have a histogram
  PASS metrics count local variables
  PASS metrics content type is what Prometheus expects
  PASS 10 GOTO 10 redirects to itself
  PASS security headers are present

21 PASSED, 0 FAILED
READY.
```

A failure prints `?TEST FAILED ERROR` and exits 1.

## Without bwBASIC (macOS, Windows)

```bash
docker compose build
docker run --rm laravel-basic-app ./gosubtisan test
```

## GitHub Actions

`.github/workflows/tests.yml` runs on every push and pull request, with two jobs:

| Job | What it does |
|---|---|
| `run` | Installs `bwbasic` and `socat` on `ubuntu-latest` and runs `./gosubtisan test` |
| `docker` | Builds the image, runs the tests inside it, then starts the read-only compose stack, checks `/users` and checks that the log file is not empty |

If someone breaks the Dockerfile, the second job turns red. That is the point.
