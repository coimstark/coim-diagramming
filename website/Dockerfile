# Lightweight non-root static container for https://diagrams.coim.uk
# Built for linux/arm64 (Oracle VPS / Dokploy) — zero Node runtime, zero DB.
FROM nginxinc/nginx-unprivileged:1.27-alpine
LABEL org.opencontainers.image.source="https://github.com/coimstark/coim-diagramming"
LABEL org.opencontainers.image.description="Official static documentation website for Coim Diagramming (diagrams.coim.uk)"

COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY dist/ /usr/share/nginx/html/

EXPOSE 8080
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://127.0.0.1:8080/ >/dev/null || exit 1
