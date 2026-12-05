# Deployment

> 10 REM IT RUNS IN A CONTAINER. THAT DOES NOT MAKE IT A GOOD IDEA.

## Docker

```bash
docker compose up --build -d
docker compose ps                 # STATUS should say (healthy)
curl -I http://localhost:8000/
docker compose exec app tail storage/logs/laravel-basic.log
docker compose down
```

### The image

- Base: `debian:stable-slim` with `bwbasic`, `socat`, `bash`, `coreutils` and `curl`. Nothing else.
- Runs as user `basic` (uid 1000), created with `/usr/sbin/nologin`.
- `./gosubtisan build` runs at build time, then `build/` is `chown`ed to `basic`, so
  `./gosubtisan test` can rebuild inside the image:
  `docker run --rm <image> ./gosubtisan test`.
- `APP_HOST=0.0.0.0`, `APP_PORT=8000`, `APP_DEBUG=false`, `APP_ENV=production`.
- `HEALTHCHECK` every 30 s (timeout 5 s, 3 retries): `curl -fsS http://127.0.0.1:${APP_PORT}/`.
- `.env` is excluded by `.dockerignore`. Defaults come from `bootstrap/handle.sh`.

### docker-compose.yml

| Setting | Why |
|---|---|
| `read_only: true` | Nobody, including you, can change the BASIC at runtime |
| `tmpfs: /tmp` | `handle.sh` needs `mktemp -d` per request |
| `tmpfs: /app/storage/logs:uid=1000,gid=1000,mode=0755` | The only writable place for logs, owned by the app user |
| `cap_drop: [ALL]` | It needs no kernel capabilities. It barely needs a kernel |
| `no-new-privileges:true` | No setuid surprises |

### Lessons learned the hard way

1. **tmpfs is root's by default.** Without `uid=1000,gid=1000`, the logger could not write
   and failed silently. The container was healthy and the log was empty.
2. **Build artefacts made before `USER` belong to root.** Hence the `chown` after the build.
3. **No `.env` means garbage.** bwBASIC's `ENVIRON$` on an unset variable is not `""`.
   The defaults now live in bash and a test checks the app name.

## Bare metal

```bash
sudo apt install bwbasic socat
./gosubtisan serve --port 8000
```

`serve` binds to `127.0.0.1` unless you set `APP_HOST`.

## Why not production

The container is hardened. What runs inside is still a joke:

- One process per request and no connection limit in socat. A few slow clients will do.
- GET (and HEAD) only. No POST, forms, sessions or CSRF.
- No TLS. Put a reverse proxy in front if you insist.
- bwBASIC was not designed to parse input from the internet.
- The database is a read-only CSV.

Use it to teach, to demo, or to win an argument about line numbers.
