# Changelog

## 0.1.0

Initial production release of the `bpmn-dart` native Dart & Flutter BPMN 2.0.2 SDK (`diagram_core`, `bpmn_moddle`, `bpmn_modeler`, `diagram_flutter`, `bpmn_flutter`). Zero WebView, zero browser, zero JavaScript runtime in production.

### Core Packages & Features
- **`diagram_core`**: Framework-independent pure-Dart diagram engine (`CommandStack` with atomic transactions & rollback, `EventBus`, `Rules`, QuadTree `SpatialIndex`, `ManhattanLayout`, `GeometricConnectionDocking`, snapping, align/distribute, copy/paste, space tool, auto-place, auto-resize, `AutoScrollController`, `KeepSelectionVisible`, `DiagramScheduler`, `DiagramTranslator`).
- **`bpmn_moddle`**: Deterministic code-generated BPMN 2.0.2 + BPMNDI + DC + DI + `bioc`/`color` + Camunda 7 + Camunda 8 / Zeebe metamodel (`10` `*.g.dart` files verified via FIPS 180-4 SHA-256 `tools/codegen/bin/verify_codegen.dart`), dynamic `ModdlePackageDescriptor` registration, lossless XML round-trip, and structured parse/security diagnostics.
- **`bpmn_modeler`**: Headless BPMN modeling engine (`HeadlessBpmnModeler`, 26 behaviors, `BpmnRules`, `BpmnUpdater`, `BpmnLayouter`, `BpmnReplace`, `BpmnImporter` with multi-plane drilldown), `BpmnAutoLayout` (incl. collaborations/lanes), `BpmnDiffer`, `BpmnLinter` (29 rules + undoable `BpmnLintQuickFixProvider`), `BpmnTokenSimulator` (full `TokenScope` / `SimulatorSubscription` / 17 behaviors / replay history / deadlock diagnostics), pure-Dart DMN FEEL lexer/parser/variable extractor/completion (`FeelParser`, `FeelCompletion`), pure-Dart JSON Element Templates engine (`ElementTemplateRegistry`, `ElementTemplateApplicator`), OMG BPMN 2.0.2 Choreography & Conversation modeling, and `BpmnSvgExporter`.
- **`diagram_flutter`**: BPMN-agnostic Flutter Canvas renderer (`DiagramCanvasWidget`, `RepaintBoundary` layers, bounded `Path`/`TextPainter` caches, adaptive LOD), mobile-first multi-touch/stylus/mouse/keyboard gesture state machine, inline `DiagramDirectEditor`, overlays, and `Semantics`.
- **`bpmn_flutter`**: Public responsive Flutter SDK (`BpmnViewer`, `BpmnModeler`, `BpmnModelerController`, two-layer `BpmnMinimap`, `BpmnElementRenderer`, vector `BpmnSymbolIcon`, `BpmnPngExporter`), full Camunda 7 (17 groups) & Camunda 8 / Zeebe (14 groups) properties panels, searchable `BpmnElementTemplatePicker`, native `BpmnFeelEditor`, Choreography & Conversation rendering/palette/properties, `BpmnLintPanel`, `BpmnSimulationControls`, `BpmnLocalizations` (`en`, `de`, `id`), and public extension contracts.

### Release Engineering & Verification
- **166 audited capabilities** in `upstream/compatibility_matrix.json`: `109 verified_equivalent`, `52 verified_native_equivalent`, `4 intentionally_different`, `1 not_applicable`, `0 partially_implemented`.
- **7 upstream differential oracles** (`--verify-oracle` negative controls): `compare_moddle` (`612/612`), `compare_modeler` (`22/22`), `compare_differ` (`28/28`), `compare_linter` (`212/212`, `2,387` exact rule reports), `compare_auto_layout` (`166/166`), `compare_rendering` (`6/6`, incl. `04_data_artifacts_colors` `28/28` & `complex.bpmn` `389/389`), and `compare_simulation` (`77/77`).
- **Permanent release tooling** under `tools/release/`: `release_manifest.json`, `verify_release_consumers.py`, and `verify_repo_reproducibility.py`.
