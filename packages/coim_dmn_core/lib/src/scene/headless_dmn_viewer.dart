import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/dmn_json_codec.dart';
import '../export/dmn_svg_exporter.dart';
import '../model/dmn_model.dart';
import '../validation/dmn_validator.dart';
import '../xml/dmn_xml_codec.dart';
import 'dmn_scene_builder.dart';

/// Lightweight pure-Dart read-only DMN 1.3 viewer (zero editing dependencies).
class HeadlessDmnViewer {
  HeadlessDmnViewer({DiagramScene? scene})
    : diagramScene = scene ?? DiagramScene();

  final DiagramScene diagramScene;
  DmnDefinitions? _definitions;

  DmnDefinitions? get definitions => _definitions;
  EventBus get eventBus => diagramScene.eventBus;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  DiagramCanvas get canvas => diagramScene.canvas;
  Selection get selection => diagramScene.selection;
  DiagramSearch get search => diagramScene.search;

  static String resolveLabel(DiagramElement el) => switch (el.businessObject) {
    final DmnDecision d => d.name,
    final DmnInputData i => i.name,
    final DmnBusinessKnowledgeModel b => b.name,
    final DmnKnowledgeSource k => k.name,
    final DmnDecisionService s => s.name,
    final DmnTextAnnotation a => a.text,
    _ => '',
  };

  DmnDefinitions importXml(String xml) {
    final defs = const DmnXmlCodec().decode(xml);
    importDefinitions(defs);
    return defs;
  }

  DmnDefinitions importBytes(Uint8List bytes) {
    final text = utf8.decode(bytes);
    return text.trimLeft().startsWith('{') ? importJson(text) : importXml(text);
  }

  DmnDefinitions importJson(String json) {
    final defs = const DmnJsonCodec().decode(json);
    importDefinitions(defs);
    return defs;
  }

  void importDefinitions(DmnDefinitions definitions) {
    _definitions = definitions;
    const DmnSceneBuilder().build(definitions, diagramScene);
    eventBus.fire('import.done', {'definitions': definitions});
  }

  List<DmnValidationIssue> validate() => _definitions == null
      ? const <DmnValidationIssue>[]
      : const DmnValidator().validate(_definitions!);

  String exportXml({bool pretty = true}) => _definitions == null
      ? ''
      : const DmnXmlCodec().encode(_definitions!, pretty: pretty);

  String exportJson({bool pretty = true}) => _definitions == null
      ? ''
      : const DmnJsonCodec().encode(_definitions!, pretty: pretty);

  String exportSvg({bool dark = false}) => _definitions == null
      ? ''
      : const DmnSvgExporter().export(_definitions!, dark: dark);

  void dispose() => diagramScene.dispose();
}
