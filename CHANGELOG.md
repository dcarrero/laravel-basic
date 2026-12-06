# Changelog

Every change, in line numbers. We count in tens so there is room to insert a fix later without `RENUM`.

The format is loosely based on [Keep a Changelog](https://keepachangelog.com/). Versions follow [Semantic Versioning](https://semver.org/), which is more versioning than BASIC ever had.

## [Unreleased]

Nothing yet. `10 GOTO 10`.

## [1.1.0] - 2026-12-06

```
LOAD "METRICS",8,1
RUN
```

### Added

- `260 PRINT "METRICS: PROMETHEUS, MEET 1964"`: `GET /metrics` in the Prometheus text format, written in BASIC. Requests by route pattern and status, a latency histogram, uptime, build info, a gauge that counts the framework's own lines, and a cache so each scrape only parses the new log lines. Seven new tests.
- `270 PRINT "BENCH: THE ONLY LARAVEL PORT THAT BRAGS ABOUT BEING SLOW"`: `./gosubtisan bench` measures `GET /users` over HTTP against bash + socat, Python, Node and PHP, in official images. Real numbers replace the old guesses: 32 req/s for us, 1,372 for Node. We are proud anyway.
- `280 PRINT "LARAVEL GOTO AND LARAVEL BASIC: SIBLINGS, NOT RIVALS"`: a friendly comparison with [Laravel GOTO](https://github.com/pihedy/laravel-goto), the compiled BASIC port, on the README and the website.
- `230 PRINT "A11Y: DIAGRAMS GET WORDS, THUMBNAILS GET SMALLER"`, `240 PRINT "HOLA, MUNDO"` and `250 PRINT "DISCUSSIONS: TALK AMONGST YOURSELVES"`: an accessible website, a README in Spanish and a place to argue.

### Changed

- The request log has a sixth field, the route pattern. BASIC decides it, bash writes it.
- Five Dependabot updates to the GitHub Actions, one of them merged by hand like a type-in listing (`220 PRINT`).
- `170 PRINT "SHELLCHECK: BASH GETS LINTED, BASIC DOES NOT"`: ShellCheck runs on every push. Three real warnings fixed (`cd ... || exit`, a quoted test operand, a real `if/else` at the end of the test suite). Same behaviour.
- `180 PRINT "DEPENDABOT: WEEKLY, LIKE A MAGAZINE"`: Dependabot keeps the GitHub Actions up to date.
- Badges, this changelog, a social preview image and a link to private vulnerability reporting in `SECURITY.md`.

## [1.0.0] - 2026-12-05

```
READY.
RUN
```

### Added

- `10 PRINT "HELLO, LARAVEL BASIC"`: the framework. Routes as `DATA` statements, controllers as `GOSUB`s dispatched by a generated `ON...GOSUB` line, `.blade.bas` templates with `{{ }}` escaping, GOTOquent (an ORM over CSV files), a JSON API, BASIC-flavoured error pages, the `gosubtisan` CLI and a curl-and-grep test suite.
- `20 PRINT "SPONSORS: COLOR VIVO, STACKSCALE"` and `30 PRINT "FOOTER: COLOR VIVO, STACKSCALE, CARRERO.ES"`: the people paying for the electricity.
- `40 PRINT "INSPIRED BY LARAVEL-COBOL"`: credit where credit is due.
- `80 PRINT "CI: THE DOCKER IMAGE MUST PASS TOO"`: GitHub Actions builds the image, runs the tests inside it and checks the logs get written.
- `90 PRINT "SCREENSHOTS"` and `100 PRINT "WATERMARK: CARRERO.ES"`: real screenshots and a demo GIF in the README.
- `110 PRINT "PRESS"`: an "In the press" section.
- `120 PRINT "DOCS"`: architecture, gosubtisan, deployment, testing and contributing guides in `docs/`.
- `130 PRINT "PAGES"`: a homepage at https://dcarrero.github.io/laravel-basic/
- `140 PRINT "GHCR: DOCKER RUN AND GO"` and `150 PRINT "DOCKER RUN, NO CLONE"`: `docker run --rm -p 8000:8000 ghcr.io/dcarrero/laravel-basic`, for amd64 and arm64.
- `160 PRINT "ISSUE TEMPLATES"`: bug reports and feature requests, including porting it to FORTRAN.

### Fixed

- `50 PRINT "DOCKER: BUILD AND LOGS BELONG TO BASIC"`: logs went to a tmpfs owned by root, so nothing was written; `build/` was root's, so the tests could not rebuild inside the image. Also added a healthcheck.
- `60 PRINT "ENVIRON$ IS NOT EMPTY, IT IS GARBAGE"`: without a `.env`, the app name came out as noise. Sane defaults, plus a test.
- `70 PRINT "RESPONSIVE, UNLIKE A 14-INCH CRT"`: the header no longer runs off the edge of a phone.

### Not included

POST requests, CSRF protection, sessions, local variables and `RENUM`.

[Unreleased]: https://github.com/dcarrero/laravel-basic/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/dcarrero/laravel-basic/releases/tag/v1.0.0
