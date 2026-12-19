# Lightweight non-root Distroless static container for https://diagrams.coim.uk
# Build from the repository root:
#   docker build --platform linux/arm64 -f website/Dockerfile -t coim-diagrams:0.1.0 .
# Zero Node.js runtime, zero shell, zero package manager, UID/GID 65532.

FROM --platform=$BUILDPLATFORM golang:1.24-alpine AS go-builder
ARG TARGETOS=linux
ARG TARGETARCH=arm64
WORKDIR /src
COPY website/server/go.mod website/server/main.go ./
RUN CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} \
    go build -trimpath -ldflags="-s -w" -o /out/coim-site .

FROM --platform=$BUILDPLATFORM node:24-alpine AS site-builder
WORKDIR /app
COPY website/build.mjs website/build.mjs
COPY website/src/ website/src/
COPY docs/assets/screenshots/ docs/assets/screenshots/
COPY docs/assets/svgs/ docs/assets/svgs/
RUN node website/build.mjs

FROM gcr.io/distroless/static-debian13:nonroot
LABEL org.opencontainers.image.source="https://github.com/coimstark/coim-diagramming"
LABEL org.opencontainers.image.description="Official static documentation website for Coim Diagramming (diagrams.coim.uk)"

COPY --from=go-builder /out/coim-site /coim-site
COPY --from=site-builder /app/website/dist /srv/www

EXPOSE 8080
ENTRYPOINT ["/coim-site"]
