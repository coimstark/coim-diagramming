/// Lightweight pure-Dart read-only BPMN 2.0.2 importer, scene builder,
/// choreography/conversation utilities, and SVG exporter.
///
/// Contains zero command-stack, rules, modeling, auto-layout, linting, diffing,
/// token simulation, FEEL, or element-template dependencies.
library;

export 'src/bpmn_viewer_element_factory.dart';
export 'src/export/bpmn_path_map.dart';
export 'src/export/bpmn_svg_exporter.dart';
export 'src/headless_bpmn_viewer.dart';
export 'src/import/bpmn_importer.dart';
export 'src/import/bpmn_tree_walker.dart';
export 'src/util/annotation_util.dart';
export 'src/util/choreography_util.dart';
export 'src/util/di_util.dart';
export 'src/util/drilldown_util.dart';
export 'src/util/element_size_util.dart';
export 'src/util/label_util.dart';
export 'src/util/model_util.dart';
