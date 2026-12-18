# Coim Ecosystem Architecture

## 19-Package, 4-Tier Acyclic Topology

```text
Tier 1 (leaf pure Dart):
  coim_diagram_scene        coim_bpmn_moddle          coim_feel

Tier 2 (pure Dart + Flutter viewer engine):
  coim_diagram_core         coim_diagram_flutter_viewer
  coim_bpmn_viewer_core     coim_erd_core             coim_collab_core

Tier 3 (modelers, public viewers, Flutter editing/collab, server):
  coim_diagram_flutter      coim_bpmn_modeler         coim_erd_modeler
  coim_flutter_bpmnviewer   coim_flutter_erdviewer
  coim_collab_server        coim_flutter_collab

Tier 4 (full public domain SDKs + domain collaboration adapters):
  coim_flutter_bpmn         coim_flutter_erd
  coim_bpmn_collab          coim_erd_collab
```

## Pay-For-What-You-Use Isolation Invariants (Enforced in CI & `pubspec.lock`)

1. **Zero WebView / JS / DOM / FFI:** No production package imports `dart:html`, `dart:js`, `dart:ffi`, or WebView APIs.
2. **Pure-Dart portability:** All 12 non-Flutter packages never import `package:flutter` or `dart:ui`.
3. **Domain-independent foundations:** `coim_diagram_scene`, `coim_diagram_core`, `coim_diagram_flutter_viewer`, and `coim_diagram_flutter` never import `coim_bpmn_*`, `coim_erd_*`, `coim_feel`, or `coim_collab_*`.
4. **Viewer-first separation:**
   - `coim_flutter_bpmnviewer` never pulls `coim_bpmn_modeler`, `coim_diagram_core`, `coim_diagram_flutter`, `coim_feel`, simulation, templates, or collaboration.
   - `coim_flutter_erdviewer` never pulls `coim_erd_modeler`, `coim_diagram_core`, `coim_diagram_flutter`, `coim_bpmn_*`, `coim_feel`, or collaboration.
5. **Cross-domain isolation:** ERD packages never import BPMN or FEEL.
6. **Optional collaboration:** Standalone viewers and editors never depend on `coim_collab_*`. `coim_collab_core`, `coim_collab_server`, and `coim_flutter_collab` never import BPMN, ERD, `coim_diagram_core`, or `coim_diagram_flutter`, enabling live read-only monitoring (`coim_flutter_bpmnviewer` + `coim_flutter_collab`) with zero editing dependencies.

## Retained Layered Rendering & Mobile-First Interaction

`DiagramViewerCanvasWidget` (read-only) and `DiagramCanvasWidget` (editing) render via `RepaintBoundary`-isolated `CustomPainter` layers:
1. Background / adaptive grid (`DiagramBackgroundPainter`).
2. Retained scene queried via QuadTree `SpatialIndex` + LRU `DiagramRenderCache` (`DiagramScenePainter`).
3. Ephemeral selection/interaction overlay (`DiagramViewerSelectionPainter` / `DiagramInteractionPainter`), plus extension slots (`foregroundPainter` and `overlayBuilder`) used by optional collaboration overlays (`CoimCollabPresencePainter`, `CoimCollabCommentBadges`).

All platforms share unified gesture arbitration (two-finger pinch/pan preemption, selected-before-drag pan safety on touch, 48 px+ screen-space hit targets regardless of zoom, haptic context pads, desktop mouse/stylus/keyboard shortcuts, and `Semantics`).
