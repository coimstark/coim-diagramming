# coim_diagram_flutter_viewer

**Tier 2 · Flutter Viewer Foundation** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Lightweight native Flutter read-only diagram canvas built on layered `CustomPainter`s with viewport culling, pan/zoom gestures, minimap, overlays, accessibility semantics, and renderer extension slots.

## Why Choose `coim_diagram_flutter_viewer`

Powers `coim_flutter_bpmnviewer`, `coim_flutter_erdviewer`, and optional `coim_flutter_collab` overlays without pulling in `coim_diagram_core` or interactive editing services.

## Installation

```sh
flutter pub add coim_diagram_flutter_viewer
```

## Quick Start

```dart
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/material.dart';

void main() {
  final scene = DiagramScene();
  final root = scene.elementFactory.createRoot(id: 'root');
  scene.canvas.addRootElement(root, activate: true);
  scene.canvas.addShape(
    scene.elementFactory.createShape(id: 'n1', x: 60, y: 60, width: 120, height: 60),
    root,
  );
  runApp(MaterialApp(home: Scaffold(body: DiagramViewerCanvasWidget(diagramScene: scene))));
}
```

## Capabilities

- Layered `CustomPainter` rendering with path/text caching and viewport culling
- Smooth pan/pinch-zoom/scroll-wheel `DiagramViewportController` and fit-to-content navigation
- Read-only `DiagramViewerInteractionController`, search integration, minimap, and `overlayBuilder` / `foregroundPainter` slots
- Accessible semantics tree and zero WebView / browser runtime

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

- **Excluded dependencies:** Does not include `coim_diagram_core`, drag/resize/connect editing gestures, BPMN, ERD, or collaboration.
- **Related packages:**
- `coim_flutter_bpmnviewer`
- `coim_flutter_erdviewer`
- `coim_diagram_flutter` (interactive editing layer)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_diagram_flutter_viewer/](https://diagrams.coim.uk/api/coim_diagram_flutter_viewer/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_flutter_viewer](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_diagram_flutter_viewer)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
