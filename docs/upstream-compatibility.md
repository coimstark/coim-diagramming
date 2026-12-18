# Upstream Research, Compatibility & Verification Evidence

`bpmn-dart` uses the pinned [`bpmn-io`](https://github.com/bpmn-io) repositories tracked in [`upstream/manifest.json`](../upstream/manifest.json) and the OMG BPMN 2.0.2 specification as behavioral references, backed by automated differential test oracles under [`tools/differential/`](../tools/differential/) and the machine-readable [`upstream/compatibility_matrix.json`](../upstream/compatibility_matrix.json).

## Scope Distinctions

1. **OMG BPMN 2.0.2 Metamodel Scope (`bpmn_moddle`)**: Complete typed metamodel generated deterministically from `bpmn.json`, `bpmndi.json`, `dc.json`, `di.json` plus `bioc`, `color`, `camunda`, and `zeebe`. Parses, validates, and losslessly round-trips Processes, Collaborations, Choreography, Conversation, unknown namespaces, attributes, and `bpmn:ExtensionElements`.
2. **`bpmn-js` Core Visual Modeling Scope (`bpmn_modeler`, `bpmn_flutter`)**: Covers BPMN Processes, Collaborations, Pools/Participants, nested Lanes, SubProcesses (expanded, collapsed multi-plane drilldown, EventSubProcess, AdHocSubProcess, Transaction), CallActivities, Events (Start/Intermediate/End/Boundary, Catch/Throw, Interrupting/Non-Interrupting, all event definitions), Gateways (XOR, AND, OR, Complex, EventBased, ParallelEventBased), Tasks/Activities (loop/MI/compensation markers), Data Objects/Stores, Groups, Text Annotations, Sequence/Message/Association flows.
3. **OMG Choreography & Conversation Standard Extensions (Beyond Upstream `bpmn-js`)**: Native modeling, BPMNDI band/link synchronization, Canvas/SVG/PNG rendering, context-aware palette, and properties for `ChoreographyTask`, `SubChoreography` (expanded & collapsed), `CallChoreography`, Participant Bands (initiating shading, message envelopes, multi-instance `|||`), `Conversation`, `SubConversation`, `CallConversation`, and `ConversationLink`. Explicitly tested against OMG BPMN 2.0.2 semantics without altering Process/Collaboration parity.
4. **`diagram-js` Generic Engine Scope (`diagram_core`, `diagram_flutter`)**: Graph model, `ElementRegistry`, `EventBus`, `CommandStack`, `Rules`, QuadTree `SpatialIndex`, `ManhattanLayout`, `GeometricConnectionDocking`, copy/paste, align/distribute, space tool, snapping, auto-place, auto-resize, overlays, direct editing, multi-pointer mobile touch/stylus/mouse/keyboard gesture state machine, plus native replacements for `i18n`, `auto-scroll`, `keep-selection-visible`, and `scheduler`.
5. **Optional Upstream Ecosystem Extensions**: Included directly in Pure-Dart / Flutter packages (`bpmnlint`, `bpmn-js-differ`, `bpmn-auto-layout`, `bpmn-js-token-simulation`, `diagram-js-minimap`, Camunda 7 / Zeebe properties providers, JSON Element Templates, DMN FEEL language parser/completion/editor).
6. **Native Flutter Enhancements**: Mobile-first selected-before-drag pan safety, zoom-independent 48 px+ hit targets, `BpmnLocalizations` (`en`, `de`, `id`), undoable lint quick fixes, multi-pool collaboration extension in `BpmnAutoLayout`, and native PNG export (`BpmnPngExporter`).

## Pinned Upstream Revisions

28 upstream repositories are tracked in [`upstream/manifest.json`](../upstream/manifest.json) (see [`THIRD_PARTY_NOTICES.md`](../THIRD_PARTY_NOTICES.md) for license attributions):

| Upstream Package | Pinned Version | Commit (12-char) | License |
| --- | --- | --- | --- |
| `bpmn-js` | `18.33.1` | `ec91aa7407a6` | `SEE LICENSE IN LICENSE` |
| `diagram-js` | `15.30.1` | `067dd3cb625b` | `MIT` |
| `bpmn-moddle` | `10.4.0` | `045efd23c501` | `MIT` |
| `moddle` | `8.2.1` | `fb53497515b2` | `MIT` |
| `moddle-xml` | `13.0.0` | `9487fea85c52` | `MIT` |
| `bpmn-auto-layout` | `2.0.0-alpha.2` | `b708f69cacc5` | `MIT` |
| `bpmn-js-headless` | `0.2.0` | `1b806a6219f0` | `null` |
| `bpmn-js-properties-panel` | `5.65.4` | `0a565abb4962` | `MIT` |
| `bpmnlint` | `12.2.0` | `bbebb52d86da` | `MIT` |
| `bpmn-js-token-simulation` | `1.1.0` | `03e8b48fb467` | `MIT` |
| `bpmn-js-differ` | `4.0.0` | `f0d4e3043bc5` | `MIT` |
| `bpmn-font` | `0.13.0` | `0517bf642b28` | `SIL` |
| `diagram-js-direct-editing` | `3.6.0` | `e1c59c5d0978` | `MIT` |
| `bpmn-in-color-moddle` | `0.2.0` | `c5ccb4288ff7` | `MIT` |
| `camunda-bpmn-moddle` | `8.0.2` | `44113884e6da` | `MIT` |
| `zeebe-bpmn-moddle` | `2.1.0` | `4f26dbfd19d7` | `MIT` |

## Evidence-Backed Compatibility Summary (166 Audited Capabilities)

Every entry in [`upstream/compatibility_matrix.json`](../upstream/compatibility_matrix.json) classifies its verification evidence without treating method presence or partial coverage as full equivalence:

| Status | Count | Meaning |
| --- | ---: | --- |
| `verified_equivalent` | 109 | Verified against pinned upstream JS/Chrome via automated differential oracle + unit tests |
| `verified_native_equivalent` | 52 | Native Dart/Flutter UI or OMG standard extension verified via automated unit/widget/interaction/golden tests |
| `partially_implemented` | 0 | Remaining partially-implemented items (0) |
| `intentionally_different` | 4 | Deliberate native Flutter architectural departure (e.g. vector `BpmnSymbolIcon` replacing `bpmn-font`, Flutter CustomPaint layers replacing DOM SVG) |
| `not_applicable` | 1 | Browser-only DOM quirk workaround unneeded in Flutter (`hover-fix`) |

## Differential Test Oracles (`tools/differential/`)

All 7 differential harnesses execute directly against pinned upstream npm packages and headless Chrome `bpmn-js@18.33.1` with `--verify-oracle` negative controls proving test sensitivity:

- `node tools/differential/compare_moddle.mjs --verify-oracle` — XML parsing & round-trip against `bpmn-moddle@10.4.0` (612 fixtures)
- `node tools/differential/compare_modeler.mjs --verify-oracle` — Headless modeling commands, rules, DI bounds, undo/redo against `bpmn-js@18.33.1` (22 scenarios)
- `node tools/differential/compare_differ.mjs --verify-oracle` — Model diffing against `bpmn-js-differ@4.0.0` (28 scenarios)
- `node tools/differential/compare_linter.mjs --verify-oracle` — Rule diagnostics against `bpmnlint@12.2.0` (212 fixtures)
- `node tools/differential/compare_auto_layout.mjs --verify-oracle` — Auto-layout against `bpmn-auto-layout@2.0.0-alpha.2` (166 fixtures)
- `node tools/differential/compare_rendering.mjs --verify-oracle` — SVG geometry/bounds/primitives against Chrome `bpmn-js@18.33.1` (6 fixtures including `04_data_artifacts_colors` 28/28 & `complex.bpmn` 389/389 elements)
- `node tools/differential/compare_simulation.mjs --verify-oracle` — Token scopes, subscriptions, event/gateway/subprocess/transaction/compensation execution & diagnostics against `bpmn-js-token-simulation@1.1.0` (77 scenarios)

## Platform Build & Verification Status

| Target | Build Status | Live Runtime / Notes |
| --- | --- | --- |
| Android (`apk`) | Debug & Release APK (`59.7 MB`) builds succeeded | Passed `integration_test/mobile_editing_workflow_test.dart` live on `Senyum_Tablet` AVD (`Android 15`, `SDK 35`, `2560x1600`) + screenshot inspected |
| iOS (`iphonesimulator` / `--no-codesign`) | Simulator Debug & Unsigned Device Release (`20.3 MB`) succeeded | Passed `integration_test/mobile_editing_workflow_test.dart` live on iPhone 17 Simulator + screenshot inspected; physical `coim’s iPhone` profile deploy stopped at interactive code-signing team prompt (left untouched) |
| iPadOS | Uses universal iOS runner (`TARGETED_DEVICE_FAMILY`) | Passed `integration_test/mobile_editing_workflow_test.dart` live on iPad Pro 11-inch (M5) Simulator + screenshot inspected |
| macOS (`macos_arm64`) | Debug, Profile AOT (`71.7 MB`) & Release (`50.7 MB`) builds succeeded | Passed `mobile_editing_workflow_test.dart` & `desktop_workflow_test.dart` + Profile Metal Impeller frame benchmarks |
| Linux / Windows | Build + `desktop_workflow_test.dart` CI jobs configured in `.github/workflows/ci.yml` (`ubuntu-latest`, `windows-latest`) | Windows requires native runner; `ghcr.io/cirruslabs/flutter:stable` (`linux/arm64`) is `1,852 MB` compressed (~4–5 GB extracted) vs `3.9 Gi` free on `/`, so local Docker pull was skipped safely |
