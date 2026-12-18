# Troubleshooting Guide

## Installation & Resolution

### `flutter pub get` fails with Dart or Flutter version mismatch

Coim `0.1.0` targets **Dart `^3.14.0`** and **Flutter `>=3.50.0`**. Confirm your toolchain:

```sh
flutter --version
dart --version
```

If you are on an older Flutter channel, upgrade to Flutter `3.50.3` stable or newer.

### Web build fails (`dart:io` / unsupported platform)

Coim is a **native-only** diagramming ecosystem (Android, iOS, iPadOS, macOS, Windows, Linux). Flutter Web is intentionally not supported or declared in package `platforms:`.

### Viewer-only app unexpectedly pulls editor dependencies

Inspect `pubspec.lock`:

- Use `coim_flutter_bpmnviewer` (not `coim_flutter_bpmn`) for read-only BPMN viewing.
- Use `coim_flutter_erdviewer` (not `coim_flutter_erd`) for read-only ERD viewing.
- Confirm you did not import `coim_diagram_core`, `coim_diagram_flutter`, `coim_bpmn_modeler`, or `coim_erd_modeler` transitively via another package.

## Rendering & Layout

### Diagram imports without shapes or appears blank

- Check `result.warnings` returned by `importXmlSync(xml)` / `importSql(sql)`.
- BPMN XML without `<bpmndi:BPMNDiagram>` coordinates produces a semantic-only model; run `const BpmnAutoLayout().layoutXml(xml)` (from `coim_bpmn_modeler`) or call `controller.fitViewport()`.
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
