# Architecture

```text
your Flutter app ──▶ coim_diagram_flutter ──▶ coim_diagram_core
                                                     ▲
                     coim_collab_server ─────────────┘
```

- **`coim_diagram_flutter`** draws diagrams and handles input. It is what apps install.
- **`coim_diagram_core`** holds everything that does not need a screen: document models, import
  and export, validation, editing commands, layout, FEEL, and the collaboration protocol. It
  runs on servers and in command-line tools.
- **`coim_collab_server`** adds networking, authentication, authorization, and storage. It is
  deployed on its own and is not part of any client.

## Libraries instead of packages

Dart compiles only the libraries an app reaches, so features are separated by library rather
than by package:

| Import | Contains |
| --- | --- |
| `<domain>_viewer.dart` | Model, formats, and read-only rendering of one domain |
| `<domain>_editor.dart` | The viewer plus editing |
| `<domain>_collab.dart` | The adapter that shares one domain's edits |
| `diagram_viewer.dart`, `coim_diagram_flutter.dart` | Generic canvases for custom diagram types |
| `collab.dart` | Collaboration session and widgets without a domain |
| `feel.dart` | FEEL |

`tools/ci/check_imports.py` follows every import and fails when a viewer reaches editing code,
one domain reaches another, collaboration leaks into a standalone library, or the core reaches
Flutter. The [measured result](benchmarks.md#release-size) is that a viewer-only app stays
much smaller than an app with the editor.

## Rendering

`DiagramViewerCanvasWidget` (read-only) and `DiagramCanvasWidget` (interactive) paint in
isolated layers:

1. Background and grid.
2. The scene, found through a quadtree index and drawn from cached paths and text.
3. Selection and interaction, plus `foregroundPainter` and `overlayBuilder` for your own layers.

Touch, mouse, stylus, and keyboard share one gesture model: two fingers always pan and zoom,
touch must select an element before dragging it, and touch targets keep their size at any zoom.

## Editing

Every change is a command on a `CommandStack`. A command updates the document, its layout, the
scene, and the spatial index together, and can be undone. Collaboration observes the same
commands; edits from other people are applied without entering your undo history.
