# Contributing (the long version)

> 10 PRINT "THANK YOU" : 20 GOTO 10

Start with the house rules in [CONTRIBUTING.md](../CONTRIBUTING.md). This page shows the moves.

## Commit messages

Commits are BASIC lines, numbered in tens, in upper case:

```
10 PRINT "HELLO, WORLD"
50 PRINT "DOCKER: BUILD AND LOGS BELONG TO BASIC"
60 PRINT "ENVIRON$ IS NOT EMPTY, IT IS GARBAGE"
90 PRINT "SCREENSHOTS"
```

Take the next free ten after the last commit. Never renumber history.

## Add a route and a page

1. Create the controller:

   ```
   $ ./gosubtisan make:controller PingController
   CONTROLLER CREATED: app/Http/Controllers/PingController.BAS (LINES 25000-25999)
   ADD A ROUTE:  DATA "GET", "/your-uri", 25000
   ```

2. Add the route to `routes/WEB.BAS` (or `routes/API.BAS`), inside the file's range:

   ```basic
   10070 DATA "GET", "/ping", 25000
   ```

3. Write the controller. Values go to the view with `GOSUB 3800`, the view renders with `GOSUB 3700`:

   ```basic
   25010 K$ = "title" : V$ = "PING" : GOSUB 3800
   25020 VIEW$ = "ping" : GOSUB 3700
   25030 RETURN
   ```

   Query string: `QN$ = "name" : GOSUB 2600` leaves the decoded value in `QV$`.
   Route parameters: `PV$(1)`. Redirect: `REDIRECTTO$ = "/" : GOSUB 2400`.

4. Create `resources/views/ping.blade.bas`. Use `{{ key }}` (escaped). Use `{!! key !!}`
   only if you can explain why to [opensecurity.es](https://opensecurity.es/).

5. `./gosubtisan build`, then `./gosubtisan route:list`, then add a line to `tests/run.sh`
   and run `./gosubtisan test`.

## Things build will refuse

- A file without `REM @range LO-HI` on line one: `MISSING @RANGE ERROR`.
- A line outside its file's range: `?OUT OF RANGE ERROR`.
- A line without a number (`?MISSING LINE NUMBER ERROR`) or out of order (`?LINE ORDER ERROR`).
- Two files with overlapping ranges: `?OVERLAPPING RANGE ERROR`.

## Remember

There are no local variables. Write a `REM` saying which globals your subroutine reads and writes.
