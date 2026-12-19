import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/uml_json_codec.dart';
import '../codec/uml_xmi_codec.dart';
import '../export/uml_svg_exporter.dart';
import '../model/uml_model.dart';
import '../validation/uml_validator.dart';
import 'uml_scene_builder.dart';

/// Lightweight pure-Dart read-only UML 2.5 viewer supporting all 14 diagram types.
class HeadlessUmlViewer {
  HeadlessUmlViewer({DiagramScene? scene}) : diagramScene = scene ?? DiagramScene();

  final DiagramScene diagramScene;
  UmlModel? _model;
  String? _activeDiagramId;

  UmlModel? get model => _model;
  String? get activeDiagramId => _activeDiagramId;
  UmlDiagram? get activeDiagram =>
      _model == null || _activeDiagramId == null ? null : _model!.diagramById(_activeDiagramId!);
  EventBus get eventBus => diagramScene.eventBus;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  DiagramCanvas get canvas => diagramScene.canvas;
  Selection get selection => diagramScene.selection;
  DiagramSearch get search => diagramScene.search;

  static String resolveLabel(DiagramElement el) => switch (el.businessObject) {
    final UmlElement u => u.name,
    final UmlRelationship r => r.displayLabel(),
    _ => '',
  };

  UmlModel importJson(String json) {
    final m = const UmlJsonCodec().decode(json);
    importModel(m);
    return m;
  }

  UmlModel importXmi(String xmi) {
    final m = const UmlXmiCodec().decode(xmi);
    importModel(m);
    return m;
  }

  UmlModel importBytes(Uint8List bytes) {
    final text = utf8.decode(bytes);
    return text.trimLeft().startsWith('<') ? importXmi(text) : importJson(text);
  }

  void importModel(UmlModel model, {String? diagramId}) {
    _model = model;
    _activeDiagramId = diagramId ?? model.diagrams.firstOrNull?.id;
    _rebuild();
    eventBus.fire('import.done', {'model': model, 'diagramId': _activeDiagramId});
  }

  void selectDiagram(String diagramId) {
    if (_model?.diagramById(diagramId) == null) return;
    _activeDiagramId = diagramId;
    _rebuild();
    eventBus.fire('diagram.switched', {'diagramId': diagramId});
  }

  void _rebuild() {
    final m = _model;
    final d = activeDiagram;
    if (m == null || d == null) return;
    const UmlSceneBuilder().build(m, d, diagramScene);
  }

  List<UmlValidationIssue> validate() =>
      _model == null ? const <UmlValidationIssue>[] : const UmlValidator().validate(_model!);

  String exportJson({bool pretty = true}) =>
      _model == null ? '' : const UmlJsonCodec().encode(_model!, pretty: pretty);

  String exportXmi({bool pretty = true}) =>
      _model == null ? '' : const UmlXmiCodec().encode(_model!, pretty: pretty);

  String exportSvg({bool dark = false}) {
    final m = _model;
    final d = activeDiagram;
    return m == null || d == null ? '' : const UmlSvgExporter().export(m, d, dark: dark);
  }

  void dispose() => diagramScene.dispose();
}
