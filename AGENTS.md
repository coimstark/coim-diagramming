# AGENTS.md — Coim Native Diagramming Ecosystem Guide

## Overview

**Coim** is a modular, pay-for-what-you-use native Dart & Flutter diagramming
ecosystem (zero WebView, zero embedded browser, zero JS runtime in production).
It preserves the complete `bpmn-dart` BPMN 2.0.2 SDK (`baseline-bpmn-dart-v0.1.0`)
while adding viewer-first public packages, a full native ERD domain, and an
optional pure-Dart + Flutter live collaboration stack.

## Public Consumer Packages

Each domain publishes exactly two public Flutter packages (no separate modeler
package); the full domain SDK re-exports its viewer:

- `coim_flutter_bpmnviewer` (`import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';`)
- `coim_flutter_bpmn` (`import 'package:coim_flutter_bpmn/bpmn.dart';`)
- `coim_flutter_erdviewer` (`import 'package:coim_flutter_erdviewer/erdviewer.dart';`)
- `coim_flutter_erd` (`import 'package:coim_flutter_erd/erd.dart';`)

Future convention (not yet implemented): `coim_flutter_{dmn,cmmn,uml,flowchart,mindmap,workflow}` + `*viewer`.

## 19 Workspace Packages (4-Tier Acyclic Topology)

- **Tier 1 (leaf pure Dart):** `coim_diagram_scene`, `coim_bpmn_moddle`, `coim_feel`
- **Tier 2:** `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_bpmn_viewer_core`, `coim_erd_core`, `coim_collab_core`
- **Tier 3:** `coim_diagram_flutter`, `coim_bpmn_modeler`, `coim_erd_modeler`, `coim_flutter_bpmnviewer`, `coim_flutter_erdviewer`, `coim_collab_server`, `coim_flutter_collab`
- **Tier 4:** `coim_flutter_bpmn`, `coim_flutter_erd`, `coim_bpmn_collab`, `coim_erd_collab`

## Common Commands

```bash
flutter pub get
dart run tools/codegen/bin/verify_codegen.dart
python3 tools/benchmarks/measure_footprint.py
dart run benchmarks/bin/run_ecosystem_benchmarks.dart
python3 tools/release/verify_release_consumers.py
python3 tools/release/verify_repo_reproducibility.py
node tools/differential/compare_moddle.mjs --verify-oracle
```

## Non-Negotiables

1. Pure-Dart packages must never import `package:flutter`, `dart:ui`, `dart:html`, `dart:js`, or `dart:ffi`.
2. Generic foundation (`coim_diagram_scene`, `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_diagram_flutter`) must never import `coim_bpmn_*`, `coim_erd_*`, `coim_feel`, or `coim_collab_*`.
3. ERD packages must never import `coim_bpmn_*` or `coim_feel`.
4. Viewer packages must never depend on editors, `coim_diagram_core`, `coim_diagram_flutter`, `coim_feel`, simulation, templates, or collaboration.
5. Collaboration foundation (`coim_collab_core`, `coim_collab_server`, `coim_flutter_collab`) must never import domain packages or editing engines.
6. Generated files (`*.g.dart`) must remain SHA-256 deterministic and committed.
7. Do NOT publish externally to `pub.dev` or push Git remotes without explicit owner authorization.
