# syntax=docker/dockerfile:1

# ---- build -----------------------------------------------------------------
FROM node:26-alpine AS build
WORKDIR /app
COPY package.json package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci
COPY . .
RUN npm run build

# ---- runtime ---------------------------------------------------------------
FROM nginx:alpine AS runtime
# the base image lags behind fixes for its own libraries (Trivy flagged brotli-libs); take what Alpine has already fixed.
# nginx runs as the image's unprivileged nginx user (101), so the paths it writes at start-up and at run time are its own:
# conf.d (the entrypoint renders the template into it), the cache (request bodies, proxy temp files) and the pid file in /tmp.
# nginx.conf's user directive goes: it applies only to a master started as root and would just log a warning.
RUN apk upgrade --no-cache \
 && sed -i -e '/^user /d' -e 's,^pid .*,pid /tmp/nginx.pid;,' /etc/nginx/nginx.conf \
 && chown -R nginx:nginx /etc/nginx/conf.d /var/cache/nginx
# nginx renders /etc/nginx/templates/*.template with the container's environment at start-up
ENV API_UPSTREAM=http://app:8080
COPY nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY nginx/snippets/ /etc/nginx/snippets/
COPY --from=build /app/dist /usr/share/nginx/html
# Docker (20.10 and later) lets an unprivileged process bind port 80 inside the container; the Kubernetes manifest sets the
# net.ipv4.ip_unprivileged_port_start sysctl for the same
USER nginx
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO- http://127.0.0.1/healthz || exit 1
