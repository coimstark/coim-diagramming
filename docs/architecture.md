# Architecture Guide

## Package Dependency Graph

```
        diagram_core  (Pure Dart)        bpmn_moddle  (Pure Dart)
             ^                                ^
             |                                |
             +---------------+----------------+
                             |
                       bpmn_modeler  (Pure Dart BPMN engine)
                             ^
                             |
      diagram_flutter  <-----+----->  bpmn_flutter  (Public Flutter SDK)
     (Flutter Canvas/Gestures)             ^
                                           |
                                        example  (Reference App)
```

Strict isolation invariants (enforced in CI):
- `diagram_core`, `bpmn_moddle`, and `bpmn_modeler` never import `package:flutter`, `dart:ui`, `dart:html`, `dart:js`, or `dart:ffi`.
- `diagram_flutter` never imports `bpmn_*` packages, keeping the canvas and interaction engine reusable for arbitrary diagram domains.
- Zero `WebView`, JavaScript engines, DOM/CSS, or runtime network dependencies.

## Core Design Principles

### 1. Synchronized Semantic + Graphical + Undo Pipeline
Every modeling operation flows through `CommandStack`:
1. UI gesture or programmatic call invokes `BpmnModeling` / `Modeling`.
2. `CommandHandler.execute` mutates `DiagramCanvas` & `ElementRegistry` while recording exact inverse state for `revert`.
3. `BpmnUpdater` listens to command completion/reversion and synchronizes the BPMN semantic `ModdleElement` tree (`flowElements`, `participants`, `laneSets`, `incoming`/`outgoing`, `attachedToRef`) and `bpmndi` `dc:Bounds`/`dc:Point`s inside the same atomic command.
4. `DiagramSceneController` batches imports (`import.render.start` .. `import.render.complete`) before rebuilding `SpatialIndex` once, keeping post-import mutations atomic and bumping `sceneRevision` without rebuilding widget trees per element.

### 2. Retained Scene, Layered Canvas & Minimap Caching
`DiagramCanvasWidget` stacks three `CustomPaint` layers inside separate `RepaintBoundary` widgets:
1. **Background (`DiagramBackgroundPainter`)**: fills canvas background and draws batched adaptive dot (`drawRawPoints`) or line grids.
2. **Scene (`DiagramScenePainter`)**: repaints only on structural `sceneRevision` or viewport changes, queries QuadTree `SpatialIndex` for visible elements + margin, and renders in deterministic order (`baseShapes` -> `connections` -> `attachedShapes` -> `labels`) using `DiagramRenderCache` (bounded LRU 2,048 `Path` + `TextPainter` entries) and `DiagramLodLevel` (`overview`/`normal`/`detailed`).
3. **Interaction (`DiagramInteractionPainter`)**: repaints on `interactionRevision` (selection changes, hover, drag ghosts, resize/drop/attach/reconnect/midpoint previews, lasso box, `SnapGuide`s) without repainting the retained scene layer.

`BpmnMinimap` separates `_MinimapScenePainter` (`RepaintBoundary` keyed to `sceneRevision` with batched connection paths) from `_MinimapViewportPainter` (`RepaintBoundary` driven directly by `viewport`), keeping panning/zooming 100% free of N-element minimap redraws.

### 3. Responsive Layout & Mobile-First Gesture State Machine
`BpmnModeler` adapts cleanly via viewport width (`< 680 px` Smartphone, `680–1079 px` Tablet, `>= 1080 px` Desktop with resizable side splitters):
- **Two or more pointers** preempt single-pointer interactions into pinch-zoom + 2-finger pan.
- **Selected-before-drag rule on touch**: dragging an unselected element/container pans the canvas instead of accidentally displacing pools/tasks; dragging a selected element moves it with edge `AutoScrollController` auto-scrolling and alignment snapping.
- **Zoom-independent hit targets**: resize, reconnect, and midpoint handles use fixed screen-space hit radii (`24 px` radius = `48 px` diameter touch target) regardless of canvas zoom.
- **Haptic long-press** (450 ms) opens mobile contextual editing; desktop exposes hover, right-click context menus, and keyboard shortcuts (`Ctrl/Cmd+Z/Y/C/V/D/A/F/+/-/0`, `F2`, `Arrows`, `Tab`/`Shift+Tab`).

### 4. Accessibility & Localization
- `DiagramSemanticsLayer` publishes semantic nodes (`>= 24x24` touchable bounds) for both shapes and connections with element labels, type hints, tap/long-press actions, and `Tab`/`Shift+Tab` keyboard focus traversal.
- `BpmnLocalizations` provides `LocalizationsDelegate<BpmnLocalizations>` (`en`, `de`, `id` + custom key overrides) wired into all `bpmn_flutter` widgets.
