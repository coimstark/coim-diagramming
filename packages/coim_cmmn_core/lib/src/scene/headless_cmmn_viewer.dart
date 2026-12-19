import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/cmmn_json_codec.dart';
import '../export/cmmn_svg_exporter.dart';
import '../model/cmmn_model.dart';
import '../validation/cmmn_validator.dart';
import '../xml/cmmn_xml_codec.dart';
import 'cmmn_scene_builder.dart';

/// Lightweight pure-Dart read-only CMMN 1.1 viewer.
class HeadlessCmmnViewer {
  HeadlessCmmnViewer({DiagramScene? scene}) : diagramScene = scene ?? DiagramScene();

  final DiagramScene diagramScene;
  CmmnDefinitions? _definitions;

  CmmnDefinitions? get definitions => _definitions;
  EventBus get eventBus => diagramScene.eventBus;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  DiagramCanvas get canvas => diagramScene.canvas;
  Selection get selection => diagramScene.selection;
  DiagramSearch get search => diagramScene.search;

  static String resolveLabel(DiagramElement el) => switch (el.businessObject) {
    final CmmnCasePlanModel cp => cp.name,
    final CmmnPlanItem p => p.name,
    final CmmnCaseFileItem f => f.name,
    final CmmnTextAnnotation a => a.text,
    final CmmnCriterion cr =>
      (el.metadata['name'] as String?)?.isNotEmpty == true
          ? el.metadata['name']! as String
          : cr.kind.name,
    _ => '',
  };

  CmmnDefinitions importXml(String xml) {
    final defs = const CmmnXmlCodec().decode(xml);
    importDefinitions(defs);
    return defs;
  }

  CmmnDefinitions importJson(String json) {
    final defs = const CmmnJsonCodec().decode(json);
    importDefinitions(defs);
    return defs;
  }

  CmmnDefinitions importBytes(Uint8List bytes) {
    final text = utf8.decode(bytes);
    return text.trimLeft().startsWith('{') ? importJson(text) : importXml(text);
  }

  void importDefinitions(CmmnDefinitions definitions) {
    _definitions = definitions;
    const CmmnSceneBuilder().build(definitions, diagramScene);
    eventBus.fire('import.done', {'definitions': definitions});
  }

  List<CmmnValidationIssue> validate() => _definitions == null
      ? const <CmmnValidationIssue>[]
      : const CmmnValidator().validate(_definitions!);

  String exportXml({bool pretty = true}) => _definitions == null
      ? ''
      : const CmmnXmlCodec().encode(_definitions!, pretty: pretty);

  String exportJson({bool pretty = true}) => _definitions == null
      ? ''
      : const CmmnJsonCodec().encode(_definitions!, pretty: pretty);

  String exportSvg({bool dark = false}) => _definitions == null
      ? ''
      : const CmmnSvgExporter().export(_definitions!, dark: dark);

  void dispose() => diagramScene.dispose();
}
