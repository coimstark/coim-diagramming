# bpmn_flutter

Native Flutter BPMN 2.0.2 viewer, responsive mobile/tablet/desktop modeler, properties editor, Element Templates, FEEL editor, Choreography & Conversation support, minimap, search, linting UI, PNG export, and local visual token simulation SDK. Zero WebView and zero JavaScript runtime.

## Installation

```yaml
dependencies:
  bpmn_flutter: ^0.1.0
```

## Quick Start

```dart
final controller = BpmnModelerController();
controller.createDiagram();

BpmnModeler(controller: controller);
```

## Capabilities

- `BpmnViewer` and `BpmnModeler` adapting across smartphones (`< 680 px`), tablets (`680–1079 px`), and desktops (`>= 1080 px`).
- Native `BpmnPropertiesPanel` covering Standard BPMN, Camunda 7 (17 groups), Camunda 8 / Zeebe (14 groups), dynamic `registerModdlePackage` extensions, searchable `BpmnElementTemplatePicker`, and native `BpmnFeelEditor`.
- OMG BPMN 2.0.2 Choreography & Conversation rendering, context-aware palette, and properties.
- `BpmnMinimap`, `BpmnLintPanel` (undoable quick fixes), `BpmnSimulationControls` (with history/replay), `BpmnPngExporter`, `BpmnLocalizations` (`en`, `de`, `id`), and public extension contracts.

## Attribution

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [example/main.dart](example/main.dart).
