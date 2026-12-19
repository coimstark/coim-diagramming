/// Standard flowchart symbols plus extensible `custom` nodes.
enum FlowchartNodeKind {
  terminator,
  process,
  subprocess,
  decision,
  io,
  document,
  multiDocument,
  database,
  manualOperation,
  manualInput,
  delay,
  preparation,
  onPageConnector,
  offPageConnector,
  display,
  custom,
}

/// Connector routing styles.
enum FlowchartRoutingStyle { orthogonal, curved, straight }

/// Connector line styles (matching Mermaid `-->`, `-.->`, `==>`).
enum FlowchartEdgeStyle { solid, dotted, thick }

/// Layout orientation.
enum FlowchartDirection { topDown, leftRight }

/// Extensible developer-registered custom shape definition.
final class FlowchartCustomNodeDefinition {
  const FlowchartCustomNodeDefinition({
    required this.typeKey,
    required this.displayName,
    this.category = 'Custom',
    this.defaultWidth = 148,
    this.defaultHeight = 68,
    this.maxIncoming,
    this.maxOutgoing,
    this.defaultFillHex = '#EEF2FF',
    this.defaultStrokeHex = '#4F46E5',
  });

  final String typeKey;
  final String displayName;
  final String category;
  final double defaultWidth;
  final double defaultHeight;
  final int? maxIncoming;
  final int? maxOutgoing;
  final String defaultFillHex;
  final String defaultStrokeHex;
}

/// Registry for custom flowchart node definitions.
final class FlowchartNodeCatalog {
  FlowchartNodeCatalog([Iterable<FlowchartCustomNodeDefinition>? initial]) {
    if (initial != null) {
      for (final d in initial) {
        register(d);
      }
    }
  }

  final Map<String, FlowchartCustomNodeDefinition> _defs = <String, FlowchartCustomNodeDefinition>{};

  void register(FlowchartCustomNodeDefinition def) => _defs[def.typeKey] = def;
  FlowchartCustomNodeDefinition? get(String typeKey) => _defs[typeKey];
  List<FlowchartCustomNodeDefinition> get all => _defs.values.toList(growable: false);
}

final class FlowchartSwimlane {
  FlowchartSwimlane({
    required this.id,
    required this.name,
    this.x = 40,
    this.y = 40,
    this.width = 760,
    this.height = 180,
  });

  String id;
  String name;
  double x;
  double y;
  double width;
  double height;

  FlowchartSwimlane copy() => FlowchartSwimlane(id: id, name: name, x: x, y: y, width: width, height: height);

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'x': x, 'y': y, 'width': width, 'height': height};

  factory FlowchartSwimlane.fromJson(Map<String, Object?> j) => FlowchartSwimlane(
    id: (j['id'] as String?) ?? '',
    name: (j['name'] as String?) ?? 'Lane',
    x: (j['x'] as num?)?.toDouble() ?? 40,
    y: (j['y'] as num?)?.toDouble() ?? 40,
    width: (j['width'] as num?)?.toDouble() ?? 760,
    height: (j['height'] as num?)?.toDouble() ?? 180,
  );
}

final class FlowchartGroup {
  FlowchartGroup({
    required this.id,
    required this.name,
    this.x = 60,
    this.y = 60,
    this.width = 280,
    this.height = 200,
  });

  String id;
  String name;
  double x;
  double y;
  double width;
  double height;

  FlowchartGroup copy() => FlowchartGroup(id: id, name: name, x: x, y: y, width: width, height: height);

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'x': x, 'y': y, 'width': width, 'height': height};

  factory FlowchartGroup.fromJson(Map<String, Object?> j) => FlowchartGroup(
    id: (j['id'] as String?) ?? '',
    name: (j['name'] as String?) ?? 'Group',
    x: (j['x'] as num?)?.toDouble() ?? 60,
    y: (j['y'] as num?)?.toDouble() ?? 60,
    width: (j['width'] as num?)?.toDouble() ?? 280,
    height: (j['height'] as num?)?.toDouble() ?? 200,
  );
}

final class FlowchartNode {
  FlowchartNode({
    required this.id,
    required this.label,
    required this.kind,
    this.customTypeKey,
    this.laneId,
    this.groupId,
    this.fillHex,
    this.strokeHex,
    this.x = 100,
    this.y = 100,
    this.width = 148,
    this.height = 68,
    Map<String, Object?>? metadata,
  }) : metadata = metadata ?? <String, Object?>{};

  String id;
  String label;
  FlowchartNodeKind kind;
  String? customTypeKey;
  String? laneId;
  String? groupId;
  String? fillHex;
  String? strokeHex;
  double x;
  double y;
  double width;
  double height;
  final Map<String, Object?> metadata;

  FlowchartNode copy() => FlowchartNode(
    id: id,
    label: label,
    kind: kind,
    customTypeKey: customTypeKey,
    laneId: laneId,
    groupId: groupId,
    fillHex: fillHex,
    strokeHex: strokeHex,
    x: x,
    y: y,
    width: width,
    height: height,
    metadata: Map<String, Object?>.of(metadata),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'kind': kind.name,
    if (customTypeKey != null) 'customTypeKey': customTypeKey,
    if (laneId != null) 'laneId': laneId,
    if (groupId != null) 'groupId': groupId,
    if (fillHex != null) 'fillHex': fillHex,
    if (strokeHex != null) 'strokeHex': strokeHex,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    if (metadata.isNotEmpty) 'metadata': metadata,
  };

  factory FlowchartNode.fromJson(Map<String, Object?> j) => FlowchartNode(
    id: (j['id'] as String?) ?? '',
    label: (j['label'] as String?) ?? '',
    kind: FlowchartNodeKind.values.firstWhere(
      (k) => k.name == j['kind'],
      orElse: () => FlowchartNodeKind.process,
    ),
    customTypeKey: j['customTypeKey'] as String?,
    laneId: j['laneId'] as String?,
    groupId: j['groupId'] as String?,
    fillHex: j['fillHex'] as String?,
    strokeHex: j['strokeHex'] as String?,
    x: (j['x'] as num?)?.toDouble() ?? 100,
    y: (j['y'] as num?)?.toDouble() ?? 100,
    width: (j['width'] as num?)?.toDouble() ?? 148,
    height: (j['height'] as num?)?.toDouble() ?? 68,
    metadata: j['metadata'] is Map
        ? (j['metadata']! as Map).map((k, v) => MapEntry(k.toString(), v))
        : null,
  );
}

final class FlowchartEdge {
  FlowchartEdge({
    required this.id,
    required this.sourceId,
    required this.targetId,
    this.label = '',
    this.condition,
    this.routing = FlowchartRoutingStyle.orthogonal,
    this.lineStyle = FlowchartEdgeStyle.solid,
  });

  String id;
  String sourceId;
  String targetId;
  String label;
  String? condition;
  FlowchartRoutingStyle routing;
  FlowchartEdgeStyle lineStyle;

  FlowchartEdge copy() => FlowchartEdge(
    id: id,
    sourceId: sourceId,
    targetId: targetId,
    label: label,
    condition: condition,
    routing: routing,
    lineStyle: lineStyle,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceId': sourceId,
    'targetId': targetId,
    if (label.isNotEmpty) 'label': label,
    if (condition != null) 'condition': condition,
    'routing': routing.name,
    if (lineStyle != FlowchartEdgeStyle.solid) 'lineStyle': lineStyle.name,
  };

  factory FlowchartEdge.fromJson(Map<String, Object?> j) => FlowchartEdge(
    id: (j['id'] as String?) ?? '',
    sourceId: (j['sourceId'] as String?) ?? '',
    targetId: (j['targetId'] as String?) ?? '',
    label: (j['label'] as String?) ?? '',
    condition: j['condition'] as String?,
    routing: FlowchartRoutingStyle.values.firstWhere(
      (r) => r.name == j['routing'],
      orElse: () => FlowchartRoutingStyle.orthogonal,
    ),
    lineStyle: FlowchartEdgeStyle.values.firstWhere(
      (s) => s.name == j['lineStyle'],
      orElse: () => FlowchartEdgeStyle.solid,
    ),
  );
}

final class FlowchartDocument {
  FlowchartDocument({
    required this.id,
    this.name = 'Flowchart',
    this.direction = FlowchartDirection.topDown,
    this.defaultRouting = FlowchartRoutingStyle.orthogonal,
    List<FlowchartSwimlane>? swimlanes,
    List<FlowchartGroup>? groups,
    List<FlowchartNode>? nodes,
    List<FlowchartEdge>? edges,
  }) : swimlanes = swimlanes ?? <FlowchartSwimlane>[],
       groups = groups ?? <FlowchartGroup>[],
       nodes = nodes ?? <FlowchartNode>[],
       edges = edges ?? <FlowchartEdge>[];

  String id;
  String name;
  FlowchartDirection direction;
  FlowchartRoutingStyle defaultRouting;
  final List<FlowchartSwimlane> swimlanes;
  final List<FlowchartGroup> groups;
  final List<FlowchartNode> nodes;
  final List<FlowchartEdge> edges;

  FlowchartSwimlane? swimlaneById(String id) => swimlanes.where((s) => s.id == id).firstOrNull;
  FlowchartGroup? groupById(String id) => groups.where((g) => g.id == id).firstOrNull;
  FlowchartNode? nodeById(String id) => nodes.where((n) => n.id == id).firstOrNull;
  FlowchartEdge? edgeById(String id) => edges.where((e) => e.id == id).firstOrNull;

  Set<String> get allIds => <String>{
    for (final s in swimlanes) s.id,
    for (final g in groups) g.id,
    for (final n in nodes) n.id,
    for (final e in edges) e.id,
  };

  FlowchartDocument copy() => FlowchartDocument(
    id: id,
    name: name,
    direction: direction,
    defaultRouting: defaultRouting,
    swimlanes: swimlanes.map((s) => s.copy()).toList(),
    groups: groups.map((g) => g.copy()).toList(),
    nodes: nodes.map((n) => n.copy()).toList(),
    edges: edges.map((e) => e.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'direction': direction.name,
    if (defaultRouting != FlowchartRoutingStyle.orthogonal)
      'defaultRouting': defaultRouting.name,
    'swimlanes': swimlanes.map((s) => s.toJson()).toList(),
    'groups': groups.map((g) => g.toJson()).toList(),
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
  };

  factory FlowchartDocument.fromJson(Map<String, Object?> j) => FlowchartDocument(
    id: (j['id'] as String?) ?? 'fc_1',
    name: (j['name'] as String?) ?? 'Flowchart',
    direction: j['direction'] == 'leftRight'
        ? FlowchartDirection.leftRight
        : FlowchartDirection.topDown,
    defaultRouting: FlowchartRoutingStyle.values.firstWhere(
      (r) => r.name == j['defaultRouting'],
      orElse: () => FlowchartRoutingStyle.orthogonal,
    ),
    swimlanes: (j['swimlanes'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(FlowchartSwimlane.fromJson)
        .toList(),
    groups: (j['groups'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(FlowchartGroup.fromJson)
        .toList(),
    nodes: (j['nodes'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(FlowchartNode.fromJson)
        .toList(),
    edges: (j['edges'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(FlowchartEdge.fromJson)
        .toList(),
  );
}
