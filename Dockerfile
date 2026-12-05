# Laravel BASIC. A 1964 language in a 2013 container format.
FROM debian:stable-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends bwbasic socat bash coreutils curl \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --create-home --shell /usr/sbin/nologin basic
WORKDIR /app
COPY --chown=basic:basic . .
RUN ./gosubtisan build
USER basic
EXPOSE 8000
ENV APP_HOST=0.0.0.0 APP_PORT=8000 APP_DEBUG=false APP_ENV=production
CMD ["./gosubtisan", "serve"]
