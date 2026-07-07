# syntax=docker/dockerfile:1

# Unprivileged nginx: runs as non-root (UID 101) and listens on 8080.
# Pinned tag (no :latest) per Deplyra build rules.
FROM nginxinc/nginx-unprivileged:1.27-alpine

# Server config: listen 8080, serve /usr/share/nginx/html, /healthz endpoint.
COPY default.conf /etc/nginx/conf.d/default.conf

# Static content.
COPY index.html /usr/share/nginx/html/index.html

EXPOSE 8080

# Base image already sets USER 101 and a suitable ENTRYPOINT/CMD.
