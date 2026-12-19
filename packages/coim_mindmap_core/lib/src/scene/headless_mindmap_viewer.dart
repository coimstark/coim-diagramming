import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../codec/mindmap_codecs.dart';
import '../export/mindmap_svg_exporter.dart';
import '../model/mindmap_model.dart';
import '../validation/mindmap_validator.dart';
import 'mindmap_scene_builder.dart';

class HeadlessMindMapViewer {
  HeadlessMindMapViewer({DiagramScene? scene}) : diagramScene = scene ?? DiagramScene();
  final DiagramScene diagramScene;
  MindMapDocument? _document;

  MindMapDocument? get document => _document;
  EventBus get eventBus => diagramScene.eventBus;
  ElementRegistry get elementRegistry => diagramScene.elementRegistry;
  DiagramCanvas get canvas => diagramScene.canvas;
  Selection get selection => diagramScene.selection;

  static String resolveLabel(DiagramElement el) => switch (el.businessObject) {
    final MindMapTopic t => t.title,
    final MindMapRelationship r => r.label,
    _ => '',
  };

  MindMapDocument importJson(String json) {
    final d = const MindMapJsonCodec().decode(json);
    importDocument(d);
    return d;
  }
  MindMapDocument importOpml(String opml) {
    final d = const MindMapOpmlCodec().decode(opml);
    importDocument(d);
    return d;
  }
  MindMapDocument importMarkdown(String md) {
    final d = const MindMapMarkdownCodec().decode(md);
    importDocument(d);
    return d;
  }
  MindMapDocument importFreeMind(String xml) {
    final d = const MindMapFreeMindCodec().decode(xml);
    importDocument(d);
    return d;
  }
  MindMapDocument importBytes(Uint8List bytes) {
    final txt = utf8.decode(bytes);
    final trim = txt.trimLeft();
    if (trim.startsWith('{')) return importJson(txt);
    if (trim.startsWith('<')) {
      if (RegExp(r'<opml(\s|>|$)', caseSensitive: false).hasMatch(trim)) {
        return importOpml(txt);
      }
      if (RegExp(r'<map(\s|>|$)', caseSensitive: false).hasMatch(trim)) {
        return importFreeMind(txt);
      }
      return importOpml(txt);
    }
    return importMarkdown(txt);
  }
  void importDocument(MindMapDocument doc) {
    _document = doc;
    const MindMapSceneBuilder().build(doc, diagramScene);
    eventBus.fire('import.done', {'document': doc});
  }
  List<MindMapValidationIssue> validate() =>
      _document == null ? const [] : const MindMapValidator().validate(_document!);
  String exportJson({bool pretty = true}) =>
      _document == null ? '' : const MindMapJsonCodec().encode(_document!, pretty: pretty);
  String exportOpml() => _document == null ? '' : const MindMapOpmlCodec().encode(_document!);
  String exportMarkdown() => _document == null ? '' : const MindMapMarkdownCodec().encode(_document!);
  String exportFreeMind() => _document == null ? '' : const MindMapFreeMindCodec().encode(_document!);
  String exportSvg({bool dark = false}) =>
      _document == null ? '' : const MindMapSvgExporter().export(_document!, dark: dark);
  void dispose() => diagramScene.dispose();
}
