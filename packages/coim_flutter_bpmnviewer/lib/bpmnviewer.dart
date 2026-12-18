/// Public Coim BPMN Viewer entrypoint (`package:coim_flutter_bpmnviewer/bpmnviewer.dart`).
///
/// Provides lightweight read-only BPMN 2.0.2 rendering, pan/zoom, element
/// selection, search, minimap, subprocess drilldown, status markers, SVG/PNG
/// export, and accessibility with zero editing, simulation, FEEL, Element
/// Template, or collaboration dependencies.
library;

export 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
export 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
export 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
export 'package:coim_diagram_scene/coim_diagram_scene.dart';

export 'src/controller/bpmn_status.dart';
export 'src/controller/coim_bpmn_viewer_controller.dart';
export 'src/l10n/bpmn_localizations.dart';
export 'src/rendering/bpmn_icon.dart';
export 'src/rendering/bpmn_png_exporter.dart';
export 'src/rendering/bpmn_renderer.dart';
export 'src/rendering/bpmn_theme.dart';
export 'src/widgets/coim_bpmn_search_overlay.dart';
export 'src/widgets/coim_bpmn_viewer.dart';
