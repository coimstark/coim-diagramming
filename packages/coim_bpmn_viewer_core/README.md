# coim_bpmn_viewer_core

**Tier 2 · Headless Pure-Dart BPMN Viewer** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Headless pure-Dart BPMN 2.0.2 viewer, XML/DI importer, BPMNDI geometry resolver, structural diagram differ, and standalone SVG 1.1 exporter with zero editing dependencies.

## Why Choose `coim_bpmn_viewer_core`

Ideal for server-side SVG rendering, CI diagram diffs, and lightweight viewer clients. Verified against upstream `bpmn-js-differ` and rendering differential suites.

## Installation

```sh
dart pub add coim_bpmn_viewer_core
```

## Quick Start

```dart
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';

void main() {
  const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D1" targetNamespace="https://diagrams.coim.uk">
  <bpmn:process id="P1"><bpmn:startEvent id="S1" name="Start"/></bpmn:process>
  <bpmndi:BPMNDiagram id="BD1"><bpmndi:BPMNPlane id="BP1" bpmnElement="P1">
    <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36"/></bpmndi:BPMNShape>
  </bpmndi:BPMNPlane></bpmndi:BPMNDiagram>
</bpmn:definitions>''';

  final viewer = HeadlessBpmnViewer()..importXmlSync(xml);
  print('SVG bytes: ${viewer.saveSvg().length}');
  viewer.dispose();
}
```

## Capabilities

- `HeadlessBpmnViewer` with fast BPMN 2.0.2 + Choreography + Conversation import into `DiagramScene`
- Standalone `BpmnSvgExporter` supporting pools, lanes, events, gateways, markers, labels, and `color:*`/`bioc:*` styling (with CSS color sanitization)
- `BpmnDiffer` structural diagram comparison (`added`, `removed`, `changed`, `layoutChanged`)
- Zero `CommandStack`, rules, FEEL, Element Templates, simulation, or Flutter dependencies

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

- **Excluded dependencies:** Does not include editing commands, auto-layout, linting, element templates, FEEL, simulation, or Flutter.
- **Related packages:**
- `coim_flutter_bpmnviewer` (native Flutter widget)
- `coim_bpmn_modeler` (full headless modeling)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_bpmn_viewer_core/](https://diagrams.coim.uk/api/coim_bpmn_viewer_core/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_viewer_core](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_viewer_core)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
