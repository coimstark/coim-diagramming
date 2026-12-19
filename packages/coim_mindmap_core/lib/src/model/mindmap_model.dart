enum MindMapLayoutMode { radial, balancedTree, rightTree, leftTree, orgChart }

final class MindMapTopic {
  MindMapTopic({
    required this.id,
    required this.title,
    this.notes = '',
    this.collapsed = false,
    this.priority,
    this.progress,
    this.colorHex,
    List<String>? icons,
    List<String>? tags,
    Map<String, Object?>? metadata,
    List<MindMapTopic>? children,
  }) : icons = icons ?? <String>[],
       tags = tags ?? <String>[],
       metadata = metadata ?? <String, Object?>{},
       children = children ?? <MindMapTopic>[];

  String id;
  String title;
  String notes;
  bool collapsed;
  int? priority;
  int? progress;
  String? colorHex;
  final List<String> icons;
  final List<String> tags;
  final Map<String, Object?> metadata;
  final List<MindMapTopic> children;

  // Computed layout coordinates (not serialized).
  double layoutX = 0;
  double layoutY = 0;
  double layoutWidth = 156;
  double layoutHeight = 42;
  int branchColorIndex = 0;

  int get descendantCount => children.fold(0, (s, c) => s + 1 + c.descendantCount);

  MindMapTopic? findById(String targetId) {
    if (id == targetId) return this;
    for (final c in children) {
      final hit = c.findById(targetId);
      if (hit != null) return hit;
    }
    return null;
  }

  MindMapTopic? findParentOf(String targetId) {
    for (final c in children) {
      if (c.id == targetId) return this;
      final hit = c.findParentOf(targetId);
      if (hit != null) return hit;
    }
    return null;
  }

  bool isAncestorOf(String targetId) => targetId != id && findById(targetId) != null;

  void collectIds(Set<String> out) {
    out.add(id);
    for (final c in children) {
      c.collectIds(out);
    }
  }

  MindMapTopic copy() => MindMapTopic(
    id: id,
    title: title,
    notes: notes,
    collapsed: collapsed,
    priority: priority,
    progress: progress,
    colorHex: colorHex,
    icons: List<String>.of(icons),
    tags: List<String>.of(tags),
    metadata: Map<String, Object?>.of(metadata),
    children: children.map((c) => c.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    if (notes.isNotEmpty) 'notes': notes,
    if (collapsed) 'collapsed': true,
    if (priority != null) 'priority': priority,
    if (progress != null) 'progress': progress,
    if (colorHex != null) 'colorHex': colorHex,
    if (icons.isNotEmpty) 'icons': icons,
    if (tags.isNotEmpty) 'tags': tags,
    if (metadata.isNotEmpty) 'metadata': metadata,
    if (children.isNotEmpty) 'children': children.map((c) => c.toJson()).toList(),
  };

  factory MindMapTopic.fromJson(Map<String, Object?> j) => MindMapTopic(
    id: (j['id'] as String?) ?? '',
    title: (j['title'] as String?) ?? 'Topic',
    notes: (j['notes'] as String?) ?? '',
    collapsed: (j['collapsed'] as bool?) ?? false,
    priority: j['priority'] as int?,
    progress: j['progress'] as int?,
    colorHex: j['colorHex'] as String?,
    icons: (j['icons'] as List<Object?>? ?? const []).whereType<String>().toList(),
    tags: (j['tags'] as List<Object?>? ?? const []).whereType<String>().toList(),
    metadata: j['metadata'] is Map<String, Object?>
        ? Map<String, Object?>.of(j['metadata']! as Map<String, Object?>)
        : null,
    children: (j['children'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(MindMapTopic.fromJson)
        .toList(),
  );
}

final class MindMapRelationship {
  MindMapRelationship({
    required this.id,
    required this.sourceId,
    required this.targetId,
    this.label = '',
  });
  String id;
  String sourceId;
  String targetId;
  String label;

  MindMapRelationship copy() => MindMapRelationship(id: id, sourceId: sourceId, targetId: targetId, label: label);
  Map<String, Object?> toJson() => {'id': id, 'sourceId': sourceId, 'targetId': targetId, if (label.isNotEmpty) 'label': label};
  factory MindMapRelationship.fromJson(Map<String, Object?> j) => MindMapRelationship(
    id: (j['id'] as String?) ?? '',
    sourceId: (j['sourceId'] as String?) ?? '',
    targetId: (j['targetId'] as String?) ?? '',
    label: (j['label'] as String?) ?? '',
  );
}

final class MindMapDocument {
  MindMapDocument({
    required this.id,
    required this.root,
    this.layoutMode = MindMapLayoutMode.balancedTree,
    List<MindMapRelationship>? relationships,
  }) : relationships = relationships ?? <MindMapRelationship>[];

  String id;
  MindMapTopic root;
  MindMapLayoutMode layoutMode;
  final List<MindMapRelationship> relationships;

  Set<String> get allIds {
    final s = <String>{id};
    root.collectIds(s);
    for (final r in relationships) {
      s.add(r.id);
    }
    return s;
  }

  MindMapDocument copy() => MindMapDocument(
    id: id,
    root: root.copy(),
    layoutMode: layoutMode,
    relationships: relationships.map((r) => r.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'layoutMode': layoutMode.name,
    'root': root.toJson(),
    if (relationships.isNotEmpty) 'relationships': relationships.map((r) => r.toJson()).toList(),
  };

  factory MindMapDocument.fromJson(Map<String, Object?> j) => MindMapDocument(
    id: (j['id'] as String?) ?? 'mm_1',
    layoutMode: MindMapLayoutMode.values.firstWhere(
      (m) => m.name == j['layoutMode'],
      orElse: () => MindMapLayoutMode.balancedTree,
    ),
    root: j['root'] is Map<String, Object?>
        ? MindMapTopic.fromJson(j['root']! as Map<String, Object?>)
        : MindMapTopic(id: 'root', title: 'Central Topic'),
    relationships: (j['relationships'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(MindMapRelationship.fromJson)
        .toList(),
  );
}
