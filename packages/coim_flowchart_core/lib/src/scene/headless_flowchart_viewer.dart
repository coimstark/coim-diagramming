import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/flowchart_dot_exporter.dart';
import '../codec/flowchart_json_codec.dart';
import '../codec/flowchart_mermaid_codec.dart';
import '../export/flowchart_svg_exporter.dart';
import '../model/flowchart_model.dart';
import '../validation/flowchart_validator.dart';
import 'flowchart_scene_builder.dart';

class HeadlessFlowchartViewer {
  HeadlessFlowchartViewer({DiagramScene? scene, FlowchartNodeCatalog? catalog})
    : diagramScene = scene ?? DiagramScene(),
      catalog = catalog ?? FlowchartNodeCatalog();

  final DiagramScene diagramScene;
  final FlowchartNodeCatalog catalog;
  FlowchartDocument? _document;

  FlowchartDocument? get document => _document;
  EventBus get eventBus => diagramScene.eventBus;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  DiagramCanvas get canvas => diagramScene.canvas;
  Selection get selection => diagramScene.selection;

  static String resolveLabel(DiagramElement el) => switch (el.businessObject) {
    final FlowchartNode n => n.label,
    final FlowchartSwimlane s => s.name,
    final FlowchartGroup g => g.name,
    final FlowchartEdge e => e.label,
    _ => '',
  };

  FlowchartDocument importJson(String json) {
    final d = const FlowchartJsonCodec().decode(json);
    importDocument(d);
    return d;
  }

  FlowchartDocument importMermaid(String mermaid) {
    final d = const FlowchartMermaidCodec().decode(mermaid);
    importDocument(d);
    return d;
  }

  FlowchartDocument importBytes(Uint8List bytes) {
    final txt = utf8.decode(bytes);
    return txt.trimLeft().startsWith('{') ? importJson(txt) : importMermaid(txt);
  }

  void importDocument(FlowchartDocument doc) {
    _document = doc;
    const FlowchartSceneBuilder().build(doc, diagramScene, catalog: catalog);
    eventBus.fire('import.done', {'document': doc});
  }

  List<FlowchartValidationIssue> validate() =>
      _document == null ? const <FlowchartValidationIssue>[] : const FlowchartValidator().validate(_document!);

  String exportJson({bool pretty = true}) =>
      _document == null ? '' : const FlowchartJsonCodec().encode(_document!, pretty: pretty);

  String exportMermaid() => _document == null ? '' : const FlowchartMermaidCodec().encode(_document!);
  String exportDot() => _document == null ? '' : const FlowchartDotExporter().export(_document!);
  String exportSvg({bool dark = false}) => _document == null
      ? ''
      : const FlowchartSvgExporter().export(
          _document!,
          dark: dark,
          catalog: catalog,
        );

  void dispose() => diagramScene.dispose();
}
