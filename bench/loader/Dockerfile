FROM debian:stable-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends hey curl ca-certificates bash gawk \
 && rm -rf /var/lib/apt/lists/*
