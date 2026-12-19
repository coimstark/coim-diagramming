# coim_flutter_bpmnviewer

**Tier 3 · Public Lightweight BPMN Viewer** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Lightweight native Flutter BPMN 2.0.2 viewer (`CoimBpmnViewer`) with pan/zoom, search, minimap, overlays, execution status markers, and zero editor, simulation, FEEL, or WebView dependencies.

## Installation

```sh
flutter pub add coim_flutter_bpmnviewer
```

## Integration Examples

### 1. Application-Supplied XML from Your Backend API

```dart
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:flutter/material.dart';

class ApiProcessViewer extends StatefulWidget {
  const ApiProcessViewer({super.key, required this.xmlFromApi});
  final String xmlFromApi;

  @override
  State<ApiProcessViewer> createState() => _ApiProcessViewerState();
}

class _ApiProcessViewerState extends State<ApiProcessViewer> {
  final _ctrl = CoimBpmnViewerController();

  @override
  void initState() {
    super.initState();
    _ctrl.importXml(widget.xmlFromApi);
    _ctrl.applyExecutionState(const {
      'StartEvent_1': BpmnElementStatus.completed,
      'Task_Approve': BpmnElementStatus.active,
    });
    _ctrl.setBadge('Task_Approve', 'SLA 18m');
    _ctrl.focusElement('Task_Approve', zoom: 1.1);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimBpmnViewer(
      controller: _ctrl,
      emptyBuilder: (_) => const Center(child: Text('No process loaded')),
      onSelectionChanged: (selected) => debugPrint('Selected: ${selected.length}'),
    );
  }
}
```

### 2. Local File, Memory Bytes, or Bundled Asset

```dart
// From local File (workspace 0.1.1+)
CoimBpmnViewer.file(File('/path/to/process.bpmn'));

// From bytes (e.g. HTTP response bodyBytes)
CoimBpmnViewer.memory(responseBytes);

// From bundled Flutter asset
const CoimBpmnViewer.asset('assets/order_fulfillment.bpmn');
```

## Capabilities

- Constructors: `CoimBpmnViewer`, `.xml`, `.asset`, `.memory`, `.file`, and `.document`
- Controller APIs: `importXml`, `importBytes`, `importFile`, `hasDocument`, `setBadge`/`removeBadge`/`clearAllBadges`, `applyExecutionState`, `selectElement`, `clearSelection`, `focusElement`, `search`, `zoomToFit`
- `emptyBuilder`, `onSelectionChanged`, custom renderers, `foregroundPainter`, and `overlayBuilder` slots
- Offline-first native Flutter `Canvas` — zero WebView, JS runtime, editor commands, simulation, linting, FEEL, or Element Templates

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).
