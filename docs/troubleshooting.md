# Troubleshooting Guide

## Installation & Resolution

### `flutter pub get` fails with a Dart or Flutter version mismatch

Coim needs Dart 3.14 and Flutter 3.50 or later. Check with `flutter --version`.

### Web build fails (`dart:io` / unsupported platform)

Coim supports native platforms only (Android, iOS, iPadOS, macOS, Windows, Linux). Flutter Web is intentionally not supported or declared in package `platforms:`.

### The app is larger than expected

Import the narrowest library. `bpmn_viewer.dart` contains no editing code, while
`bpmn_editor.dart` and `coim_diagram_flutter.dart` do.

### `Unsupported document format` when loading JSON

Coim JSON documents need a `format` key. See
[Documents](migration-and-versioning.md#documents).

## Rendering & Layout

### Diagram imports without shapes or appears blank

- Check `result.warnings` returned by `importXmlSync(xml)` / `importSql(sql)`.
- BPMN XML without `<bpmndi:BPMNDiagram>` coordinates produces a semantic-only model; run `const BpmnAutoLayout().layoutXml(xml)` (from `bpmn_editor.dart`) or call `controller.fitViewport()`.
- Confirm the viewer/editor widget receives bounded width and height constraints (e.g. `Expanded` or `SizedBox`).

### Overlapping message-flow or sequence-flow labels

- Ensure `<bpmndi:BPMNEdge>` includes explicit `<bpmndi:BPMNLabel><dc:Bounds ... /></bpmndi:BPMNLabel>` coordinates in BPMNDI so labels stay positioned away from vertical/diagonal arrows.

## Platform Permissions

### macOS sandbox blocks collaboration WebSocket (`Operation not permitted`)

Enable outbound network access in both `macos/Runner/DebugProfile.entitlements` and `macos/Runner/Release.entitlements`:

```xml
<key>com.apple.security.network.client</key>
<true/>
```

### Android release build cannot connect to collaboration server

Add `INTERNET` permission to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Use `wss://` (TLS) for production servers; Android blocks cleartext `ws://` by default outside loopback/network-security-config overrides.

## Collaboration

### Client stays in `offline` or `reconnecting` state

- Verify the WebSocket URL (`ws://` for local dev, `wss://` behind TLS reverse proxy).
- Confirm the proxy forwards `Upgrade: websocket` and `Connection: upgrade` headers and has idle timeouts >= 60 s.
- Verify the auth token matches what `CollabAuthProvider` expects; rejected handshakes return structured close/error reasons.

### Conflicts appear in `CoimCollabConflictBanner`

Unresolved conflicts occur when an offline operation edits/deletes an element already modified or removed concurrently on the authoritative server. Use the **Review** dialog to **Retry** (re-apply when valid) or **Dismiss** (keep authoritative server state). Acknowledged edits are never silently discarded.
