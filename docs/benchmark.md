# Benchmark

> 10 PRINT TIMER

Laravel BASIC is slow. This page says how slow, with numbers you can reproduce.

```bash
./gosubtisan bench
# BENCH_DURATION=10s BENCH_RUNS=3 BENCH_CONCURRENCY="1 4 16" are the defaults
```

It needs Docker and nothing else. It starts five servers and a sixth container with
[hey](https://github.com/rakyll/hey) (from Debian), and they all serve the same thing:
`GET /users`, the users table, read from `database/users.csv` on every request.

| Contender | Image | Code |
|---|---|---|
| Laravel BASIC | built from this repo, read-only, as in `docker-compose.yml` | the framework |
| bash + socat (no BASIC) | same image | [bench/bash/handle.sh](../bench/bash/handle.sh) |
| Python 3.14 `http.server` | `python:3.14-slim` | [bench/python/server.py](../bench/python/server.py) |
| Node.js 24 `http` | `node:24-slim` | [bench/node/server.js](../bench/node/server.js) |
| PHP 8.5 `php -S` | `php:8.5-cli` | [bench/php/index.php](../bench/php/index.php) |

Rules:

- No framework for anybody but us. Standard library only.
- No keep-alive. Laravel BASIC closes every connection (socat forks once per connection),
  so `hey -disable-keepalive` for everyone.
- Every run lasts 10 s. Three runs per contender and concurrency, interleaved, after a
  short warm-up. The tables show the **median** of the runs and the **min-max** of req/s.
- Over HTTP, through Docker's network, from another container. Not a function call.

## Results

Mac Studio (Mac14,13, Apple M2 Max, 12 cores), macOS 27.2.1, Docker Desktop 29.9.3
(linux/arm64 VM with 12 CPUs and 16 GB). Other containers were running, as they do on
a real machine. 6 December 2026. Raw data:
[bench/results/2026-12-06-mac-studio-m2-max.tsv](../bench/results/2026-12-06-mac-studio-m2-max.tsv).

**Concurrency 1**

| | req/s (min-max) | avg ms | p50 ms | p95 ms | p99 ms | bytes | non-200 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Laravel BASIC | 32 (30-34) | 31.6 | 30.1 | 39.8 | 54.9 | 3088 | 0 |
| bash + socat (no BASIC) | 94 (54-107) | 10.6 | 9.9 | 15.3 | 25.5 | 934 | 0 |
| Python 3.14 http.server | 1301 (888-1310) | 0.8 | 0.7 | 1.1 | 1.9 | 934 | 0 |
| Node.js 24 http | 1372 (1248-1848) | 0.7 | 0.6 | 1.4 | 2.5 | 934 | 0 |
| PHP 8.5 php -S | 1268 (538-1454) | 0.8 | 0.7 | 1.3 | 2.3 | 934 | 0 |

**Concurrency 4**

| | req/s (min-max) | avg ms | p50 ms | p95 ms | p99 ms | bytes | non-200 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Laravel BASIC | 100 (96-108) | 39.9 | 36.9 | 53.2 | 68.8 | 3088 | 0 |
| bash + socat (no BASIC) | 214 (203-247) | 18.7 | 15.5 | 28.7 | 37.6 | 934 | 0 |
| Python 3.14 http.server | 1565 (1198-1655) | 2.6 | 2.2 | 4.8 | 10.0 | 934 | 0 |
| Node.js 24 http | 2346 (2227-2563) | 1.7 | 1.4 | 2.7 | 5.1 | 934 | 0 |
| PHP 8.5 php -S | 2147 (2007-2158) | 1.9 | 1.6 | 3.1 | 5.7 | 934 | 0 |

**Concurrency 16**

| | req/s (min-max) | avg ms | p50 ms | p95 ms | p99 ms | bytes | non-200 |
|---|---:|---:|---:|---:|---:|---:|---:|
| Laravel BASIC | 131 (64-150) | 121.5 | 89.9 | 270.9 | 613.5 | 3088 | 0 |
| bash + socat (no BASIC) | 369 (363-420) | 40.9 | 31.6 | 65.0 | 199.4 | 934 | 0 |
| Python 3.14 http.server | 1678 (1432-1779) | 9.0 | 4.1 | 7.3 | 11.0 | 934 | 0 |
| Node.js 24 http | 2285 (2235-2468) | 7.0 | 5.8 | 11.3 | 18.6 | 934 | 0 |
| PHP 8.5 php -S | 2059 (2016-2150) | 7.8 | 6.6 | 14.1 | 23.0 | 934 | 0 |

## What it means

- **Node is about 40 times faster than us** with one connection, and about 17 times with
  sixteen. Python and PHP are in the same league as Node. We are in a different sport.
- **bash + socat alone answers in 9.9 ms (p50); we answer in 30.1 ms.** So roughly 20 ms
  of every request is bwBASIC starting, reading 471 lines and rendering. The other 10 ms
  is forking bash for every connection, which the control group pays too.
- **We scale with cores, not with cleverness.** Every request is its own process, so going
  from 1 to 16 connections takes us from 32 to 131 req/s, and the p99 goes to 614 ms.
- **The noise is real.** One PHP run did 538 req/s and another 1454. That is why there are
  three runs and a min-max column. Run it on your machine; you will get other numbers.

## What it does not mean

- Our page is bigger: 3,088 bytes with the layout and its CSS, against 934 for the bare
  table. At these speeds the bytes are not the problem; starting an interpreter is.
- `php -S` is PHP's development server with one worker. PHP-FPM with OPcache would be
  faster. So would Laravel's competitors in any language. We did not benchmark Laravel.
  Out of respect.
- [Laravel GOTO](https://github.com/pihedy/laravel-goto) publishes 1.24 ms and 807 req/s.
  Those are its numbers on its author's laptop, running its compiled binary directly,
  without HTTP. They are not comparable with these, and they are faster anyway.
