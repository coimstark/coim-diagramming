# coim_bpmn_moddle

**Tier 1 · Pure-Dart BPMN Metamodel** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Pure-Dart BPMN 2.0.2 metamodel with deterministically generated BPMN, BPMNDI, DC, DI, Camunda 7, Zeebe, `color`, and `bioc` descriptors plus lossless streaming XML parsing and serialization.

## Why Choose `coim_bpmn_moddle`

Standalone XML and metamodel foundation for server-side validation, ETL pipelines, headless tooling, and Coim BPMN viewers/modelers. Zero Flutter or editing dependencies.

## Installation

```sh
dart pub add coim_bpmn_moddle
```

## Quick Start

```dart
import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

void main() {
  const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:custom="https://example.com/custom"
  id="Defs_1" targetNamespace="https://diagrams.coim.uk">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start" custom:priority="high" />
  </bpmn:process>
</bpmn:definitions>''';

  final moddle = BpmnModdle();
  final result = moddle.fromXmlSync(xml);
  final defs = result.rootElement as BpmnDefinitions;
  final exported = moddle.toXmlSync(defs, format: true).xml;
  print('Preserves custom attr: ${exported.contains('custom:priority="high"')}');
}
```

## Capabilities

- Deterministically generated strongly typed classes for OMG BPMN 2.0.2, BPMNDI, DC, DI, Camunda 7, Zeebe, and color/bioc
- Streaming XML parser and lossless round-trip serializer preserving unknown extension attributes and elements
- Reference resolution, namespaces, structured diagnostics, and XML safety limits (entity/depth/size guards)
- Pure Dart — runs on servers, CLIs, mobile, and desktop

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

- **Excluded dependencies:** Does not include diagram geometry/layout, editing rules, FEEL, ERD, Flutter, or collaboration.
- **Related packages:**
- `coim_bpmn_viewer_core` (rendering & SVG export)
- `coim_bpmn_modeler` (headless modeling)

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_bpmn_moddle/](https://diagrams.coim.uk/api/coim_bpmn_moddle/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_moddle](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_bpmn_moddle)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
