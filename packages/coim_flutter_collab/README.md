# coim_flutter_collab

**Tier 3 · Optional Flutter Collaboration UI** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Optional native Flutter collaboration UI widgets with touch/pointer-aware presence painter, participant bar, Follow mode, comment threads, conflict recovery banner, and version history drawer.

## Why Choose `coim_flutter_collab`

Works seamlessly with lightweight viewers (`CoimBpmnViewer`, `CoimErdViewer`) for live read-only monitoring **and** full editors (`CoimBpmnEditor`, `CoimErdEditor`) without coupling viewers to editors.

## Installation

```sh
flutter pub add coim_flutter_collab
```

## Quick Start

```dart
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter/material.dart';

// Attach CoimCollabCanvasBridge to any Coim viewer or editor viewport,
// then pass CoimCollabPresencePainter as foregroundPainter and
// CoimCollabCommentBadges as overlayBuilder.
Widget buildBar(CoimCollabCanvasBridge bridge) {
  return CoimCollabParticipantBar(bridge: bridge);
}
```

## Capabilities

- `CoimCollabCanvasBridge` & `CoimCollabPresencePainter` (touch selection badges on mobile, cursors on pointer devices)
- `CoimCollabParticipantBar` with Follow Collaborator toggle, role badge, connection & offline queue status
- `CoimCollabCommentBadges`, `CoimCollabCommentsPanel`, `CoimCollabConflictBanner`, and `CoimCollabHistoryDrawer`
- Zero BPMN, ERD, FEEL, or editing-engine dependencies

## Platform Support

| Platform | Status | Runtime |
| --- | --- | --- |
| Android | Supported | Native Dart / Flutter (no WebView) |
| iOS & iPadOS | Supported | Native Dart / Flutter (no WebView) |
| macOS | Supported | Native Dart / Flutter (no WebView) |
| Windows | Supported | Native Dart / Flutter (no WebView) |
| Linux | Supported | Native Dart / Flutter (no WebView) |
| Web | Not supported | Native-only package |

## Ecosystem Boundaries

- **Excluded dependencies:** Zero BPMN, ERD, FEEL, `coim_diagram_core`, or `coim_diagram_flutter` dependencies.
- **Related packages:**
- `coim_collab_core`
- `coim_bpmn_collab`
- `coim_erd_collab`

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_flutter_collab/](https://diagrams.coim.uk/api/coim_flutter_collab/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_collab](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_collab)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
