# coim_flutter_bpmnviewer

**Tier 3 · Public Lightweight BPMN Viewer** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Lightweight native Flutter BPMN 2.0.2 viewer (`CoimBpmnViewer`) with pan/zoom, search, minimap, overlays, status markers, and zero editor, simulation, FEEL, or WebView dependencies.

## Why Choose `coim_flutter_bpmnviewer`

Choose `coim_flutter_bpmnviewer` when your app displays BPMN diagrams read-only. Verified to pull **50% fewer** `coim_*` packages and substantially less AOT binary size than `coim_flutter_bpmn`.

## Installation

```sh
flutter pub add coim_flutter_bpmnviewer
```

## Quick Start

```dart
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:flutter/material.dart';

class ProcessPreview extends StatelessWidget {
  const ProcessPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: CoimBpmnViewer.asset('assets/order_fulfillment.bpmn'),
    );
  }
}
```

## Capabilities

- Constructors: `CoimBpmnViewer.xml`, `.asset`, `.memory`, `.document`, and `.controller`
- Interactive or static preview modes, multi-viewer coexistence, fit-to-content, search, minimap, and subprocess drilldown
- Custom element renderers, status markers, `foregroundPainter`, and `overlayBuilder` extension slots (used by optional live read-only monitoring)
- Offline-first native Flutter `Canvas` — zero WebView, JS runtime, editor commands, simulation, linting, FEEL, or Element Templates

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

- **Excluded dependencies:** Strictly excludes `coim_bpmn_modeler`, `coim_diagram_core`, `coim_diagram_flutter`, `coim_feel`, ERD, and collaboration packages.
- **Related packages:**
- `coim_flutter_bpmn` (full BPMN SDK, re-exports this viewer)
- `coim_flutter_collab` (optional read-only live monitoring)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_flutter_bpmnviewer/](https://diagrams.coim.uk/api/coim_flutter_bpmnviewer/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_bpmnviewer](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_bpmnviewer)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
