# coim_flutter_bpmn

**Tier 4 · Public Full BPMN SDK** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Full native Flutter BPMN 2.0.2 SDK (re-exporting `coim_flutter_bpmnviewer`) with adaptive mobile/tablet/desktop editor, properties panels, Camunda 7/Zeebe, Element Templates, FEEL editor, linting, and token simulation.

## Why Choose `coim_flutter_bpmn`

Single public package for complete native BPMN 2.0.2 authoring inside Flutter apps — no WebView, no separate modeler package, and full viewer API re-exported from `package:coim_flutter_bpmn/bpmn.dart`.

## Installation

```sh
flutter pub add coim_flutter_bpmn
```

## Quick Start

```dart
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:flutter/material.dart';

class ProcessEditorPage extends StatefulWidget {
  const ProcessEditorPage({super.key});
  @override
  State<ProcessEditorPage> createState() => _ProcessEditorPageState();
}

class _ProcessEditorPageState extends State<ProcessEditorPage> {
  final _controller = CoimBpmnController()..createDiagram();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: CoimBpmnEditor(controller: _controller));
  }
}
```

## Integration Examples (Beyond `.asset()`)

```dart
// Load from backend API response, local File, or memory bytes
_controller.importXmlSync(xmlFromApi);
await _controller.importFile(File('/path/to/process.bpmn'));
_controller.applyExecutionState(const {'Task_1': BpmnElementStatus.active});
_controller.setBadge('Task_1', 'Running');
_controller.focusElement('Task_1', zoom: 1.15);

// Replace editor chrome cleanly
CoimBpmnEditor(
  controller: _controller,
  loadingBuilder: (_) => const Center(child: CircularProgressIndicator()),
  emptyBuilder: (_) => const Center(child: Text('Create or import a diagram')),
  errorBuilder: (_, err) => Center(child: Text('Load error: $err')),
  onSelectionChanged: (sel) => debugPrint('Selected: ${sel.length}'),
  toolbarBuilder: (ctx, ctrl) => MyCustomToolbar(controller: ctrl),
  inspectorBuilder: (ctx, ctrl) => MyCustomInspector(controller: ctrl),
);
```

## Capabilities

- Adaptive `CoimBpmnEditor` (smartphone bottom sheets & floating actions, tablet split panes, desktop workspace)
- Full BPMN 2.0.2 Process, Collaboration, Choreography & Conversation modeling + undo/redo
- Properties panels (Standard BPMN, Camunda 7, Camunda 8/Zeebe, custom extensions), JSON Element Templates, and native FEEL editor
- Native token simulation, `bpmnlint`-compatible diagnostics panel, structural diffing, auto-layout, SVG & PNG export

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

- **Excluded dependencies:** Does not pull ERD or collaboration dependencies — add `coim_bpmn_collab` and `coim_flutter_collab` only if you need live sync.
- **Related packages:**
- `coim_flutter_bpmnviewer` (lightweight read-only viewer)
- `coim_bpmn_collab` + `coim_flutter_collab` (optional live collab)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_flutter_bpmn/](https://diagrams.coim.uk/api/coim_flutter_bpmn/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_bpmn](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_flutter_bpmn)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
