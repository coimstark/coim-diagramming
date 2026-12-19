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
    if (d != null) {
      const FlowchartSceneBuilder().build(d, diagram, catalog: rules.catalog);
    }
  }

  void mutate(
    String action,
    void Function(FlowchartDocument draft) apply, {
    String? elementId,
  }) {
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

  /// Synchronizes moved/resized bounds of nodes, swimlanes, and groups back
  /// from the scene into the semantic model.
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
      return;
    }
    final lane = d.swimlaneById(el.id);
    if (lane != null) {
      lane
        ..x = el.x
        ..y = el.y
        ..width = el.width
        ..height = el.height;
      return;
    }
    final group = d.groupById(el.id);
    if (group != null) {
      group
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
    String? swimlaneId,
    String? groupId,
    String? fillHex,
    String? strokeHex,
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
      laneId: swimlaneId,
      groupId: groupId,
      fillHex: fillHex,
      strokeHex: strokeHex,
      x: x ?? (80 + (idx % 3) * 200),
      y: y ?? (80 + (idx ~/ 3) * 116),
      width: def?.defaultWidth ?? (kind == FlowchartNodeKind.decision ? 136 : 148),
      height: def?.defaultHeight ?? (kind == FlowchartNodeKind.decision ? 88 : 64),
    );
    mutate('createNode', (d) => d.nodes.add(node.copy()), elementId: node.id);
    return node;
  }

  void updateNode(
    String id, {
    String? label,
    FlowchartNodeKind? kind,
    String? fillHex,
    String? strokeHex,
    String? swimlaneId,
    String? groupId,
    bool clearFillHex = false,
    bool clearStrokeHex = false,
    bool clearSwimlaneId = false,
    bool clearGroupId = false,
  }) {
    mutate('updateNode', (d) {
      final n = d.nodeById(id);
      if (n == null) return;
      if (label != null) n.label = label;
      if (kind != null) n.kind = kind;
      if (clearFillHex) {
        n.fillHex = null;
      } else if (fillHex != null) {
        n.fillHex = fillHex.trim().isEmpty ? null : fillHex.trim();
      }
      if (clearStrokeHex) {
        n.strokeHex = null;
      } else if (strokeHex != null) {
        n.strokeHex = strokeHex.trim().isEmpty ? null : strokeHex.trim();
      }
      if (clearSwimlaneId) {
        n.laneId = null;
      } else if (swimlaneId != null) {
        n.laneId = swimlaneId.trim().isEmpty ? null : swimlaneId.trim();
      }
      if (clearGroupId) {
        n.groupId = null;
      } else if (groupId != null) {
        n.groupId = groupId.trim().isEmpty ? null : groupId.trim();
      }
    }, elementId: id);
  }

  FlowchartSwimlane createSwimlane({
    String? id,
    required String name,
    double? x,
    double? y,
    double width = 760,
    double height = 180,
  }) {
    final idx = getDoc()?.swimlanes.length ?? 0;
    final lane = FlowchartSwimlane(
      id: id ?? _nextId('lane'),
      name: name,
      x: x ?? 40,
      y: y ?? (40 + idx * 190),
      width: width,
      height: height,
    );
    mutate(
      'createSwimlane',
      (d) => d.swimlanes.add(lane.copy()),
      elementId: lane.id,
    );
    return lane;
  }

  void updateSwimlane(
    String id, {
    String? name,
    double? x,
    double? y,
    double? width,
    double? height,
  }) {
    mutate('updateSwimlane', (d) {
      final lane = d.swimlaneById(id);
      if (lane == null) return;
      if (name != null) lane.name = name;
      if (x != null) lane.x = x;
      if (y != null) lane.y = y;
      if (width != null && width > 0) lane.width = width;
      if (height != null && height > 0) lane.height = height;
    }, elementId: id);
  }

  FlowchartGroup createGroup({
    String? id,
    required String name,
    double? x,
    double? y,
    double width = 280,
    double height = 200,
  }) {
    final idx = getDoc()?.groups.length ?? 0;
    final group = FlowchartGroup(
      id: id ?? _nextId('group'),
      name: name,
      x: x ?? (60 + (idx % 3) * 40),
      y: y ?? (60 + idx * 40),
      width: width,
      height: height,
    );
    mutate(
      'createGroup',
      (d) => d.groups.add(group.copy()),
      elementId: group.id,
    );
    return group;
  }

  void updateGroup(
    String id, {
    String? name,
    double? x,
    double? y,
    double? width,
    double? height,
  }) {
    mutate('updateGroup', (d) {
      final group = d.groupById(id);
      if (group == null) return;
      if (name != null) group.name = name;
      if (x != null) group.x = x;
      if (y != null) group.y = y;
      if (width != null && width > 0) group.width = width;
      if (height != null && height > 0) group.height = height;
    }, elementId: id);
  }

  FlowchartEdge? connect(
    String sourceId,
    String targetId, {
    String? id,
    String label = '',
    FlowchartRoutingStyle? routing,
    FlowchartEdgeStyle lineStyle = FlowchartEdgeStyle.solid,
  }) {
    if (!rules.canConnect(sourceId, targetId)) return null;
    final effectiveRouting =
        routing ?? getDoc()?.defaultRouting ?? FlowchartRoutingStyle.orthogonal;
    final edge = FlowchartEdge(
      id: id ?? _nextId('edge'),
      sourceId: sourceId,
      targetId: targetId,
      label: label,
      routing: effectiveRouting,
      lineStyle: lineStyle,
    );
    mutate('connect', (d) => d.edges.add(edge.copy()), elementId: edge.id);
    return edge;
  }

  void updateEdge(
    String id, {
    String? label,
    FlowchartRoutingStyle? routingStyle,
    FlowchartEdgeStyle? lineStyle,
    String? condition,
  }) {
    mutate('updateEdge', (d) {
      final e = d.edgeById(id);
      if (e == null) return;
      if (label != null) e.label = label;
      if (routingStyle != null) e.routing = routingStyle;
      if (lineStyle != null) e.lineStyle = lineStyle;
      if (condition != null) {
        e.condition = condition.trim().isEmpty ? null : condition.trim();
      }
    }, elementId: id);
  }

  void setDirection(FlowchartDirection dir) {
    mutate('setDirection', (d) {
      d.direction = dir;
      const FlowchartAutoLayout().layout(d);
    });
  }

  void setDefaultRoutingStyle(
    FlowchartRoutingStyle style, {
    bool applyToExistingEdges = false,
  }) {
    mutate('setDefaultRoutingStyle', (d) {
      d.defaultRouting = style;
      if (applyToExistingEdges) {
        for (final e in d.edges) {
          e.routing = style;
        }
      }
    });
  }

  void deleteElement(String id) {
    mutate('deleteElement', (d) {
      d.nodes.removeWhere((n) => n.id == id);
      d.swimlanes.removeWhere((s) => s.id == id);
      d.groups.removeWhere((g) => g.id == id);
      for (final n in d.nodes) {
        if (n.laneId == id) n.laneId = null;
        if (n.groupId == id) n.groupId = null;
      }
      d.edges.removeWhere((e) => e.id == id || e.sourceId == id || e.targetId == id);
    }, elementId: id);
  }

  void runAutoLayout() =>
      mutate('autoLayout', (d) => const FlowchartAutoLayout().layout(d));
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
