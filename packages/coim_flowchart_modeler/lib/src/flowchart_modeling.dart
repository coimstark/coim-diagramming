import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';

import 'flowchart_auto_layout.dart';
import 'flowchart_rules.dart';

final class FlowchartModeling {
  FlowchartModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required this.getDoc,
    required this.setDoc,
  }) {
    commandStack.register(
      'flowchart.model.mutate',
      _FcMutateHandler(setDoc: setDoc, rebuild: rebuildScene),
    );
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final FlowchartRules rules;
  final FlowchartDocument? Function() getDoc;
  final void Function(FlowchartDocument) setDoc;
  int _seq = 0;

  String _nextId(String prefix) {
    final existing = getDoc()?.allIds ?? const <String>{};
    while (true) {
      final c = '${prefix}_${++_seq}';
      if (!existing.contains(c)) return c;
    }
  }

  void rebuildScene() {
    final d = getDoc();
    if (d != null) const FlowchartSceneBuilder().build(d, diagram);
  }

  void mutate(String action, void Function(FlowchartDocument draft) apply, {String? elementId}) {
    final before = getDoc();
    if (before == null) throw StateError('No flowchart loaded.');
    final after = before.copy();
    apply(after);
    commandStack.execute('flowchart.model.mutate', <String, Object?>{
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
        ..y = el.y
        ..width = el.width
        ..height = el.height;
    }
  }

  FlowchartNode createNode({
    String? id,
    required String label,
    required FlowchartNodeKind kind,
    String? customTypeKey,
    double? x,
    double? y,
  }) {
    final def = customTypeKey == null ? null : rules.catalog.get(customTypeKey);
    final idx = getDoc()?.nodes.length ?? 0;
    final node = FlowchartNode(
      id: id ?? _nextId('node'),
      label: label,
      kind: kind,
      customTypeKey: customTypeKey,
      x: x ?? (80 + (idx % 3) * 200),
      y: y ?? (80 + (idx ~/ 3) * 116),
      width: def?.defaultWidth ?? (kind == FlowchartNodeKind.decision ? 136 : 148),
      height: def?.defaultHeight ?? (kind == FlowchartNodeKind.decision ? 88 : 64),
    );
    mutate('createNode', (d) => d.nodes.add(node.copy()), elementId: node.id);
    return node;
  }

  FlowchartSwimlane createSwimlane({String? id, required String name}) {
    final idx = getDoc()?.swimlanes.length ?? 0;
    final lane = FlowchartSwimlane(id: id ?? _nextId('lane'), name: name, x: 40, y: 40 + idx * 190);
    mutate('createSwimlane', (d) => d.swimlanes.add(lane.copy()), elementId: lane.id);
    return lane;
  }

  FlowchartEdge? connect(
    String sourceId,
    String targetId, {
    String? id,
    String label = '',
    FlowchartRoutingStyle routing = FlowchartRoutingStyle.orthogonal,
  }) {
    if (!rules.canConnect(sourceId, targetId)) return null;
    final edge = FlowchartEdge(
      id: id ?? _nextId('edge'),
      sourceId: sourceId,
      targetId: targetId,
      label: label,
      routing: routing,
    );
    mutate('connect', (d) => d.edges.add(edge.copy()), elementId: edge.id);
    return edge;
  }

  void setDirection(FlowchartDirection dir) {
    mutate('setDirection', (d) {
      d.direction = dir;
      const FlowchartAutoLayout().layout(d);
    });
  }

  void deleteElement(String id) {
    mutate('deleteElement', (d) {
      d.nodes.removeWhere((n) => n.id == id);
      d.swimlanes.removeWhere((s) => s.id == id);
      d.groups.removeWhere((g) => g.id == id);
      d.edges.removeWhere((e) => e.id == id || e.sourceId == id || e.targetId == id);
    }, elementId: id);
  }

  void runAutoLayout() => mutate('autoLayout', (d) => const FlowchartAutoLayout().layout(d));
}

final class _FcMutateHandler implements CommandHandler {
  _FcMutateHandler({required this.setDoc, required this.rebuild});
  final void Function(FlowchartDocument) setDoc;
  final void Function() rebuild;

  @override
  void preExecute(CommandContext context) {}

  @override
  List<DiagramElement> execute(CommandContext context) {
    setDoc(context['__after']! as FlowchartDocument);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  void postExecute(CommandContext context) {}

  @override
  List<DiagramElement> revert(CommandContext context) {
    setDoc(context['__before']! as FlowchartDocument);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  bool? canExecute(CommandContext context) => true;
}
