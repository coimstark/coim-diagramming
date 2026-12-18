# diagram_flutter

Native Flutter Canvas rendering, viewport controller, spatial hit testing, inline direct editor, overlays, accessibility semantics, and mobile/tablet/desktop pointer/keyboard gesture engine backed by `diagram_core`.

## Installation

```yaml
dependencies:
  diagram_flutter: ^0.1.0
```

## Capabilities

- Completely BPMN-agnostic: build any custom node-link editor on top of `DiagramCanvasWidget`, `DiagramSceneController`, `DiagramViewportController`, and `DiagramInteractionController`.
- Layered `RepaintBoundary` painters with bounded LRU `Path`/`TextPainter` caches and adaptive LOD tiers.
- Mobile-first multi-touch pinch/pan + selected-before-drag + zoom-independent 48px+ handles, plus desktop hover/right-click/scroll-wheel/keyboard shortcuts.

## Attribution

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [example/main.dart](example/main.dart).
