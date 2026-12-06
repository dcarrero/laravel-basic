# gosubtisan

> 10 PRINT "ARTISAN, BUT WITH GOSUB"

`gosubtisan` is a bash script. It does not need bwBASIC or socat except for `serve` and `test`.

```
$ ./gosubtisan
Laravel BASIC 1.0.10

Usage: ./gosubtisan <command> [arguments]

  build                 Concatenate the app into build/APP.BAS and generate the dispatcher
  serve [--port 8000]   Start the development server (bash + socat + bwbasic)
  route:list            List all DATA statements that are secretly routes
  make:controller Name  Create a controller in the next free 1000-line range
  test                  Run the test suite (curl, mostly)
  bench                 Benchmark /users against bash, Python, Node and PHP (needs Docker)
  inspire               Display an inspiring quote
  about                 Display basic information. Pun intended
  renum                 Renumber all lines (not implemented: it is a breaking change)
```

All outputs below are real.

## build

Concatenates every `.BAS` file into `build/APP.BAS`, checks `@range` declarations and
writes the `ON RTN GOSUB` dispatcher. Run it after editing routes.

```
$ ./gosubtisan build
BUILD/APP.BAS: 471 LINES, 8 ROUTES. READY.
```

## serve

Runs `socat TCP-LISTEN:${APP_PORT},bind=${APP_HOST},reuseaddr,fork EXEC:bootstrap/handle.sh`.
Defaults: `127.0.0.1:8000`. The Docker image sets `APP_HOST=0.0.0.0`. If socat is missing:
`SOCAT NOT FOUND ERROR. TRY: APT INSTALL SOCAT (OR USE DOCKER)`.

## route:list

```
$ ./gosubtisan route:list
METHOD  URI                    ACTION (LINE)
GET     /                      GOSUB 20000  WelcomeController.BAS
GET     /users                 GOSUB 21000  UserController.BAS
GET     /users/{id}            GOSUB 21100  UserController.BAS
GET     /hello                 GOSUB 22000  HelloController.BAS
GET     /goto                  GOSUB 23000  GotoController.BAS
GET     /metrics               GOSUB 24000  MetricsController.BAS
GET     /api/users             GOSUB 21300  UserController.BAS
GET     /api/users/{id}        GOSUB 21200  UserController.BAS
```

## make:controller

Creates a controller from `stubs/controller.stub` in the next free 1000-line range.
The name must match `^[A-Z][A-Za-z0-9]*Controller$`.

```
$ ./gosubtisan make:controller PingController
CONTROLLER CREATED: app/Http/Controllers/PingController.BAS (LINES 25000-25999)
ADD A ROUTE:  DATA "GET", "/your-uri", 25000
READY.
```

Past line 63000 it answers `OUT OF MEMORY ERROR. LINE NUMBERS STOP AT 63999. TIME FOR MICROSERVICES`.

## test

Builds, starts socat on `127.0.0.1:${TEST_PORT:-8099}` and runs `tests/run.sh`.
See [testing.md](testing.md).

## bench

Starts `bench/docker-compose.yml` (Laravel BASIC, bash + socat, Python, Node and PHP),
hammers `GET /users` with hey from a sixth container and prints one table per concurrency.
Needs Docker. Results and method: [benchmark.md](benchmark.md).

```
$ ./gosubtisan bench
  run 1  c=1   Laravel BASIC                  33.8 req/s  p50   29.10 ms
  ...
| Laravel BASIC | 32 (30-34) | 31.6 | 30.1 | 39.8 | 54.9 | 3088 | 0 |
  ...
  READY.
```

## inspire

```
$ ./gosubtisan inspire
If it works, do not RENUM it.
```

## about

```
$ ./gosubtisan about

  Laravel BASIC ........................................ 1.0.10
  Interpreter ......................... bwBASIC (Bywater BASIC)
  Routes ......................................... 7
  Local variables ................................ 0
  Learn programming (es) ......... https://www.programacion.net/
  Learn security (es) ................. https://opensecurity.es/
```

## renum

```
$ ./gosubtisan renum
?RENUM IS A BREAKING CHANGE ERROR. EVERY GOTO IN THE UNIVERSE WOULD BREAK
READY.
```

Exit code 1. This is a feature.
