# Laravel BASIC. A 1964 language in a 2013 container format.
FROM debian:stable-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends bwbasic socat bash coreutils curl \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --shell /usr/sbin/nologin basic
WORKDIR /app
COPY --chown=basic:basic . .
# build/ belongs to the app user, so ./gosubtisan test can rebuild inside the image
RUN ./gosubtisan build && chown -R basic:basic build
USER basic
EXPOSE 8000
ENV APP_HOST=0.0.0.0 APP_PORT=8000 APP_DEBUG=false APP_ENV=production
# 10 PRINT "ARE YOU ALIVE?" : 20 GOTO 10 (every 30 s)
HEALTHCHECK --interval=30s --timeout=5s --start-period=5s --retries=3 \
  CMD curl -fsS "http://127.0.0.1:${APP_PORT}/" >/dev/null || exit 1
CMD ["./gosubtisan", "serve"]
