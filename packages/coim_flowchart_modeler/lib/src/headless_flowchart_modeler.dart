import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';

import 'flowchart_modeling.dart';
import 'flowchart_rules.dart';

class HeadlessFlowchartModeler {
  HeadlessFlowchartModeler({int maxHistoryLength = 500, FlowchartNodeCatalog? catalog})
    : diagram = Diagram(maxHistoryLength: maxHistoryLength),
      catalog = catalog ?? FlowchartNodeCatalog() {
    flowchartRules = FlowchartRules(() => _doc, this.catalog);
    flowchartModeling = FlowchartModeling(
      commandStack: diagram.commandStack,
      diagram: diagram,
      rules: flowchartRules,
      getDoc: () => _doc,
      setDoc: (next) => _doc = next,
    );
    _subs.add(
      diagram.eventBus.onMany(
        const <String>[
          'commandStack.shape.move.executed',
          'commandStack.shape.move.reverted',
          'commandStack.shape.resize.executed',
          'commandStack.shape.resize.reverted',
          'commandStack.elements.move.executed',
          'commandStack.elements.move.reverted',
        ],
        (event) {
          final ctx = event['context'] as Map<String, Object?>? ?? const {};
          final el = ctx['shape'];
          if (el is DiagramElement) flowchartModeling.syncBoundsFromScene(el);
          final shapes = ctx['shapes'];
          if (shapes is Iterable) {
            for (final s in shapes.whereType<DiagramElement>()) {
              flowchartModeling.syncBoundsFromScene(s);
            }
          }
          return null;
        },
        priority: 1500,
      ),
    );
  }

  final Diagram diagram;
  final FlowchartNodeCatalog catalog;
  late final FlowchartRules flowchartRules;
  late final FlowchartModeling flowchartModeling;
  FlowchartDocument? _doc;
  final List<void Function()> _subs = <void Function()>[];

  FlowchartDocument? get document => _doc;
  EventBus get eventBus => diagram.eventBus;
  CommandStack get commandStack => diagram.commandStack;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  DiagramCanvas get canvas => diagram.canvas;
  Selection get selection => diagram.selection;
  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;

  void createBlankFlowchart({String name = 'Flowchart', FlowchartDirection direction = FlowchartDirection.topDown}) {
    _doc = FlowchartDocument(id: 'fc_1', name: name, direction: direction);
    commandStack.clear();
    flowchartModeling.rebuildScene();
    eventBus.fire('import.done', {'document': _doc});
  }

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
    _doc = doc;
    commandStack.clear();
    flowchartModeling.rebuildScene();
    eventBus.fire('import.done', {'document': doc});
  }

  void undo() => commandStack.undo();
  void redo() => commandStack.redo();
  List<FlowchartValidationIssue> validate() =>
      _doc == null ? const <FlowchartValidationIssue>[] : const FlowchartValidator().validate(_doc!);
  String exportJson({bool pretty = true}) =>
      _doc == null ? '' : const FlowchartJsonCodec().encode(_doc!, pretty: pretty);
  String exportMermaid() => _doc == null ? '' : const FlowchartMermaidCodec().encode(_doc!);
  String exportDot() => _doc == null ? '' : const FlowchartDotExporter().export(_doc!);
  String exportSvg({bool dark = false}) => _doc == null
      ? ''
      : const FlowchartSvgExporter().export(
          _doc!,
          dark: dark,
          catalog: catalog,
        );

  void dispose() {
    for (final u in _subs) {
      u();
    }
    _subs.clear();
    diagram.dispose();
  }
}
