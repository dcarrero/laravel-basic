# Security Policy

Yes, a satirical BASIC framework has a security policy. That is the joke and also the point.

## Reporting a vulnerability

Please **do not** open a public issue. Use GitHub's private vulnerability reporting:
**[Report a vulnerability](https://github.com/dcarrero/laravel-basic/security/advisories/new)**
(or Security tab → "Report a vulnerability") and include steps to reproduce.

We will answer within a reasonable time, which in BASIC terms means before the next `NEXT`.

## Scope

In scope: XSS through templates, header injection, path traversal, denial of service
beyond the request timeout, anything that escapes the container.

Out of scope: "the framework is written in BASIC", "GOTO is harmful", "there are no local variables".
We know. We are at peace with it.

## What we already do

- `{{ }}` escapes `& < > " '` (line 3500).
- Debug details only when `APP_DEBUG=true`.
- Request target limited to 2,000 characters; per-request execution timeout.
- Security headers: CSP, `X-Content-Type-Options`, `X-Frame-Options`, `Referrer-Policy`.
- Docker image runs as non-root, read-only filesystem, all capabilities dropped.

Want to learn the why behind all of the above? Read [opensecurity.es](https://opensecurity.es/) (Spanish).
