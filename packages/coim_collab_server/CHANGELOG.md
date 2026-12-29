# Changelog

## 0.2.0

- Validates all eight diagram domains by default.
- Configurable through flags, environment variables, and a credentials file.
- Refuses to start without credentials.
- Requires a `hello` message with the exact protocol version before anything else.
- Stops cleanly on SIGINT and SIGTERM.
- Fixed different document names being stored in the same file.
- Ships as a non-root Distroless container. No longer intended for pub.dev.
