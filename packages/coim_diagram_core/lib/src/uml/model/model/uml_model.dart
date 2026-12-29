/// All 14 OMG UML 2.5 diagram types.
enum UmlDiagramKind {
  // Structural (7)
  classDiagram('Class', true),
  objectDiagram('Object', true),
  packageDiagram('Package', true),
  componentDiagram('Component', true),
  compositeStructureDiagram('Composite Structure', true),
  deploymentDiagram('Deployment', true),
  profileDiagram('Profile', true),

  // Behavioral (7)
  useCaseDiagram('Use Case', false),
  activityDiagram('Activity', false),
  stateMachineDiagram('State Machine', false),
  sequenceDiagram('Sequence', false),
  communicationDiagram('Communication', false),
  interactionOverviewDiagram('Interaction Overview', false),
  timingDiagram('Timing', false);

  const UmlDiagramKind(this.displayName, this.isStructural);
  final String displayName;
  final bool isStructural;
}

/// UML member visibility symbols.
enum UmlVisibility {
  public('+'),
  private('-'),
  protected('#'),
  package('~');

  const UmlVisibility(this.symbol);
  final String symbol;
}

/// Reusable semantic element kinds across all 14 UML diagram types.
enum UmlElementKind {
  umlPackage,
  umlClass,
  abstractClass,
  umlInterface,
  enumeration,
  dataType,
  objectInstance,
  component,
  artifact,
  port,
  part,
  collaboration,
  node,
  device,
  executionEnvironment,
  profile,
  stereotype,
  metaclass,
  actor,
  useCase,
  systemBoundary,
  activityInitial,
  activityFinal,
  flowFinal,
  action,
  decisionNode,
  mergeNode,
  forkNode,
  joinNode,
  objectNode,
  swimlanePartition,
  stateInitial,
  stateFinal,
  state,
  compositeState,
  stateChoice,
  stateJunction,
  lifeline,
  combinedFragment,
  interactionUse,
  timingTimeline,
  note,
}

/// Relationship kinds across all 14 UML diagram types.
enum UmlRelationshipKind {
  association,
  directedAssociation,
  aggregation,
  composition,
  generalization,
  realization,
  dependency,
  include,
  extend,
  packageImport,
  packageMerge,
  connector,
  deployment,
  communicationPath,
  profileExtension,
  controlFlow,
  objectFlow,
  transition,
  syncMessage,
  asyncMessage,
  replyMessage,
  createMessage,
  destroyMessage,
  communicationLink,
  timingMessage,
  link,
  noteLink,
}

/// Attribute / property / slot belonging to a classifier or object instance.
final class UmlAttribute {
  UmlAttribute({
    required this.name,
    this.type = 'String',
    this.visibility = UmlVisibility.private,
    this.multiplicity,
    this.defaultValue,
    this.isStatic = false,
  });

  String name;
  String type;
  UmlVisibility visibility;
  String? multiplicity;
  String? defaultValue;
  bool isStatic;

  String format() {
    final mult = multiplicity != null && multiplicity!.isNotEmpty ? ' [$multiplicity]' : '';
    final def = defaultValue != null && defaultValue!.isNotEmpty ? ' = $defaultValue' : '';
    return '${visibility.symbol} $name: $type$mult$def';
  }

  UmlAttribute copy() => UmlAttribute(
    name: name,
    type: type,
    visibility: visibility,
    multiplicity: multiplicity,
    defaultValue: defaultValue,
    isStatic: isStatic,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'type': type,
    'visibility': visibility.name,
    if (multiplicity != null) 'multiplicity': multiplicity,
    if (defaultValue != null) 'defaultValue': defaultValue,
    if (isStatic) 'isStatic': true,
  };

  factory UmlAttribute.fromJson(Map<String, Object?> json) => UmlAttribute(
    name: (json['name'] as String?) ?? '',
    type: (json['type'] as String?) ?? 'String',
    visibility: UmlVisibility.values.firstWhere(
      (v) => v.name == json['visibility'],
      orElse: () => UmlVisibility.private,
    ),
    multiplicity: json['multiplicity'] as String?,
    defaultValue: json['defaultValue'] as String?,
    isStatic: (json['isStatic'] as bool?) ?? false,
  );
}

/// Operation / method on a classifier.
final class UmlOperation {
  UmlOperation({
    required this.name,
    this.parameters = '',
    this.returnType = 'void',
    this.visibility = UmlVisibility.public,
    this.isAbstract = false,
    this.isStatic = false,
  });

  String name;
  String parameters;
  String returnType;
  UmlVisibility visibility;
  bool isAbstract;
  bool isStatic;

  String format() => '${visibility.symbol} $name($parameters): $returnType';

  UmlOperation copy() => UmlOperation(
    name: name,
    parameters: parameters,
    returnType: returnType,
    visibility: visibility,
    isAbstract: isAbstract,
    isStatic: isStatic,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'parameters': parameters,
    'returnType': returnType,
    'visibility': visibility.name,
    if (isAbstract) 'isAbstract': true,
    if (isStatic) 'isStatic': true,
  };

  factory UmlOperation.fromJson(Map<String, Object?> json) => UmlOperation(
    name: (json['name'] as String?) ?? '',
    parameters: (json['parameters'] as String?) ?? '',
    returnType: (json['returnType'] as String?) ?? 'void',
    visibility: UmlVisibility.values.firstWhere(
      (v) => v.name == json['visibility'],
      orElse: () => UmlVisibility.public,
    ),
    isAbstract: (json['isAbstract'] as bool?) ?? false,
    isStatic: (json['isStatic'] as bool?) ?? false,
  );
}

/// State interval inside a UML timing diagram lifeline.
final class UmlTimingInterval {
  UmlTimingInterval({required this.stateName, required this.startTick, required this.endTick});
  String stateName;
  double startTick;
  double endTick;

  UmlTimingInterval copy() =>
      UmlTimingInterval(stateName: stateName, startTick: startTick, endTick: endTick);

  Map<String, Object?> toJson() => {
    'stateName': stateName,
    'startTick': startTick,
    'endTick': endTick,
  };

  factory UmlTimingInterval.fromJson(Map<String, Object?> json) => UmlTimingInterval(
    stateName: (json['stateName'] as String?) ?? '',
    startTick: (json['startTick'] as num?)?.toDouble() ?? 0,
    endTick: (json['endTick'] as num?)?.toDouble() ?? 1,
  );
}

/// Reusable semantic element stored once inside [UmlModel.elements] and
/// referenced across one or more [UmlDiagram] views.
final class UmlElement {
  UmlElement({
    required this.id,
    required this.name,
    required this.kind,
    this.packageId,
    this.classifierRef,
    this.stereotype,
    this.fragmentOperator,
    this.guardOperand,
    this.entryAction,
    this.doActivity,
    this.exitAction,
    this.documentation = '',
    List<UmlAttribute>? attributes,
    List<UmlOperation>? operations,
    List<String>? literals,
    List<String>? ports,
    List<UmlTimingInterval>? timingIntervals,
    List<String>? timingStates,
    this.durationConstraint,
  }) : attributes = attributes ?? <UmlAttribute>[],
       operations = operations ?? <UmlOperation>[],
       literals = literals ?? <String>[],
       ports = ports ?? <String>[],
       timingIntervals = timingIntervals ?? <UmlTimingInterval>[],
       timingStates = timingStates ?? <String>[];

  String id;
  String name;
  UmlElementKind kind;
  String? packageId;
  String? classifierRef;
  String? stereotype;
  String? fragmentOperator;
  String? guardOperand;
  String? entryAction;
  String? doActivity;
  String? exitAction;
  String documentation;
  final List<UmlAttribute> attributes;
  final List<UmlOperation> operations;
  final List<String> literals;
  final List<String> ports;
  final List<UmlTimingInterval> timingIntervals;
  final List<String> timingStates;
  String? durationConstraint;

  UmlElement copy() => UmlElement(
    id: id,
    name: name,
    kind: kind,
    packageId: packageId,
    classifierRef: classifierRef,
    stereotype: stereotype,
    fragmentOperator: fragmentOperator,
    guardOperand: guardOperand,
    entryAction: entryAction,
    doActivity: doActivity,
    exitAction: exitAction,
    documentation: documentation,
    attributes: attributes.map((a) => a.copy()).toList(),
    operations: operations.map((o) => o.copy()).toList(),
    literals: List<String>.of(literals),
    ports: List<String>.of(ports),
    timingIntervals: timingIntervals.map((t) => t.copy()).toList(),
    timingStates: List<String>.of(timingStates),
    durationConstraint: durationConstraint,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    if (packageId != null) 'packageId': packageId,
    if (classifierRef != null) 'classifierRef': classifierRef,
    if (stereotype != null) 'stereotype': stereotype,
    if (fragmentOperator != null) 'fragmentOperator': fragmentOperator,
    if (guardOperand != null) 'guardOperand': guardOperand,
    if (entryAction != null) 'entryAction': entryAction,
    if (doActivity != null) 'doActivity': doActivity,
    if (exitAction != null) 'exitAction': exitAction,
    if (documentation.isNotEmpty) 'documentation': documentation,
    if (attributes.isNotEmpty) 'attributes': attributes.map((a) => a.toJson()).toList(),
    if (operations.isNotEmpty) 'operations': operations.map((o) => o.toJson()).toList(),
    if (literals.isNotEmpty) 'literals': literals,
    if (ports.isNotEmpty) 'ports': ports,
    if (timingIntervals.isNotEmpty)
      'timingIntervals': timingIntervals.map((t) => t.toJson()).toList(),
    if (timingStates.isNotEmpty) 'timingStates': timingStates,
    if (durationConstraint != null) 'durationConstraint': durationConstraint,
  };

  factory UmlElement.fromJson(Map<String, Object?> json) => UmlElement(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    kind: UmlElementKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => UmlElementKind.umlClass,
    ),
    packageId: json['packageId'] as String?,
    classifierRef: json['classifierRef'] as String?,
    stereotype: json['stereotype'] as String?,
    fragmentOperator: json['fragmentOperator'] as String?,
    guardOperand: json['guardOperand'] as String?,
    entryAction: json['entryAction'] as String?,
    doActivity: json['doActivity'] as String?,
    exitAction: json['exitAction'] as String?,
    documentation: (json['documentation'] as String?) ?? '',
    attributes: (json['attributes'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlAttribute.fromJson)
        .toList(),
    operations: (json['operations'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlOperation.fromJson)
        .toList(),
    literals: (json['literals'] as List<Object?>? ?? const []).whereType<String>().toList(),
    ports: (json['ports'] as List<Object?>? ?? const []).whereType<String>().toList(),
    timingIntervals: (json['timingIntervals'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlTimingInterval.fromJson)
        .toList(),
    timingStates: (json['timingStates'] as List<Object?>? ?? const []).whereType<String>().toList(),
    durationConstraint: json['durationConstraint'] as String?,
  );
}

/// Reusable semantic relationship between two [UmlElement]s.
final class UmlRelationship {
  UmlRelationship({
    required this.id,
    required this.kind,
    required this.sourceId,
    required this.targetId,
    this.label = '',
    this.sourceMultiplicity,
    this.targetMultiplicity,
    this.sourceRole,
    this.targetRole,
    this.guard,
    this.trigger,
    this.effect,
    this.sequenceNumber,
    this.stereotype,
  });

  String id;
  UmlRelationshipKind kind;
  String sourceId;
  String targetId;
  String label;
  String? sourceMultiplicity;
  String? targetMultiplicity;
  String? sourceRole;
  String? targetRole;
  String? guard;
  String? trigger;
  String? effect;
  String? sequenceNumber;
  String? stereotype;

  String displayLabel() {
    if (kind == UmlRelationshipKind.transition) {
      final parts = <String>[
        if (trigger != null && trigger!.isNotEmpty) trigger!,
        if (guard != null && guard!.isNotEmpty) '[$guard]',
        if (effect != null && effect!.isNotEmpty) '/ $effect',
      ];
      return parts.isEmpty ? label : parts.join(' ');
    }
    if (kind == UmlRelationshipKind.communicationLink && sequenceNumber != null) {
      return '$sequenceNumber: $label';
    }
    if (kind == UmlRelationshipKind.include) return '«include»';
    if (kind == UmlRelationshipKind.extend) return '«extend»';
    if (stereotype != null && stereotype!.isNotEmpty && label.isEmpty) {
      return '«$stereotype»';
    }
    if (guard != null && guard!.isNotEmpty && label.isEmpty) return '[$guard]';
    return label;
  }

  UmlRelationship copy() => UmlRelationship(
    id: id,
    kind: kind,
    sourceId: sourceId,
    targetId: targetId,
    label: label,
    sourceMultiplicity: sourceMultiplicity,
    targetMultiplicity: targetMultiplicity,
    sourceRole: sourceRole,
    targetRole: targetRole,
    guard: guard,
    trigger: trigger,
    effect: effect,
    sequenceNumber: sequenceNumber,
    stereotype: stereotype,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'sourceId': sourceId,
    'targetId': targetId,
    if (label.isNotEmpty) 'label': label,
    if (sourceMultiplicity != null) 'sourceMultiplicity': sourceMultiplicity,
    if (targetMultiplicity != null) 'targetMultiplicity': targetMultiplicity,
    if (sourceRole != null) 'sourceRole': sourceRole,
    if (targetRole != null) 'targetRole': targetRole,
    if (guard != null) 'guard': guard,
    if (trigger != null) 'trigger': trigger,
    if (effect != null) 'effect': effect,
    if (sequenceNumber != null) 'sequenceNumber': sequenceNumber,
    if (stereotype != null) 'stereotype': stereotype,
  };

  factory UmlRelationship.fromJson(Map<String, Object?> json) => UmlRelationship(
    id: (json['id'] as String?) ?? '',
    kind: UmlRelationshipKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => UmlRelationshipKind.association,
    ),
    sourceId: (json['sourceId'] as String?) ?? '',
    targetId: (json['targetId'] as String?) ?? '',
    label: (json['label'] as String?) ?? '',
    sourceMultiplicity: json['sourceMultiplicity'] as String?,
    targetMultiplicity: json['targetMultiplicity'] as String?,
    sourceRole: json['sourceRole'] as String?,
    targetRole: json['targetRole'] as String?,
    guard: json['guard'] as String?,
    trigger: json['trigger'] as String?,
    effect: json['effect'] as String?,
    sequenceNumber: json['sequenceNumber'] as String?,
    stereotype: json['stereotype'] as String?,
  );
}

/// Visual placement of a shared [UmlElement] inside one [UmlDiagram].
final class UmlDiagramNode {
  UmlDiagramNode({
    required this.elementId,
    this.x = 80,
    this.y = 80,
    this.width = 180,
    this.height = 110,
    this.parentElementId,
  });

  String elementId;
  double x;
  double y;
  double width;
  double height;
  String? parentElementId;

  UmlDiagramNode copy() => UmlDiagramNode(
    elementId: elementId,
    x: x,
    y: y,
    width: width,
    height: height,
    parentElementId: parentElementId,
  );

  Map<String, Object?> toJson() => {
    'elementId': elementId,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    if (parentElementId != null) 'parentElementId': parentElementId,
  };

  factory UmlDiagramNode.fromJson(Map<String, Object?> json) => UmlDiagramNode(
    elementId: (json['elementId'] as String?) ?? '',
    x: (json['x'] as num?)?.toDouble() ?? 80,
    y: (json['y'] as num?)?.toDouble() ?? 80,
    width: (json['width'] as num?)?.toDouble() ?? 180,
    height: (json['height'] as num?)?.toDouble() ?? 110,
    parentElementId: json['parentElementId'] as String?,
  );
}

/// Visual placement of a [UmlRelationship] inside one [UmlDiagram].
final class UmlDiagramEdge {
  UmlDiagramEdge({
    required this.relationshipId,
    this.messageY,
    List<({double x, double y})>? waypoints,
  }) : waypoints = waypoints ?? <({double x, double y})>[];

  String relationshipId;
  double? messageY;
  final List<({double x, double y})> waypoints;

  UmlDiagramEdge copy() => UmlDiagramEdge(
    relationshipId: relationshipId,
    messageY: messageY,
    waypoints: List<({double x, double y})>.of(waypoints),
  );

  Map<String, Object?> toJson() => {
    'relationshipId': relationshipId,
    if (messageY != null) 'messageY': messageY,
    if (waypoints.isNotEmpty)
      'waypoints': waypoints.map((p) => {'x': p.x, 'y': p.y}).toList(),
  };

  factory UmlDiagramEdge.fromJson(Map<String, Object?> json) => UmlDiagramEdge(
    relationshipId: (json['relationshipId'] as String?) ?? '',
    messageY: (json['messageY'] as num?)?.toDouble(),
    waypoints: (json['waypoints'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map((m) => (x: (m['x'] as num?)?.toDouble() ?? 0, y: (m['y'] as num?)?.toDouble() ?? 0))
        .toList(),
  );
}

/// Typed diagram view referencing elements from the shared [UmlModel].
final class UmlDiagram {
  UmlDiagram({
    required this.id,
    required this.name,
    required this.kind,
    List<UmlDiagramNode>? nodes,
    List<UmlDiagramEdge>? edges,
  }) : nodes = nodes ?? <UmlDiagramNode>[],
       edges = edges ?? <UmlDiagramEdge>[];

  String id;
  String name;
  UmlDiagramKind kind;
  final List<UmlDiagramNode> nodes;
  final List<UmlDiagramEdge> edges;

  UmlDiagramNode? nodeFor(String elementId) {
    for (final n in nodes) {
      if (n.elementId == elementId) return n;
    }
    return null;
  }

  UmlDiagram copy() => UmlDiagram(
    id: id,
    name: name,
    kind: kind,
    nodes: nodes.map((n) => n.copy()).toList(),
    edges: edges.map((e) => e.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    'nodes': nodes.map((n) => n.toJson()).toList(),
    'edges': edges.map((e) => e.toJson()).toList(),
  };

  factory UmlDiagram.fromJson(Map<String, Object?> json) => UmlDiagram(
    id: (json['id'] as String?) ?? 'diag_1',
    name: (json['name'] as String?) ?? 'Diagram',
    kind: UmlDiagramKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => UmlDiagramKind.classDiagram,
    ),
    nodes: (json['nodes'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlDiagramNode.fromJson)
        .toList(),
    edges: (json['edges'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlDiagramEdge.fromJson)
        .toList(),
  );
}

/// Shared UML 2.5 semantic model repository owning reusable elements,
/// relationships, and multiple typed [UmlDiagram] views.
final class UmlModel {
  UmlModel({
    required this.id,
    this.name = 'UML Model',
    List<UmlElement>? elements,
    List<UmlRelationship>? relationships,
    List<UmlDiagram>? diagrams,
  }) : elements = elements ?? <UmlElement>[],
       relationships = relationships ?? <UmlRelationship>[],
       diagrams = diagrams ?? <UmlDiagram>[];

  String id;
  String name;
  final List<UmlElement> elements;
  final List<UmlRelationship> relationships;
  final List<UmlDiagram> diagrams;

  UmlElement? elementById(String id) {
    for (final e in elements) {
      if (e.id == id) return e;
    }
    return null;
  }

  UmlRelationship? relationshipById(String id) {
    for (final r in relationships) {
      if (r.id == id) return r;
    }
    return null;
  }

  UmlDiagram? diagramById(String id) {
    for (final d in diagrams) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Returns every diagram referencing [elementId].
  List<UmlDiagram> diagramsUsing(String elementId) =>
      diagrams.where((d) => d.nodeFor(elementId) != null).toList();

  Set<String> get allIds => <String>{
    for (final e in elements) e.id,
    for (final r in relationships) r.id,
    for (final d in diagrams) d.id,
  };

  UmlModel copy() => UmlModel(
    id: id,
    name: name,
    elements: elements.map((e) => e.copy()).toList(),
    relationships: relationships.map((r) => r.copy()).toList(),
    diagrams: diagrams.map((d) => d.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'elements': elements.map((e) => e.toJson()).toList(),
    'relationships': relationships.map((r) => r.toJson()).toList(),
    'diagrams': diagrams.map((d) => d.toJson()).toList(),
  };

  factory UmlModel.fromJson(Map<String, Object?> json) => UmlModel(
    id: (json['id'] as String?) ?? 'Model_1',
    name: (json['name'] as String?) ?? 'UML Model',
    elements: (json['elements'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlElement.fromJson)
        .toList(),
    relationships: (json['relationships'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlRelationship.fromJson)
        .toList(),
    diagrams: (json['diagrams'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(UmlDiagram.fromJson)
        .toList(),
  );
}
