enum WorkflowPortDirection { input, output }

enum WorkflowFieldKind { string, number, boolean, select, expression, json }

enum WorkflowExecutionStatus { idle, queued, running, succeeded, failed, skipped }

/// Developer-facing execution state fed from any external backend.
final class WorkflowExecutionState {
  const WorkflowExecutionState({
    required this.status,
    this.badge,
    this.durationMs,
    this.outputPreview,
  });

  final WorkflowExecutionStatus status;
  final String? badge;
  final int? durationMs;
  final String? outputPreview;
}

final class WorkflowPortDefinition {
  const WorkflowPortDefinition({
    required this.id,
    required this.name,
    required this.direction,
    this.dataType = 'any',
    this.required = false,
    this.multiple = true,
  });

  final String id;
  final String name;
  final WorkflowPortDirection direction;
  final String dataType;
  final bool required;
  final bool multiple;
}

final class WorkflowPropertyField {
  const WorkflowPropertyField({
    required this.key,
    required this.label,
    required this.kind,
    this.required = false,
    this.defaultValue,
    this.options = const <String>[],
  });

  final String key;
  final String label;
  final WorkflowFieldKind kind;
  final bool required;
  final Object? defaultValue;
  final List<String> options;
}

final class WorkflowNodeDefinition {
  const WorkflowNodeDefinition({
    required this.id,
    required this.displayName,
    required this.category,
    this.ports = const <WorkflowPortDefinition>[],
    this.properties = const <WorkflowPropertyField>[],
    this.allowLoopBack = false,
    this.colorHex = '#2563EB',
  });

  final String id;
  final String displayName;
  final String category;
  final List<WorkflowPortDefinition> ports;
  final List<WorkflowPropertyField> properties;
  final bool allowLoopBack;
  final String colorHex;

  List<WorkflowPortDefinition> get inputPorts =>
      ports.where((p) => p.direction == WorkflowPortDirection.input).toList(growable: false);
  List<WorkflowPortDefinition> get outputPorts =>
      ports.where((p) => p.direction == WorkflowPortDirection.output).toList(growable: false);

  WorkflowPortDefinition? portById(String portId) =>
      ports.where((p) => p.id == portId).firstOrNull;
}

/// Extensible catalog of node definitions (ships with a starter catalog).
final class WorkflowNodeCatalog {
  WorkflowNodeCatalog({bool includeBuiltIns = true, Iterable<WorkflowNodeDefinition>? custom}) {
    if (includeBuiltIns) {
      for (final d in builtInDefinitions) {
        register(d);
      }
    }
    if (custom != null) {
      for (final d in custom) {
        register(d);
      }
    }
  }

  static const List<WorkflowNodeDefinition> builtInDefinitions = <WorkflowNodeDefinition>[
    WorkflowNodeDefinition(
      id: 'trigger.webhook',
      displayName: 'Webhook Trigger',
      category: 'Trigger',
      colorHex: '#059669',
      ports: [WorkflowPortDefinition(id: 'out', name: 'event', direction: WorkflowPortDirection.output, dataType: 'json')],
      properties: [WorkflowPropertyField(key: 'path', label: 'Path', kind: WorkflowFieldKind.string, required: true, defaultValue: '/hooks/start')],
    ),
    WorkflowNodeDefinition(
      id: 'action.http',
      displayName: 'HTTP Request',
      category: 'Action',
      colorHex: '#2563EB',
      ports: [
        WorkflowPortDefinition(id: 'in', name: 'input', direction: WorkflowPortDirection.input, dataType: 'any', required: true),
        WorkflowPortDefinition(id: 'out', name: 'response', direction: WorkflowPortDirection.output, dataType: 'json'),
      ],
      properties: [
        WorkflowPropertyField(key: 'method', label: 'Method', kind: WorkflowFieldKind.select, options: ['GET', 'POST', 'PUT', 'DELETE'], defaultValue: 'POST'),
        WorkflowPropertyField(key: 'url', label: 'URL', kind: WorkflowFieldKind.string, required: true, defaultValue: 'https://api.example.com'),
      ],
    ),
    WorkflowNodeDefinition(
      id: 'flow.condition',
      displayName: 'Condition',
      category: 'Logic',
      colorHex: '#D97706',
      ports: [
        WorkflowPortDefinition(id: 'in', name: 'input', direction: WorkflowPortDirection.input, dataType: 'any', required: true),
        WorkflowPortDefinition(id: 'true', name: 'true', direction: WorkflowPortDirection.output, dataType: 'any'),
        WorkflowPortDefinition(id: 'false', name: 'false', direction: WorkflowPortDirection.output, dataType: 'any'),
      ],
      properties: [WorkflowPropertyField(key: 'expression', label: 'Expression', kind: WorkflowFieldKind.expression, required: true)],
    ),
    WorkflowNodeDefinition(
      id: 'flow.parallel',
      displayName: 'Parallel Split',
      category: 'Logic',
      colorHex: '#7C3AED',
      ports: [
        WorkflowPortDefinition(id: 'in', name: 'in', direction: WorkflowPortDirection.input, dataType: 'any'),
        WorkflowPortDefinition(id: 'a', name: 'branch A', direction: WorkflowPortDirection.output, dataType: 'any'),
        WorkflowPortDefinition(id: 'b', name: 'branch B', direction: WorkflowPortDirection.output, dataType: 'any'),
      ],
    ),
    WorkflowNodeDefinition(
      id: 'flow.loop',
      displayName: 'For-Each Loop',
      category: 'Logic',
      colorHex: '#0891B2',
      allowLoopBack: true,
      ports: [
        WorkflowPortDefinition(id: 'in', name: 'items', direction: WorkflowPortDirection.input, dataType: 'json'),
        WorkflowPortDefinition(id: 'body', name: 'item', direction: WorkflowPortDirection.output, dataType: 'any'),
        WorkflowPortDefinition(id: 'done', name: 'done', direction: WorkflowPortDirection.output, dataType: 'json'),
      ],
    ),
    WorkflowNodeDefinition(
      id: 'flow.subflow',
      displayName: 'Subflow',
      category: 'Flow',
      colorHex: '#4F46E5',
      ports: [
        WorkflowPortDefinition(id: 'in', name: 'in', direction: WorkflowPortDirection.input, dataType: 'any'),
        WorkflowPortDefinition(id: 'out', name: 'out', direction: WorkflowPortDirection.output, dataType: 'any'),
      ],
      properties: [WorkflowPropertyField(key: 'subflowId', label: 'Subflow ID', kind: WorkflowFieldKind.string)],
    ),
    WorkflowNodeDefinition(
      id: 'end.complete',
      displayName: 'Complete',
      category: 'End',
      colorHex: '#475569',
      ports: [WorkflowPortDefinition(id: 'in', name: 'result', direction: WorkflowPortDirection.input, dataType: 'any')],
    ),
  ];

  final Map<String, WorkflowNodeDefinition> _defs = <String, WorkflowNodeDefinition>{};

  void register(WorkflowNodeDefinition def) => _defs[def.id] = def;
  WorkflowNodeDefinition? get(String id) => _defs[id];
  List<WorkflowNodeDefinition> get all => _defs.values.toList(growable: false);
}

final class PortCompatibilityPolicy {
  const PortCompatibilityPolicy();
  bool isCompatible(String sourceType, String targetType) {
    final s = sourceType.trim().toLowerCase();
    final t = targetType.trim().toLowerCase();
    return s == t || s == 'any' || t == 'any';
  }
}

final class WorkflowVariable {
  WorkflowVariable({required this.name, this.type = 'string', this.defaultValue});
  String name;
  String type;
  Object? defaultValue;

  WorkflowVariable copy() => WorkflowVariable(name: name, type: type, defaultValue: defaultValue);
  Map<String, Object?> toJson() => {'name': name, 'type': type, if (defaultValue != null) 'defaultValue': defaultValue};
  factory WorkflowVariable.fromJson(Map<String, Object?> j) => WorkflowVariable(
    name: (j['name'] as String?) ?? '',
    type: (j['type'] as String?) ?? 'string',
    defaultValue: j['defaultValue'],
  );
}

final class WorkflowGroup {
  WorkflowGroup({required this.id, required this.name, this.x = 40, this.y = 40, this.width = 420, this.height = 240});
  String id;
  String name;
  double x;
  double y;
  double width;
  double height;

  WorkflowGroup copy() => WorkflowGroup(id: id, name: name, x: x, y: y, width: width, height: height);
  Map<String, Object?> toJson() => {'id': id, 'name': name, 'x': x, 'y': y, 'width': width, 'height': height};
  factory WorkflowGroup.fromJson(Map<String, Object?> j) => WorkflowGroup(
    id: (j['id'] as String?) ?? '',
    name: (j['name'] as String?) ?? 'Group',
    x: (j['x'] as num?)?.toDouble() ?? 40,
    y: (j['y'] as num?)?.toDouble() ?? 40,
    width: (j['width'] as num?)?.toDouble() ?? 420,
    height: (j['height'] as num?)?.toDouble() ?? 240,
  );
}

final class WorkflowNode {
  WorkflowNode({
    required this.id,
    required this.definitionId,
    required this.title,
    this.groupId,
    this.x = 80,
    this.y = 100,
    this.width = 196,
    this.height = 96,
    Map<String, Object?>? properties,
  }) : properties = properties ?? <String, Object?>{};

  String id;
  String definitionId;
  String title;
  String? groupId;
  double x;
  double y;
  double width;
  double height;
  final Map<String, Object?> properties;

  WorkflowNode copy() => WorkflowNode(
    id: id,
    definitionId: definitionId,
    title: title,
    groupId: groupId,
    x: x,
    y: y,
    width: width,
    height: height,
    properties: Map<String, Object?>.of(properties),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'definitionId': definitionId,
    'title': title,
    if (groupId != null) 'groupId': groupId,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'properties': properties,
  };

  factory WorkflowNode.fromJson(Map<String, Object?> j) => WorkflowNode(
    id: (j['id'] as String?) ?? '',
    definitionId: (j['definitionId'] as String?) ?? 'action.http',
    title: (j['title'] as String?) ?? 'Node',
    groupId: j['groupId'] as String?,
    x: (j['x'] as num?)?.toDouble() ?? 80,
    y: (j['y'] as num?)?.toDouble() ?? 100,
    width: (j['width'] as num?)?.toDouble() ?? 196,
    height: (j['height'] as num?)?.toDouble() ?? 96,
    properties: j['properties'] is Map
        ? Map<String, Object?>.from(j['properties']! as Map)
        : null,
  );
}

final class WorkflowEdge {
  WorkflowEdge({
    required this.id,
    required this.sourceNodeId,
    required this.sourcePortId,
    required this.targetNodeId,
    required this.targetPortId,
    this.label = '',
    this.condition,
  });

  String id;
  String sourceNodeId;
  String sourcePortId;
  String targetNodeId;
  String targetPortId;
  String label;
  String? condition;

  WorkflowEdge copy() => WorkflowEdge(
    id: id,
    sourceNodeId: sourceNodeId,
    sourcePortId: sourcePortId,
    targetNodeId: targetNodeId,
    targetPortId: targetPortId,
    label: label,
    condition: condition,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceNodeId': sourceNodeId,
    'sourcePortId': sourcePortId,
    'targetNodeId': targetNodeId,
    'targetPortId': targetPortId,
    if (label.isNotEmpty) 'label': label,
    if (condition != null) 'condition': condition,
  };

  factory WorkflowEdge.fromJson(Map<String, Object?> j) => WorkflowEdge(
    id: (j['id'] as String?) ?? '',
    sourceNodeId: (j['sourceNodeId'] as String?) ?? '',
    sourcePortId: (j['sourcePortId'] as String?) ?? 'out',
    targetNodeId: (j['targetNodeId'] as String?) ?? '',
    targetPortId: (j['targetPortId'] as String?) ?? 'in',
    label: (j['label'] as String?) ?? '',
    condition: j['condition'] as String?,
  );
}

final class WorkflowDocument {
  WorkflowDocument({
    required this.id,
    this.name = 'Workflow',
    this.allowLoops = false,
    List<WorkflowVariable>? variables,
    List<WorkflowGroup>? groups,
    List<WorkflowNode>? nodes,
    List<WorkflowEdge>? edges,
  }) : variables = variables ?? <WorkflowVariable>[],
       groups = groups ?? <WorkflowGroup>[],
       nodes = nodes ?? <WorkflowNode>[],
       edges = edges ?? <WorkflowEdge>[];

  String id;
  String name;
  bool allowLoops;
  final List<WorkflowVariable> variables;
  final List<WorkflowGroup> groups;
  final List<WorkflowNode> nodes;
  final List<WorkflowEdge> edges;

  WorkflowNode? nodeById(String id) => nodes.where((n) => n.id == id).firstOrNull;
  WorkflowEdge? edgeById(String id) => edges.where((e) => e.id == id).firstOrNull;
  WorkflowGroup? groupById(String id) => groups.where((g) => g.id == id).firstOrNull;
  Set<String> get allIds => <String>{
    for (final g in groups) g.id,
    for (final n in nodes) n.id,
    for (final e in edges) e.id,
  };

  WorkflowDocument copy() => WorkflowDocument(
    id: id,
    name: name,
    allowLoops: allowLoops,
    variables: variables.map((v) => v.copy()).toList(),
    groups: groups.map((g) => g.copy()).toList(),
    nodes: nodes.map((n) => n.copy()).toList(),
    edges: edges.map((e) => e.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (allowLoops) 'allowLoops': allowLoops,
    'variables': variables.map((v) => v.toJson()).toList(),
    'groups': groups.map((g) => g.toJson()).toList(),
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
  };

  factory WorkflowDocument.fromJson(Map<String, Object?> j) => WorkflowDocument(
    id: (j['id'] as String?) ?? 'wf_1',
    name: (j['name'] as String?) ?? 'Workflow',
    allowLoops: (j['allowLoops'] as bool?) ?? false,
    variables: (j['variables'] as List<Object?>? ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map((m) => WorkflowVariable.fromJson(Map<String, Object?>.from(m)))
        .toList(),
    groups: (j['groups'] as List<Object?>? ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map((m) => WorkflowGroup.fromJson(Map<String, Object?>.from(m)))
        .toList(),
    nodes: (j['nodes'] as List<Object?>? ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map((m) => WorkflowNode.fromJson(Map<String, Object?>.from(m)))
        .toList(),
    edges: (j['edges'] as List<Object?>? ?? const [])
        .whereType<Map<Object?, Object?>>()
        .map((m) => WorkflowEdge.fromJson(Map<String, Object?>.from(m)))
        .toList(),
  );
}
