# AGENTS.md — Coim Native Diagramming Ecosystem Guide

## Overview

**Coim** is a modular, pay-for-what-you-use native Dart & Flutter diagramming
ecosystem (zero WebView, zero embedded browser, zero JS runtime in production).
It covers **8 complete diagramming domains** plus an optional pure-Dart + Flutter
real-time collaboration stack across Android, iOS, iPadOS, macOS, Windows, and Linux.

## Public Consumer Packages (8 Domains × 2 Packages)

Each domain publishes exactly two public Flutter packages (no separate modeler
package); the full domain SDK re-exports its viewer:

| Domain | Full SDK | Lightweight Viewer |
| --- | --- | --- |
| BPMN 2.0.2 | `coim_flutter_bpmn` | `coim_flutter_bpmnviewer` |
| ERD | `coim_flutter_erd` | `coim_flutter_erdviewer` |
| DMN 1.3 | `coim_flutter_dmn` | `coim_flutter_dmnviewer` |
| CMMN 1.1 | `coim_flutter_cmmn` | `coim_flutter_cmmnviewer` |
| UML 2.5 (all 14 types) | `coim_flutter_uml` | `coim_flutter_umlviewer` |
| Flowchart | `coim_flutter_flowchart` | `coim_flutter_flowchartviewer` |
| Mind Map | `coim_flutter_mindmap` | `coim_flutter_mindmapviewer` |
| Workflow | `coim_flutter_workflow` | `coim_flutter_workflowviewer` |

## 49 Workspace Packages (4-Tier Acyclic Topology)

- **Tier 1 (leaf pure Dart — 3):** `coim_diagram_scene`, `coim_bpmn_moddle`, `coim_feel`
- **Tier 2 (pure Dart cores & Flutter viewer foundation — 11):** `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_bpmn_viewer_core`, `coim_erd_core`, `coim_dmn_core`, `coim_cmmn_core`, `coim_uml_core`, `coim_flowchart_core`, `coim_mindmap_core`, `coim_workflow_core`, `coim_collab_core`
- **Tier 3 (modelers, lightweight viewers, collab server & UI — 19):** `coim_diagram_flutter`, `coim_bpmn_modeler`, `coim_erd_modeler`, `coim_dmn_modeler`, `coim_cmmn_modeler`, `coim_uml_modeler`, `coim_flowchart_modeler`, `coim_mindmap_modeler`, `coim_workflow_modeler`, `coim_flutter_bpmnviewer`, `coim_flutter_erdviewer`, `coim_flutter_dmnviewer`, `coim_flutter_cmmnviewer`, `coim_flutter_umlviewer`, `coim_flutter_flowchartviewer`, `coim_flutter_mindmapviewer`, `coim_flutter_workflowviewer`, `coim_collab_server`, `coim_flutter_collab`
- **Tier 4 (full domain SDKs & domain collab adapters — 16):** `coim_flutter_bpmn`, `coim_flutter_erd`, `coim_flutter_dmn`, `coim_flutter_cmmn`, `coim_flutter_uml`, `coim_flutter_flowchart`, `coim_flutter_mindmap`, `coim_flutter_workflow`, `coim_bpmn_collab`, `coim_erd_collab`, `coim_dmn_collab`, `coim_cmmn_collab`, `coim_uml_collab`, `coim_flowchart_collab`, `coim_mindmap_collab`, `coim_workflow_collab`

## Non-Negotiables

1. Pure-Dart packages (30) must never import `package:flutter`, `dart:ui`, `dart:html`, `dart:js`, or `dart:ffi`.
2. Generic foundation (`coim_diagram_scene`, `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_diagram_flutter`) must never import any domain, `coim_feel`, or `coim_collab_*` package.
3. All 8 domains remain mutually isolated (only `coim_bpmn_modeler`/`coim_flutter_bpmn` and `coim_dmn_modeler`/`coim_flutter_dmn` may import `coim_feel`).
4. Lightweight viewer packages (`coim_flutter_*viewer`) must never depend on editors, `coim_diagram_core`, `coim_diagram_flutter`, `coim_feel`, simulation, templates, or collaboration.
5. Collaboration foundation (`coim_collab_core`, `coim_collab_server`, `coim_flutter_collab`) must never import domain packages or editing engines.
6. Generated files (`*.g.dart`) must remain SHA-256 deterministic and committed.
7. Do NOT publish externally to `pub.dev` or push Git remotes without explicit owner authorization.
