# Coim collaboration server: native executable in a minimal non-root image.
# Build from the repository root:
#   docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.2.0 .

FROM dart:3.14.3 AS builder
WORKDIR /src
COPY packages/coim_diagram_core/pubspec.yaml packages/coim_diagram_core/
COPY packages/coim_collab_server/pubspec.yaml packages/coim_collab_server/
# Resolve outside the repository workspace, which also contains Flutter packages.
RUN sed -i '/^resolution: workspace$/d' packages/*/pubspec.yaml \
 && printf 'dependency_overrides:\n  coim_diagram_core:\n    path: ../coim_diagram_core\n' \
      > packages/coim_collab_server/pubspec_overrides.yaml \
 && cd packages/coim_collab_server && dart pub get --no-example
COPY packages/coim_diagram_core/lib/ packages/coim_diagram_core/lib/
COPY packages/coim_collab_server/bin/ packages/coim_collab_server/bin/
COPY packages/coim_collab_server/lib/ packages/coim_collab_server/lib/
RUN mkdir -p /out/data \
 && cd packages/coim_collab_server \
 && dart compile exe bin/coim_collab_server.dart -o /out/coim_collab_server

FROM gcr.io/distroless/cc-debian13:nonroot
COPY --from=builder /out/coim_collab_server /app/coim_collab_server
COPY --from=builder --chown=65532:65532 /out/data /data
EXPOSE 8080
VOLUME ["/data"]
ENTRYPOINT ["/app/coim_collab_server", "--host", "0.0.0.0", "--data", "/data"]
