# Self-hosted Coim Collaboration Server — Multi-stage pure-Dart AOT container
# Build from the repository root:
#   docker build -f packages/coim_collab_server/Dockerfile -t coim-collab-server:0.1.0 .

FROM dart:stable AS builder
WORKDIR /src

# Copy only required pure-Dart package manifests and source (no Flutter needed)
COPY packages/coim_diagram_scene/ packages/coim_diagram_scene/
COPY packages/coim_collab_core/ packages/coim_collab_core/
COPY packages/coim_collab_server/ packages/coim_collab_server/

# Resolve standalone inside the container (independent of monorepo workspace root)
RUN sed -i '/^resolution:[[:space:]]*workspace[[:space:]]*$/d' \
      packages/coim_diagram_scene/pubspec.yaml \
      packages/coim_collab_core/pubspec.yaml \
      packages/coim_collab_server/pubspec.yaml && \
    printf "dependency_overrides:\n  coim_diagram_scene:\n    path: ../coim_diagram_scene\n  coim_collab_core:\n    path: ../coim_collab_core\n" \
      > packages/coim_collab_server/pubspec_overrides.yaml && \
    printf "dependency_overrides:\n  coim_diagram_scene:\n    path: ../coim_diagram_scene\n" \
      > packages/coim_collab_core/pubspec_overrides.yaml

WORKDIR /src/packages/coim_collab_server
RUN mkdir -p /out && dart pub get && dart compile exe bin/coim_collab_server.dart -o /out/coim_collab_server

FROM gcr.io/distroless/cc-debian12:nonroot
WORKDIR /app
COPY --from=builder /out/coim_collab_server /app/coim_collab_server

# Pass COIM_EDITOR_TOKEN and COIM_VIEWER_TOKEN at runtime via -e / secrets.
EXPOSE 8080
VOLUME ["/data"]
ENTRYPOINT ["/app/coim_collab_server", "--host", "0.0.0.0", "--port", "8080", "--data", "/data"]
