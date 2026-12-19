import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';

import 'workflow_modeling.dart';
import 'workflow_rules.dart';

class HeadlessWorkflowModeler {
  HeadlessWorkflowModeler({int maxHistoryLength = 500, WorkflowNodeCatalog? catalog})
    : diagram = Diagram(maxHistoryLength: maxHistoryLength),
      catalog = catalog ?? WorkflowNodeCatalog() {
    workflowRules = WorkflowRules(() => _doc, this.catalog);
    workflowModeling = WorkflowModeling(
      commandStack: diagram.commandStack,
      diagram: diagram,
      rules: workflowRules,
      getDoc: () => _doc,
      setDoc: (next) => _doc = next,
    );
    _subs.add(
      diagram.eventBus.onMany(
        const [
          'commandStack.shape.move.executed',
          'commandStack.shape.move.reverted',
          'commandStack.elements.move.executed',
          'commandStack.elements.move.reverted',
          'commandStack.shape.resize.executed',
          'commandStack.shape.resize.reverted',
        ],
        (event) {
          final ctx = event['context'] as Map<String, Object?>? ?? const {};
          final el = ctx['shape'];
          if (el is DiagramElement) workflowModeling.syncBoundsFromScene(el);
          final shapes = ctx['shapes'];
          if (shapes is Iterable) {
            for (final s in shapes.whereType<DiagramElement>()) {
              workflowModeling.syncBoundsFromScene(s);
            }
          }
          return null;
        },
        priority: 1500,
      ),
    );
  }

  final Diagram diagram;
  final WorkflowNodeCatalog catalog;
  late final WorkflowRules workflowRules;
  late final WorkflowModeling workflowModeling;
  WorkflowDocument? _doc;
  final List<void Function()> _subs = [];

  WorkflowDocument? get document => _doc;
  EventBus get eventBus => diagram.eventBus;
  CommandStack get commandStack => diagram.commandStack;
  ElementRegistry get elementRegistry => diagram.elementRegistry;
  DiagramCanvas get canvas => diagram.canvas;
  Selection get selection => diagram.selection;
  bool get canUndo => commandStack.canUndo;
  bool get canRedo => commandStack.canRedo;

  void createBlankWorkflow({String name = 'Workflow'}) {
    _doc = WorkflowDocument(id: 'wf_1', name: name);
    commandStack.clear();
    workflowModeling.rebuildScene();
    eventBus.fire('import.done', {'document': _doc});
  }
  void importDocument(WorkflowDocument doc) {
    _doc = doc;
    commandStack.clear();
    workflowModeling.rebuildScene();
    eventBus.fire('import.done', {'document': doc});
  }
  WorkflowDocument importJson(String json) {
    final d = const WorkflowJsonCodec().decode(json);
    importDocument(d);
    return d;
  }
  WorkflowDocument importBytes(Uint8List bytes) => importJson(utf8.decode(bytes));
  void undo() => commandStack.undo();
  void redo() => commandStack.redo();
  List<WorkflowValidationIssue> validate() =>
      _doc == null ? const [] : const WorkflowValidator().validate(_doc!, catalog);
  String exportJson({bool pretty = true}) =>
      _doc == null ? '' : const WorkflowJsonCodec().encode(_doc!, pretty: pretty);
  String exportSvg({bool dark = false}) => _doc == null
      ? ''
      : const WorkflowSvgExporter().export(_doc!, catalog: catalog, dark: dark);
  void dispose() {
    for (final u in _subs) {
      u();
    }
    diagram.dispose();
  }
}
