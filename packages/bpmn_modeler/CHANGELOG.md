# Changelog

## 0.1.0

- Initial release of `bpmn_modeler`: pure-Dart headless BPMN 2.0.2 modeling engine (`HeadlessBpmnModeler`, 26 behaviors, `BpmnRules`, `BpmnUpdater`, `BpmnLayouter`, `BpmnReplace`, `BpmnImporter` with multi-plane drilldown).
- Added `BpmnAutoLayout` (incl. multi-pool collaborations & lanes), `BpmnDiffer`, `BpmnLinter` (29 rules + undoable `BpmnLintQuickFixProvider`), and `BpmnSvgExporter`.
- Added full `BpmnTokenSimulator` (`TokenScope`, `SimulatorSubscription`, 17 behaviors, concurrent instances, replay history, deadlock & unsupported diagnostics) verified `77/77` against `bpmn-js-token-simulation@1.1.0`.
- Added pure-Dart DMN FEEL lexer/parser/variable extractor/completion (`FeelParser`, `FeelCompletion`) and JSON Element Templates engine (`ElementTemplateRegistry`, `ElementTemplateApplicator`).
- Added OMG BPMN 2.0.2 Choreography & Conversation modeling, rules, participant-band DI lifecycle, and SVG export beyond upstream `bpmn-js` Process/Collaboration scope.
- Added standalone `THIRD_PARTY_NOTICES.md` attribution.
