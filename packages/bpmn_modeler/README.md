# bpmn_modeler

Pure-Dart headless BPMN 2.0.2 modeling engine modeled on [`bpmn-js`](https://github.com/bpmn-io/bpmn-js), [`bpmnlint`](https://github.com/bpmn-io/bpmnlint), [`bpmn-js-differ`](https://github.com/bpmn-io/bpmn-js-differ), [`bpmn-auto-layout`](https://github.com/bpmn-io/bpmn-auto-layout), and [`bpmn-js-token-simulation`](https://github.com/bpmn-io/bpmn-js-token-simulation).

## Installation

```yaml
dependencies:
  bpmn_modeler: ^0.1.0
```

## Capabilities

- Headless `HeadlessBpmnModeler` keeping semantic `ModdleElement`, BPMNDI, graph shapes/connections, and undo/redo history synchronized.
- 26 `BpmnBehavior` modules, `BpmnRules`, `BpmnUpdater`, `BpmnLayouter`, `BpmnReplace`, `BpmnImporter`, plus OMG BPMN 2.0.2 Choreography & Conversation modeling.
- Built-in `BpmnAutoLayout` (incl. collaborations/lanes), `BpmnDiffer`, `BpmnLinter` (29 rules + undoable `BpmnLintQuickFixProvider`), `BpmnTokenSimulator` (77/77 upstream differential scenarios), `FeelParser`/`FeelCompletion`, `ElementTemplateRegistry`/`ElementTemplateApplicator`, and `BpmnSvgExporter`.

## Attribution

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [example/main.dart](example/main.dart).
