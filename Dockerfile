# syntax=docker/dockerfile:1
# ---------- Stage 1: build the static site with Hugo ----------
FROM debian:13-slim AS build
ARG HUGO_VERSION=0.171.1
ARG TARGETARCH=amd64
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates curl \
 && curl -fsSL -o /tmp/hugo.tgz \
      "https://github.com/gohugoio/hugo/releases/download/v${HUGO_VERSION}/hugo_${HUGO_VERSION}_linux-${TARGETARCH}.tar.gz" \
 && tar -xzf /tmp/hugo.tgz -C /usr/local/bin hugo \
 && rm -rf /tmp/hugo.tgz /var/lib/apt/lists/*
WORKDIR /src
COPY . .
RUN hugo --gc --minify --panicOnWarning

# ---------- Stage 2: serve it with unprivileged nginx ----------
FROM nginxinc/nginx-unprivileged:1.31-alpine
COPY deploy/nginx.conf /etc/nginx/conf.d/default.conf
COPY --from=build /src/public /usr/share/nginx/html
EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/healthz || exit 1
