import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';

import 'workflow_auto_layout.dart';
import 'workflow_rules.dart';

final class WorkflowModeling {
  WorkflowModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required this.getDoc,
    required this.setDoc,
  }) {
    commandStack.register('workflow.model.mutate', _WfMutateHandler(setDoc: setDoc, rebuild: rebuildScene));
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final WorkflowRules rules;
  final WorkflowDocument? Function() getDoc;
  final void Function(WorkflowDocument) setDoc;
  int _seq = 0;

  String _nextId(String p) {
    final used = getDoc()?.allIds ?? const <String>{};
    while (true) {
      final c = '${p}_${++_seq}';
      if (!used.contains(c)) return c;
    }
  }

  void rebuildScene() {
    final d = getDoc();
    if (d != null) const WorkflowSceneBuilder().build(d, rules.catalog, diagram);
  }

  void mutate(String action, void Function(WorkflowDocument draft) apply, {String? elementId}) {
    final before = getDoc();
    if (before == null) throw StateError('No workflow loaded.');
    final after = before.copy();
    apply(after);
    commandStack.execute('workflow.model.mutate', <String, Object?>{
      'action': action,
      'elementId': ?elementId,
      '__before': before,
      '__after': after,
    });
  }

  void syncBoundsFromScene(DiagramElement el) {
    final d = getDoc();
    if (d == null || el is! DiagramShape) return;
    final n = d.nodeById(el.id);
    if (n != null) {
      n
        ..x = el.x
        ..y = el.y;
    }
  }

  WorkflowNode? createNodeFromCatalog(String definitionId, {String? id, String? title, double? x, double? y}) {
    final def = rules.catalog.get(definitionId);
    if (def == null) return null;
    final idx = getDoc()?.nodes.length ?? 0;
    final props = <String, Object?>{
      for (final f in def.properties)
        if (f.defaultValue != null) f.key: f.defaultValue,
    };
    final node = WorkflowNode(
      id: id ?? _nextId('node'),
      definitionId: definitionId,
      title: title ?? def.displayName,
      x: x ?? (60 + idx * 240),
      y: y ?? 120,
      properties: props,
    );
    mutate('createNode', (d) => d.nodes.add(node.copy()), elementId: node.id);
    return node;
  }

  WorkflowEdge? connect(String srcNode, String srcPort, String tgtNode, String tgtPort, {String? id, String label = ''}) {
    if (!rules.canConnect(srcNode, srcPort, tgtNode, tgtPort)) return null;
    final edge = WorkflowEdge(
      id: id ?? _nextId('edge'),
      sourceNodeId: srcNode,
      sourcePortId: srcPort,
      targetNodeId: tgtNode,
      targetPortId: tgtPort,
      label: label,
    );
    mutate('connect', (d) => d.edges.add(edge.copy()), elementId: edge.id);
    return edge;
  }

  void setProperty(String nodeId, String key, Object? value) {
    mutate('setProperty', (d) => d.nodeById(nodeId)?.properties[key] = value, elementId: nodeId);
  }

  void addVariable(WorkflowVariable v) {
    mutate('addVariable', (d) => d.variables.add(v.copy()));
  }

  void deleteElement(String id) {
    mutate('deleteElement', (d) {
      d.nodes.removeWhere((n) => n.id == id);
      d.edges.removeWhere((e) => e.id == id || e.sourceNodeId == id || e.targetNodeId == id);
      d.groups.removeWhere((g) => g.id == id);
    }, elementId: id);
  }

  void runAutoLayout() => mutate('autoLayout', (d) => const WorkflowAutoLayout().layout(d));
}

final class _WfMutateHandler implements CommandHandler {
  _WfMutateHandler({required this.setDoc, required this.rebuild});
  final void Function(WorkflowDocument) setDoc;
  final void Function() rebuild;
  @override
  void preExecute(CommandContext context) {}
  @override
  List<DiagramElement> execute(CommandContext context) {
    setDoc(context['__after']! as WorkflowDocument);
    rebuild();
    return const [];
  }
  @override
  void postExecute(CommandContext context) {}
  @override
  List<DiagramElement> revert(CommandContext context) {
    setDoc(context['__before']! as WorkflowDocument);
    rebuild();
    return const [];
  }
  @override
  bool? canExecute(CommandContext context) => true;
}
