import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_mindmap_core/coim_mindmap_core.dart';

import 'mindmap_modeling.dart';
import 'mindmap_rules.dart';

class HeadlessMindMapModeler {
  HeadlessMindMapModeler({int maxHistoryLength = 500})
    : diagram = Diagram(maxHistoryLength: maxHistoryLength) {
    mindMapRules = MindMapRules(() => _doc);
    mindMapModeling = MindMapModeling(
      commandStack: diagram.commandStack,
      diagram: diagram,
      rules: mindMapRules,
      getDoc: () => _doc,
      setDoc: (next) => _doc = next,
    );
  }

  final Diagram diagram;
  late final MindMapRules mindMapRules;
  late final MindMapModeling mindMapModeling;
  MindMapDocument? _doc;

  MindMapDocument? get document => _doc;
  EventBus get eventBus => diagram.eventBus;
  CommandStack get commandStack => diagram.commandStack;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  DiagramCanvas get canvas => diagram.canvas;
  Selection get selection => diagram.selection;
  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;

  void createBlankMindMap({String rootTitle = 'Central Topic', MindMapLayoutMode mode = MindMapLayoutMode.balancedTree}) {
    _doc = MindMapDocument(id: 'mm_1', root: MindMapTopic(id: 'root', title: rootTitle), layoutMode: mode);
    commandStack.clear();
    mindMapModeling.rebuildScene();
    eventBus.fire('import.done', {'document': _doc});
  }

  void importDocument(MindMapDocument doc) {
    _doc = doc;
    commandStack.clear();
    mindMapModeling.rebuildScene();
    eventBus.fire('import.done', {'document': doc});
  }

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

  void undo() => commandStack.undo();
  void redo() => commandStack.redo();
  List<MindMapValidationIssue> validate() => _doc == null ? const [] : const MindMapValidator().validate(_doc!);
  String exportJson({bool pretty = true}) => _doc == null ? '' : const MindMapJsonCodec().encode(_doc!, pretty: pretty);
  String exportOpml() => _doc == null ? '' : const MindMapOpmlCodec().encode(_doc!);
  String exportMarkdown() => _doc == null ? '' : const MindMapMarkdownCodec().encode(_doc!);
  String exportFreeMind() => _doc == null ? '' : const MindMapFreeMindCodec().encode(_doc!);
  String exportSvg({bool dark = false}) => _doc == null ? '' : const MindMapSvgExporter().export(_doc!, dark: dark);
  void dispose() => diagram.dispose();
}
