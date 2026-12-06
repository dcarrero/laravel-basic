# Architecture

> 10 REM HOW A URL BECOMES A LINE NUMBER

Laravel BASIC has no PHP, no daemon and no state. Every request starts a fresh
BASIC interpreter, runs about 300 lines and exits. Share-nothing, the way 1964 intended.

## The trip of one request

```
browser ──TCP──► socat (TCP-LISTEN, fork)
                   │  one process per connection, request on stdin
                   ▼
                 bootstrap/handle.sh          bash: parse, validate, limit
                   │  writes METHOD / PATH / QUERY (+ time, log paths) to $TMP/request
                   │  timeout ${APP_TIMEOUT:-5} bwbasic build/APP.BAS
                   ▼
                 build/APP.BAS                one file, built by ./gosubtisan build
                   10   public/INDEX.BAS      front controller
                   6000 config/APP.BAS        GOSUB 6000: load config
                   2000 framework/HTTP.BAS    GOSUB 2000: read the request file
                   1000 framework/ROUTER.BAS  GOSUB 1000: DATA statements -> RTN
                   9000 (generated)           ON RTN GOSUB 20000,21000,...
                   2xxxx app/Http/Controllers controller sets view data
                   3000 framework/VIEW.BAS    renders resources/views/*.blade.bas
                   2900 framework/HTTP.BAS    writes STATUS / TYPE / HEADER / BODY
                   ▼
                 $TMP/response  ──► handle.sh adds HTTP status line, headers,
                                     Content-Length, security headers ──► socat ──► browser
```

Nothing survives the request: `handle.sh` creates a temp dir and removes it on exit.

## What handle.sh does (the only non-BASIC part that matters)

- Reads the request line and headers with a 10 s read timeout.
- Rejects anything that is not `[A-Z]{3,7} /path` with **400** (`?SYNTAX ERROR IN REQUEST`).
- Rejects targets longer than 2000 characters with **414** (`?STRING TOO LONG ERROR`).
- Treats `HEAD` as `GET` and drops the body.
- Strips one trailing slash, so `/users/` works.
- Loads `.env` without overriding real environment variables, then sets defaults for
  `APP_NAME` and `APP_ENV` (bwBASIC returns garbage, not `""`, for unset variables).
- Kills the interpreter after `APP_TIMEOUT` seconds (default 5) and answers **504**
  `?BREAK IN LINE 5000`.
- Answers **500** `?SYNTAX ERROR` if the interpreter reports an error or never writes `BODY`.
  The detail is shown only with `APP_DEBUG=true`.
- Adds `X-Content-Type-Options`, `X-Frame-Options: DENY`, `Referrer-Policy` and a
  strict `Content-Security-Policy` to every response.
- Appends one line per request to `storage/logs/laravel-basic.log`:
  `[time] METHOD TARGET STATUS 45ms ROUTE`. The route pattern comes from BASIC, which
  writes a `ROUTE` line next to `STATUS` in the response file. `/metrics` reads the log
  back ([metrics.md](metrics.md)).

## Routes

Routes are `DATA` statements in `routes/WEB.BAS` and `routes/API.BAS`. Order is priority.

```basic
10010 DATA "GET", "/", 20000
10030 DATA "GET", "/users/{id}", 21100
15010 DATA "GET", "/api/users", 21300
```

The router (`framework/ROUTER.BAS`, lines 1000-1999) `RESTORE`s to the start of the
routes and `READ`s them until the method and pattern match. `{params}` land in `PN$()`
and `PV$()`. The match index is `RTN`.

BASIC cannot `GOSUB` a variable, so `./gosubtisan build` generates line 9000:
`ON RTN GOSUB` with one target per route. That line is the whole service container.
No match means `RTN = 0` and the 404 handler at line 5000.

## Line ranges are namespaces

Every file declares `REM @range LO-HI` on line one. `build` refuses a line outside
its range (`?OUT OF RANGE ERROR`) and two files whose ranges overlap
(`?OVERLAPPING RANGE ERROR`). PSR-4, but for line numbers.

| Range | What lives there |
|---|---|
| 10-999 | `public/INDEX.BAS`, front controller |
| 1000-1999 | router |
| 2000-2999 | HTTP kernel, query string, URL decode, JSON escape, redirect |
| 3000-3999 | views (Blade, sort of) |
| 4000-4999 | database (CSV) |
| 5000-5999 | error handler |
| 6000-6999 | config |
| 9000 | generated dispatcher |
| 10000-19998 | routes |
| 20000+ | controllers, 1000 lines each (24000: `/metrics`) |

## Views and escaping

`{{ key }}` is HTML-escaped, `{!! key !!}` is not. Escaping lives at line 3500 and is
written by hand, character by character: `&`, `<`, `>`, `"` and `'` become entities.

```basic
3540 IF C$ = "&" THEN C$ = "&amp;"
3550 IF C$ = "<" THEN C$ = "&lt;"
3560 IF C$ = ">" THEN C$ = "&gt;"
```

`/hello?name=<script>alert(1)</script>` therefore prints `HELLO, &lt;script&gt;...`.
There is a test for it. Query strings are URL-decoded at line 2700 (hex by hand, since
this interpreter has no `&H`).

## 10 GOTO 10 as a Service

`/goto` calls the redirect helper at line 2400, which sets status 302 and
`Location: /goto`. A GOTO that crosses the network. Your browser gives up first.

## Data

`database/*.csv`, read by `framework/DATABASE.BAS`. There are no writes, which makes
it the most consistent database you will ever use.
