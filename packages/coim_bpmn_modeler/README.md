# coim_bpmn_modeler

**Tier 3 · Headless Pure-Dart BPMN Modeler** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Headless pure-Dart BPMN 2.0.2 modeler with full modeling rules, behaviors, auto-layout, `bpmnlint`-compatible validation, JSON Element Templates, and native token simulation.

## Why Choose `coim_bpmn_modeler`

Complete server-side or embedded BPMN authoring and verification engine — power batch diagram generation, CI linting, auto-layout pipelines, and `coim_flutter_bpmn`.

## Installation

```sh
dart pub add coim_bpmn_modeler
```

## Quick Start

```dart
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

void main() {
  final modeler = HeadlessBpmnModeler()..createDiagram();
  final start = modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task = modeler.elementFactory.createBpmnShape(type: 'bpmn:ServiceTask');
  modeler.modeling.updateProperties(task, const <String, Object?>{'name': 'Audit'});
  modeler.autoPlace.append(start, task);
  modeler.undo();
  modeler.redo();
  print('XML bytes: ${modeler.saveXmlSync().xml.length}');
  modeler.dispose();
}
```

## Capabilities

- `HeadlessBpmnModeler` with Process, Collaboration, Choreography, and Conversation modeling + undo/redo
- `BpmnRules`, `BpmnUpdater`, `BpmnReplace`, `BpmnLayouter`, and `BpmnAutoLayout`
- `BpmnLinter` rule engine, JSON Element Templates registry/application/upgrade, and `BpmnTokenSimulator`
- Pure Dart — zero Flutter, WebView, or JavaScript runtime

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

- **Excluded dependencies:** Does not include Flutter UI widgets, ERD, or collaboration.
- **Related packages:**
- `coim_flutter_bpmn` (full Flutter SDK)
- `coim_bpmn_collab` (live collaboration adapter)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_bpmn_modeler/](https://diagrams.coim.uk/api/coim_bpmn_modeler/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_modeler](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_modeler)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
