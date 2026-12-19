import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/workflow_json_codec.dart';
import '../export/workflow_svg_exporter.dart';
import '../model/workflow_model.dart';
import '../validation/workflow_validator.dart';
import 'workflow_scene_builder.dart';

class HeadlessWorkflowViewer {
  HeadlessWorkflowViewer({DiagramScene? scene, WorkflowNodeCatalog? catalog})
    : diagramScene = scene ?? DiagramScene(),
      catalog = catalog ?? WorkflowNodeCatalog();

  final DiagramScene diagramScene;
  final WorkflowNodeCatalog catalog;
  WorkflowDocument? _document;

  WorkflowDocument? get document => _document;
  EventBus get eventBus => diagramScene.eventBus;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  DiagramCanvas get canvas => diagramScene.canvas;
  Selection get selection => diagramScene.selection;

  static String resolveLabel(DiagramElement el) => switch (el.businessObject) {
    final WorkflowNode n => n.title,
    final WorkflowGroup g => g.name,
    final WorkflowEdge e => e.label,
    _ => '',
  };

  WorkflowDocument importJson(String json) {
    final d = const WorkflowJsonCodec().decode(json);
    importDocument(d);
    return d;
  }
  WorkflowDocument importBytes(Uint8List bytes) => importJson(utf8.decode(bytes));
  void importDocument(WorkflowDocument doc) {
    _document = doc;
    const WorkflowSceneBuilder().build(doc, catalog, diagramScene);
    eventBus.fire('import.done', {'document': doc});
  }
  List<WorkflowValidationIssue> validate() =>
      _document == null ? const [] : const WorkflowValidator().validate(_document!, catalog);
  String exportJson({bool pretty = true}) =>
      _document == null ? '' : const WorkflowJsonCodec().encode(_document!, pretty: pretty);
  String exportSvg({bool dark = false}) => _document == null
      ? ''
      : const WorkflowSvgExporter().export(_document!, catalog: catalog, dark: dark);
  void dispose() => diagramScene.dispose();
}
