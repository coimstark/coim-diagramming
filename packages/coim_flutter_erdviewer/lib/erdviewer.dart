/// Public Coim ERD Viewer entrypoint (`package:coim_flutter_erdviewer/erdviewer.dart`).
///
/// Lightweight read-only ERD rendering, Crow's Foot notation, column hit
/// testing, search, minimap, SVG/PNG export, and optional collaboration
/// extension slots with zero BPMN, editing, or collaboration dependencies.
library;

export 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
export 'package:coim_diagram_scene/coim_diagram_scene.dart';
export 'package:coim_erd_core/coim_erd_core.dart';

export 'src/coim_erd_search_overlay.dart';
export 'src/coim_erd_viewer.dart';
export 'src/coim_erd_viewer_controller.dart';
export 'src/erd_element_renderer.dart';
export 'src/erd_localizations.dart';
export 'src/erd_png_exporter.dart';
export 'src/erd_theme.dart';
