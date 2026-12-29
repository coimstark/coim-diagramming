/// DMN 1.3 decision table hit policies.
enum DmnHitPolicy {
  unique('UNIQUE', 'U'),
  first('FIRST', 'F'),
  priority('PRIORITY', 'P'),
  any('ANY', 'A'),
  collect('COLLECT', 'C'),
  ruleOrder('RULE ORDER', 'R'),
  outputOrder('OUTPUT ORDER', 'O');

  const DmnHitPolicy(this.xmlValue, this.shortCode);
  final String xmlValue;
  final String shortCode;

  static DmnHitPolicy fromXml(String? raw) {
    final norm = (raw ?? 'UNIQUE').trim().toUpperCase();
    for (final p in values) {
      if (p.xmlValue == norm || p.shortCode == norm || p.name.toUpperCase() == norm) {
        return p;
      }
    }
    return DmnHitPolicy.unique;
  }
}

/// DMN built-in aggregator for [DmnHitPolicy.collect].
enum DmnBuiltinAggregator {
  none('', ''),
  sum('SUM', '+'),
  count('COUNT', '#'),
  min('MIN', '<'),
  max('MAX', '>');

  const DmnBuiltinAggregator(this.xmlValue, this.symbol);
  final String xmlValue;
  final String symbol;

  static DmnBuiltinAggregator fromXml(String? raw) {
    final norm = (raw ?? '').trim().toUpperCase();
    for (final a in values) {
      if (a.xmlValue == norm || a.symbol == norm || a.name.toUpperCase() == norm) {
        return a;
      }
    }
    return DmnBuiltinAggregator.none;
  }
}

/// Simple axis-aligned diagram bounds stored in DMNDI.
final class DmnBounds {
  DmnBounds({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  double x;
  double y;
  double width;
  double height;

  DmnBounds copy() => DmnBounds(x: x, y: y, width: width, height: height);

  Map<String, Object?> toJson() => {
    'x': x,
    'y': y,
    'width': width,
    'height': height,
  };

  factory DmnBounds.fromJson(Map<String, Object?> json) => DmnBounds(
    x: (json['x'] as num?)?.toDouble() ?? 0,
    y: (json['y'] as num?)?.toDouble() ?? 0,
    width: (json['width'] as num?)?.toDouble() ?? 180,
    height: (json['height'] as num?)?.toDouble() ?? 80,
  );
}

/// Point in DMNDI edge waypoints.
final class DmnWaypoint {
  const DmnWaypoint(this.x, this.y);
  final double x;
  final double y;

  Map<String, Object?> toJson() => {'x': x, 'y': y};

  factory DmnWaypoint.fromJson(Map<String, Object?> json) => DmnWaypoint(
    (json['x'] as num?)?.toDouble() ?? 0,
    (json['y'] as num?)?.toDouble() ?? 0,
  );
}

/// DMN information item metadata (variable name & typeRef).
final class DmnInformationItem {
  DmnInformationItem({this.id, this.name = '', this.typeRef});

  String? id;
  String name;
  String? typeRef;

  DmnInformationItem copy() =>
      DmnInformationItem(id: id, name: name, typeRef: typeRef);

  Map<String, Object?> toJson() => {
    if (id != null) 'id': id,
    'name': name,
    if (typeRef != null) 'typeRef': typeRef,
  };

  factory DmnInformationItem.fromJson(Map<String, Object?> json) =>
      DmnInformationItem(
        id: json['id'] as String?,
        name: (json['name'] as String?) ?? '',
        typeRef: json['typeRef'] as String?,
      );
}

/// Base class for all DMN decision logic representations.
sealed class DmnDecisionLogic {
  DmnDecisionLogic({required this.id});
  String id;

  DmnDecisionLogic copy();
  Map<String, Object?> toJson();

  static DmnDecisionLogic? fromJson(Map<String, Object?>? json) {
    if (json == null) return null;
    final kind = json['kind'] as String?;
    return switch (kind) {
      'decisionTable' => DmnDecisionTable.fromJson(json),
      'literalExpression' => DmnLiteralExpression.fromJson(json),
      'context' => DmnContext.fromJson(json),
      'invocation' => DmnInvocation.fromJson(json),
      'list' => DmnListExpression.fromJson(json),
      'functionDefinition' => DmnFunctionDefinition.fromJson(json),
      'relation' => DmnRelation.fromJson(json),
      _ => null,
    };
  }
}

/// Input column clause in a [DmnDecisionTable].
final class DmnInputClause {
  DmnInputClause({
    required this.id,
    this.label = '',
    this.expression = '',
    this.typeRef,
    this.inputValues,
    this.expressionLanguage = 'feel',
  });

  String id;
  String label;
  String expression;
  String? typeRef;
  String? inputValues;
  String expressionLanguage;

  DmnInputClause copy() => DmnInputClause(
    id: id,
    label: label,
    expression: expression,
    typeRef: typeRef,
    inputValues: inputValues,
    expressionLanguage: expressionLanguage,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'expression': expression,
    if (typeRef != null) 'typeRef': typeRef,
    if (inputValues != null) 'inputValues': inputValues,
    'expressionLanguage': expressionLanguage,
  };

  factory DmnInputClause.fromJson(Map<String, Object?> json) => DmnInputClause(
    id: json['id']! as String,
    label: (json['label'] as String?) ?? '',
    expression: (json['expression'] as String?) ?? '',
    typeRef: json['typeRef'] as String?,
    inputValues: json['inputValues'] as String?,
    expressionLanguage: (json['expressionLanguage'] as String?) ?? 'feel',
  );
}

/// Output column clause in a [DmnDecisionTable].
final class DmnOutputClause {
  DmnOutputClause({
    required this.id,
    this.label = '',
    this.name = '',
    this.typeRef,
    this.outputValues,
    this.defaultOutputEntry,
  });

  String id;
  String label;
  String name;
  String? typeRef;
  String? outputValues;
  String? defaultOutputEntry;

  DmnOutputClause copy() => DmnOutputClause(
    id: id,
    label: label,
    name: name,
    typeRef: typeRef,
    outputValues: outputValues,
    defaultOutputEntry: defaultOutputEntry,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'label': label,
    'name': name,
    if (typeRef != null) 'typeRef': typeRef,
    if (outputValues != null) 'outputValues': outputValues,
    if (defaultOutputEntry != null) 'defaultOutputEntry': defaultOutputEntry,
  };

  factory DmnOutputClause.fromJson(Map<String, Object?> json) =>
      DmnOutputClause(
        id: json['id']! as String,
        label: (json['label'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        typeRef: json['typeRef'] as String?,
        outputValues: json['outputValues'] as String?,
        defaultOutputEntry: json['defaultOutputEntry'] as String?,
      );
}

/// Single rule row in a [DmnDecisionTable].
final class DmnDecisionRule {
  DmnDecisionRule({
    required this.id,
    this.description,
    List<String>? inputEntries,
    List<String>? outputEntries,
    List<String>? annotationEntries,
  }) : inputEntries = inputEntries ?? <String>[],
       outputEntries = outputEntries ?? <String>[],
       annotationEntries = annotationEntries ?? <String>[];

  String id;
  String? description;
  final List<String> inputEntries;
  final List<String> outputEntries;
  final List<String> annotationEntries;

  DmnDecisionRule copy() => DmnDecisionRule(
    id: id,
    description: description,
    inputEntries: List<String>.of(inputEntries),
    outputEntries: List<String>.of(outputEntries),
    annotationEntries: List<String>.of(annotationEntries),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    if (description != null) 'description': description,
    'inputEntries': inputEntries,
    'outputEntries': outputEntries,
    'annotationEntries': annotationEntries,
  };

  factory DmnDecisionRule.fromJson(Map<String, Object?> json) =>
      DmnDecisionRule(
        id: json['id']! as String,
        description: json['description'] as String?,
        inputEntries: (json['inputEntries'] as List?)?.cast<String>().toList(),
        outputEntries: (json['outputEntries'] as List?)
            ?.cast<String>()
            .toList(),
        annotationEntries: (json['annotationEntries'] as List?)
            ?.cast<String>()
            .toList(),
      );
}

/// Decision table logic (`dmn:decisionTable`).
final class DmnDecisionTable extends DmnDecisionLogic {
  DmnDecisionTable({
    required super.id,
    this.hitPolicy = DmnHitPolicy.unique,
    this.aggregation = DmnBuiltinAggregator.none,
    List<DmnInputClause>? inputs,
    List<DmnOutputClause>? outputs,
    List<DmnDecisionRule>? rules,
    List<String>? annotations,
  }) : inputs = inputs ?? <DmnInputClause>[],
       outputs = outputs ?? <DmnOutputClause>[],
       rules = rules ?? <DmnDecisionRule>[],
       annotations = annotations ?? <String>[];

  DmnHitPolicy hitPolicy;
  DmnBuiltinAggregator aggregation;
  final List<DmnInputClause> inputs;
  final List<DmnOutputClause> outputs;
  final List<DmnDecisionRule> rules;
  final List<String> annotations;

  @override
  DmnDecisionTable copy() => DmnDecisionTable(
    id: id,
    hitPolicy: hitPolicy,
    aggregation: aggregation,
    inputs: inputs.map((i) => i.copy()).toList(),
    outputs: outputs.map((o) => o.copy()).toList(),
    rules: rules.map((r) => r.copy()).toList(),
    annotations: List<String>.of(annotations),
  );

  @override
  Map<String, Object?> toJson() => {
    'kind': 'decisionTable',
    'id': id,
    'hitPolicy': hitPolicy.name,
    'aggregation': aggregation.name,
    'inputs': inputs.map((i) => i.toJson()).toList(),
    'outputs': outputs.map((o) => o.toJson()).toList(),
    'rules': rules.map((r) => r.toJson()).toList(),
    'annotations': annotations,
  };

  factory DmnDecisionTable.fromJson(Map<String, Object?> json) =>
      DmnDecisionTable(
        id: json['id']! as String,
        hitPolicy: DmnHitPolicy.fromXml(json['hitPolicy'] as String?),
        aggregation: DmnBuiltinAggregator.fromXml(
          json['aggregation'] as String?,
        ),
        inputs: ((json['inputs'] as List?) ?? const [])
            .map((e) => DmnInputClause.fromJson((e as Map).cast<String, Object?>()))
            .toList(),
        outputs: ((json['outputs'] as List?) ?? const [])
            .map((e) => DmnOutputClause.fromJson((e as Map).cast<String, Object?>()))
            .toList(),
        rules: ((json['rules'] as List?) ?? const [])
            .map((e) => DmnDecisionRule.fromJson((e as Map).cast<String, Object?>()))
            .toList(),
        annotations: (json['annotations'] as List?)?.cast<String>().toList(),
      );
}

/// Literal expression logic (`dmn:literalExpression`).
final class DmnLiteralExpression extends DmnDecisionLogic {
  DmnLiteralExpression({
    required super.id,
    this.text = '',
    this.expressionLanguage = 'feel',
    this.typeRef,
  });

  String text;
  String expressionLanguage;
  String? typeRef;

  @override
  DmnLiteralExpression copy() => DmnLiteralExpression(
    id: id,
    text: text,
    expressionLanguage: expressionLanguage,
    typeRef: typeRef,
  );

  @override
  Map<String, Object?> toJson() => {
    'kind': 'literalExpression',
    'id': id,
    'text': text,
    'expressionLanguage': expressionLanguage,
    if (typeRef != null) 'typeRef': typeRef,
  };

  factory DmnLiteralExpression.fromJson(Map<String, Object?> json) =>
      DmnLiteralExpression(
        id: json['id']! as String,
        text: (json['text'] as String?) ?? '',
        expressionLanguage: (json['expressionLanguage'] as String?) ?? 'feel',
        typeRef: json['typeRef'] as String?,
      );
}

/// Entry inside a boxed [DmnContext].
final class DmnContextEntry {
  DmnContextEntry({this.variable, this.value});

  DmnInformationItem? variable;
  DmnDecisionLogic? value;

  DmnContextEntry copy() =>
      DmnContextEntry(variable: variable?.copy(), value: value?.copy());

  Map<String, Object?> toJson() => {
    if (variable != null) 'variable': variable!.toJson(),
    if (value != null) 'value': value!.toJson(),
  };

  factory DmnContextEntry.fromJson(Map<String, Object?> json) =>
      DmnContextEntry(
        variable: json['variable'] is Map
            ? DmnInformationItem.fromJson(
                (json['variable']! as Map).cast<String, Object?>(),
              )
            : null,
        value: json['value'] is Map
            ? DmnDecisionLogic.fromJson(
                (json['value']! as Map).cast<String, Object?>(),
              )
            : null,
      );
}

/// Boxed context expression (`dmn:context`).
final class DmnContext extends DmnDecisionLogic {
  DmnContext({required super.id, List<DmnContextEntry>? entries})
    : entries = entries ?? <DmnContextEntry>[];

  final List<DmnContextEntry> entries;

  @override
  DmnContext copy() =>
      DmnContext(id: id, entries: entries.map((e) => e.copy()).toList());

  @override
  Map<String, Object?> toJson() => {
    'kind': 'context',
    'id': id,
    'entries': entries.map((e) => e.toJson()).toList(),
  };

  factory DmnContext.fromJson(Map<String, Object?> json) => DmnContext(
    id: json['id']! as String,
    entries: ((json['entries'] as List?) ?? const [])
        .map((e) => DmnContextEntry.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
  );
}

/// Binding inside a boxed [DmnInvocation].
final class DmnBinding {
  DmnBinding({required this.parameterName, this.expression});

  String parameterName;
  DmnDecisionLogic? expression;

  DmnBinding copy() =>
      DmnBinding(parameterName: parameterName, expression: expression?.copy());

  Map<String, Object?> toJson() => {
    'parameterName': parameterName,
    if (expression != null) 'expression': expression!.toJson(),
  };

  factory DmnBinding.fromJson(Map<String, Object?> json) => DmnBinding(
    parameterName: (json['parameterName'] as String?) ?? '',
    expression: json['expression'] is Map
        ? DmnDecisionLogic.fromJson(
            (json['expression']! as Map).cast<String, Object?>(),
          )
        : null,
  );
}

/// Boxed invocation calling a BKM or function (`dmn:invocation`).
final class DmnInvocation extends DmnDecisionLogic {
  DmnInvocation({
    required super.id,
    this.calledFunction = '',
    List<DmnBinding>? bindings,
  }) : bindings = bindings ?? <DmnBinding>[];

  String calledFunction;
  final List<DmnBinding> bindings;

  @override
  DmnInvocation copy() => DmnInvocation(
    id: id,
    calledFunction: calledFunction,
    bindings: bindings.map((b) => b.copy()).toList(),
  );

  @override
  Map<String, Object?> toJson() => {
    'kind': 'invocation',
    'id': id,
    'calledFunction': calledFunction,
    'bindings': bindings.map((b) => b.toJson()).toList(),
  };

  factory DmnInvocation.fromJson(Map<String, Object?> json) => DmnInvocation(
    id: json['id']! as String,
    calledFunction: (json['calledFunction'] as String?) ?? '',
    bindings: ((json['bindings'] as List?) ?? const [])
        .map((e) => DmnBinding.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
  );
}

/// Boxed list expression (`dmn:list`).
final class DmnListExpression extends DmnDecisionLogic {
  DmnListExpression({required super.id, List<DmnDecisionLogic>? elements})
    : elements = elements ?? <DmnDecisionLogic>[];

  final List<DmnDecisionLogic> elements;

  @override
  DmnListExpression copy() => DmnListExpression(
    id: id,
    elements: elements.map((e) => e.copy()).toList(),
  );

  @override
  Map<String, Object?> toJson() => {
    'kind': 'list',
    'id': id,
    'elements': elements.map((e) => e.toJson()).toList(),
  };

  factory DmnListExpression.fromJson(Map<String, Object?> json) =>
      DmnListExpression(
        id: json['id']! as String,
        elements: ((json['elements'] as List?) ?? const [])
            .map((e) => DmnDecisionLogic.fromJson((e as Map).cast<String, Object?>()))
            .whereType<DmnDecisionLogic>()
            .toList(),
      );
}

/// Boxed function definition (`dmn:functionDefinition`).
final class DmnFunctionDefinition extends DmnDecisionLogic {
  DmnFunctionDefinition({
    required super.id,
    List<DmnInformationItem>? formalParameters,
    this.body,
    this.kind = 'FEEL',
  }) : formalParameters = formalParameters ?? <DmnInformationItem>[];

  final List<DmnInformationItem> formalParameters;
  DmnDecisionLogic? body;
  String kind;

  @override
  DmnFunctionDefinition copy() => DmnFunctionDefinition(
    id: id,
    formalParameters: formalParameters.map((p) => p.copy()).toList(),
    body: body?.copy(),
    kind: kind,
  );

  @override
  Map<String, Object?> toJson() => {
    'kind': 'functionDefinition',
    'id': id,
    'functionKind': kind,
    'formalParameters': formalParameters.map((p) => p.toJson()).toList(),
    if (body != null) 'body': body!.toJson(),
  };

  factory DmnFunctionDefinition.fromJson(Map<String, Object?> json) =>
      DmnFunctionDefinition(
        id: json['id']! as String,
        kind: (json['functionKind'] as String?) ?? 'FEEL',
        formalParameters: ((json['formalParameters'] as List?) ?? const [])
            .map((e) => DmnInformationItem.fromJson((e as Map).cast<String, Object?>()))
            .toList(),
        body: json['body'] is Map
            ? DmnDecisionLogic.fromJson(
                (json['body']! as Map).cast<String, Object?>(),
              )
            : null,
      );
}

/// Boxed relation table (`dmn:relation`).
final class DmnRelation extends DmnDecisionLogic {
  DmnRelation({
    required super.id,
    List<DmnInformationItem>? columns,
    List<List<String>>? rows,
  }) : columns = columns ?? <DmnInformationItem>[],
       rows = rows ?? <List<String>>[];

  final List<DmnInformationItem> columns;
  final List<List<String>> rows;

  @override
  DmnRelation copy() => DmnRelation(
    id: id,
    columns: columns.map((c) => c.copy()).toList(),
    rows: rows.map((r) => List<String>.of(r)).toList(),
  );

  @override
  Map<String, Object?> toJson() => {
    'kind': 'relation',
    'id': id,
    'columns': columns.map((c) => c.toJson()).toList(),
    'rows': rows,
  };

  factory DmnRelation.fromJson(Map<String, Object?> json) => DmnRelation(
    id: json['id']! as String,
    columns: ((json['columns'] as List?) ?? const [])
        .map((e) => DmnInformationItem.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    rows: ((json['rows'] as List?) ?? const [])
        .map((r) => (r as List).cast<String>().toList())
        .toList(),
  );
}

/// DRD requirement edge kind.
enum DmnRequirementKind { information, knowledge, authority, association }

/// Directed DRD requirement edge (`informationRequirement`,
/// `knowledgeRequirement`, or `authorityRequirement`).
final class DmnRequirement {
  DmnRequirement({
    required this.id,
    required this.kind,
    required this.sourceId,
    required this.targetId,
    List<DmnWaypoint>? waypoints,
  }) : waypoints = waypoints ?? <DmnWaypoint>[];

  String id;
  DmnRequirementKind kind;
  String sourceId;
  String targetId;
  final List<DmnWaypoint> waypoints;

  DmnRequirement copy() => DmnRequirement(
    id: id,
    kind: kind,
    sourceId: sourceId,
    targetId: targetId,
    waypoints: List<DmnWaypoint>.of(waypoints),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'sourceId': sourceId,
    'targetId': targetId,
    'waypoints': waypoints.map((w) => w.toJson()).toList(),
  };

  factory DmnRequirement.fromJson(Map<String, Object?> json) => DmnRequirement(
    id: json['id']! as String,
    kind: DmnRequirementKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => DmnRequirementKind.information,
    ),
    sourceId: json['sourceId']! as String,
    targetId: json['targetId']! as String,
    waypoints: ((json['waypoints'] as List?) ?? const [])
        .map((w) => DmnWaypoint.fromJson((w as Map).cast<String, Object?>()))
        .toList(),
  );
}

/// DMN Decision node (`dmn:decision`).
final class DmnDecision {
  DmnDecision({
    required this.id,
    this.name = '',
    this.description,
    this.question,
    this.allowedAnswers,
    DmnInformationItem? variable,
    this.decisionLogic,
    this.bounds,
  }) : variable = variable ?? DmnInformationItem(name: name);

  String id;
  String name;
  String? description;
  String? question;
  String? allowedAnswers;
  DmnInformationItem variable;
  DmnDecisionLogic? decisionLogic;
  DmnBounds? bounds;

  String get variableName =>
      variable.name.trim().isNotEmpty ? variable.name.trim() : name;

  DmnDecision copy() => DmnDecision(
    id: id,
    name: name,
    description: description,
    question: question,
    allowedAnswers: allowedAnswers,
    variable: variable.copy(),
    decisionLogic: decisionLogic?.copy(),
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    if (question != null) 'question': question,
    if (allowedAnswers != null) 'allowedAnswers': allowedAnswers,
    'variable': variable.toJson(),
    if (decisionLogic != null) 'decisionLogic': decisionLogic!.toJson(),
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory DmnDecision.fromJson(Map<String, Object?> json) => DmnDecision(
    id: json['id']! as String,
    name: (json['name'] as String?) ?? '',
    description: json['description'] as String?,
    question: json['question'] as String?,
    allowedAnswers: json['allowedAnswers'] as String?,
    variable: json['variable'] is Map
        ? DmnInformationItem.fromJson(
            (json['variable']! as Map).cast<String, Object?>(),
          )
        : null,
    decisionLogic: json['decisionLogic'] is Map
        ? DmnDecisionLogic.fromJson(
            (json['decisionLogic']! as Map).cast<String, Object?>(),
          )
        : null,
    bounds: json['bounds'] is Map
        ? DmnBounds.fromJson((json['bounds']! as Map).cast<String, Object?>())
        : null,
  );
}

/// DMN Input Data node (`dmn:inputData`).
final class DmnInputData {
  DmnInputData({
    required this.id,
    this.name = '',
    this.description,
    DmnInformationItem? variable,
    this.bounds,
  }) : variable = variable ?? DmnInformationItem(name: name);

  String id;
  String name;
  String? description;
  DmnInformationItem variable;
  DmnBounds? bounds;

  String get variableName =>
      variable.name.trim().isNotEmpty ? variable.name.trim() : name;

  DmnInputData copy() => DmnInputData(
    id: id,
    name: name,
    description: description,
    variable: variable.copy(),
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    'variable': variable.toJson(),
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory DmnInputData.fromJson(Map<String, Object?> json) => DmnInputData(
    id: json['id']! as String,
    name: (json['name'] as String?) ?? '',
    description: json['description'] as String?,
    variable: json['variable'] is Map
        ? DmnInformationItem.fromJson(
            (json['variable']! as Map).cast<String, Object?>(),
          )
        : null,
    bounds: json['bounds'] is Map
        ? DmnBounds.fromJson((json['bounds']! as Map).cast<String, Object?>())
        : null,
  );
}

/// DMN Business Knowledge Model (`dmn:businessKnowledgeModel`).
final class DmnBusinessKnowledgeModel {
  DmnBusinessKnowledgeModel({
    required this.id,
    this.name = '',
    this.description,
    DmnInformationItem? variable,
    this.encapsulatedLogic,
    this.bounds,
  }) : variable = variable ?? DmnInformationItem(name: name);

  String id;
  String name;
  String? description;
  DmnInformationItem variable;
  DmnFunctionDefinition? encapsulatedLogic;
  DmnBounds? bounds;

  String get variableName =>
      variable.name.trim().isNotEmpty ? variable.name.trim() : name;

  DmnBusinessKnowledgeModel copy() => DmnBusinessKnowledgeModel(
    id: id,
    name: name,
    description: description,
    variable: variable.copy(),
    encapsulatedLogic: encapsulatedLogic?.copy(),
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    'variable': variable.toJson(),
    if (encapsulatedLogic != null)
      'encapsulatedLogic': encapsulatedLogic!.toJson(),
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory DmnBusinessKnowledgeModel.fromJson(Map<String, Object?> json) =>
      DmnBusinessKnowledgeModel(
        id: json['id']! as String,
        name: (json['name'] as String?) ?? '',
        description: json['description'] as String?,
        variable: json['variable'] is Map
            ? DmnInformationItem.fromJson(
                (json['variable']! as Map).cast<String, Object?>(),
              )
            : null,
        encapsulatedLogic: json['encapsulatedLogic'] is Map
            ? DmnFunctionDefinition.fromJson(
                (json['encapsulatedLogic']! as Map).cast<String, Object?>(),
              )
            : null,
        bounds: json['bounds'] is Map
            ? DmnBounds.fromJson(
                (json['bounds']! as Map).cast<String, Object?>(),
              )
            : null,
      );
}

/// DMN Knowledge Source node (`dmn:knowledgeSource`).
final class DmnKnowledgeSource {
  DmnKnowledgeSource({
    required this.id,
    this.name = '',
    this.description,
    this.type,
    this.locationUri,
    this.bounds,
  });

  String id;
  String name;
  String? description;
  String? type;
  String? locationUri;
  DmnBounds? bounds;

  DmnKnowledgeSource copy() => DmnKnowledgeSource(
    id: id,
    name: name,
    description: description,
    type: type,
    locationUri: locationUri,
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    if (type != null) 'type': type,
    if (locationUri != null) 'locationUri': locationUri,
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory DmnKnowledgeSource.fromJson(Map<String, Object?> json) =>
      DmnKnowledgeSource(
        id: json['id']! as String,
        name: (json['name'] as String?) ?? '',
        description: json['description'] as String?,
        type: json['type'] as String?,
        locationUri: json['locationUri'] as String?,
        bounds: json['bounds'] is Map
            ? DmnBounds.fromJson(
                (json['bounds']! as Map).cast<String, Object?>(),
              )
            : null,
      );
}

/// DMN Decision Service container (`dmn:decisionService`).
final class DmnDecisionService {
  DmnDecisionService({
    required this.id,
    this.name = '',
    this.description,
    List<String>? outputDecisionIds,
    List<String>? encapsulatedDecisionIds,
    List<String>? inputDecisionIds,
    List<String>? inputDataIds,
    this.dividerY,
    this.bounds,
  }) : outputDecisionIds = outputDecisionIds ?? <String>[],
       encapsulatedDecisionIds = encapsulatedDecisionIds ?? <String>[],
       inputDecisionIds = inputDecisionIds ?? <String>[],
       inputDataIds = inputDataIds ?? <String>[];

  String id;
  String name;
  String? description;
  final List<String> outputDecisionIds;
  final List<String> encapsulatedDecisionIds;
  final List<String> inputDecisionIds;
  final List<String> inputDataIds;
  double? dividerY;
  DmnBounds? bounds;

  DmnDecisionService copy() => DmnDecisionService(
    id: id,
    name: name,
    description: description,
    outputDecisionIds: List<String>.of(outputDecisionIds),
    encapsulatedDecisionIds: List<String>.of(encapsulatedDecisionIds),
    inputDecisionIds: List<String>.of(inputDecisionIds),
    inputDataIds: List<String>.of(inputDataIds),
    dividerY: dividerY,
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    'outputDecisionIds': outputDecisionIds,
    'encapsulatedDecisionIds': encapsulatedDecisionIds,
    'inputDecisionIds': inputDecisionIds,
    'inputDataIds': inputDataIds,
    if (dividerY != null) 'dividerY': dividerY,
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory DmnDecisionService.fromJson(Map<String, Object?> json) =>
      DmnDecisionService(
        id: json['id']! as String,
        name: (json['name'] as String?) ?? '',
        description: json['description'] as String?,
        outputDecisionIds: (json['outputDecisionIds'] as List?)
            ?.cast<String>()
            .toList(),
        encapsulatedDecisionIds: (json['encapsulatedDecisionIds'] as List?)
            ?.cast<String>()
            .toList(),
        inputDecisionIds: (json['inputDecisionIds'] as List?)
            ?.cast<String>()
            .toList(),
        inputDataIds: (json['inputDataIds'] as List?)?.cast<String>().toList(),
        dividerY: (json['dividerY'] as num?)?.toDouble(),
        bounds: json['bounds'] is Map
            ? DmnBounds.fromJson(
                (json['bounds']! as Map).cast<String, Object?>(),
              )
            : null,
      );
}

/// DMN Text Annotation artifact (`dmn:textAnnotation`).
final class DmnTextAnnotation {
  DmnTextAnnotation({required this.id, this.text = '', this.bounds});

  String id;
  String text;
  DmnBounds? bounds;

  DmnTextAnnotation copy() =>
      DmnTextAnnotation(id: id, text: text, bounds: bounds?.copy());

  Map<String, Object?> toJson() => {
    'id': id,
    'text': text,
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory DmnTextAnnotation.fromJson(Map<String, Object?> json) =>
      DmnTextAnnotation(
        id: json['id']! as String,
        text: (json['text'] as String?) ?? '',
        bounds: json['bounds'] is Map
            ? DmnBounds.fromJson(
                (json['bounds']! as Map).cast<String, Object?>(),
              )
            : null,
      );
}

/// Root OMG DMN 1.3 Definitions document.
final class DmnDefinitions {
  DmnDefinitions({
    required this.id,
    this.name = 'Definitions',
    this.namespace = 'http://coim.uk/schema/dmn',
    this.diagramId = 'DMNDiagram_1',
    List<DmnDecision>? decisions,
    List<DmnInputData>? inputData,
    List<DmnBusinessKnowledgeModel>? businessKnowledgeModels,
    List<DmnKnowledgeSource>? knowledgeSources,
    List<DmnDecisionService>? decisionServices,
    List<DmnTextAnnotation>? textAnnotations,
    List<DmnRequirement>? requirements,
    Map<String, String>? extensionAttributes,
    List<String>? preservedUnknownXml,
  }) : decisions = decisions ?? <DmnDecision>[],
       inputData = inputData ?? <DmnInputData>[],
       businessKnowledgeModels =
           businessKnowledgeModels ?? <DmnBusinessKnowledgeModel>[],
       knowledgeSources = knowledgeSources ?? <DmnKnowledgeSource>[],
       decisionServices = decisionServices ?? <DmnDecisionService>[],
       textAnnotations = textAnnotations ?? <DmnTextAnnotation>[],
       requirements = requirements ?? <DmnRequirement>[],
       extensionAttributes = extensionAttributes ?? <String, String>{},
       preservedUnknownXml = preservedUnknownXml ?? <String>[];

  String id;
  String name;
  String namespace;
  String diagramId;
  final List<DmnDecision> decisions;
  final List<DmnInputData> inputData;
  final List<DmnBusinessKnowledgeModel> businessKnowledgeModels;
  final List<DmnKnowledgeSource> knowledgeSources;
  final List<DmnDecisionService> decisionServices;
  final List<DmnTextAnnotation> textAnnotations;
  final List<DmnRequirement> requirements;
  final Map<String, String> extensionAttributes;
  final List<String> preservedUnknownXml;

  DmnDecision? decisionById(String id) {
    for (final d in decisions) {
      if (d.id == id) return d;
    }
    return null;
  }

  DmnInputData? inputDataById(String id) {
    for (final i in inputData) {
      if (i.id == id) return i;
    }
    return null;
  }

  DmnBusinessKnowledgeModel? bkmById(String id) {
    for (final b in businessKnowledgeModels) {
      if (b.id == id) return b;
    }
    return null;
  }

  DmnKnowledgeSource? knowledgeSourceById(String id) {
    for (final k in knowledgeSources) {
      if (k.id == id) return k;
    }
    return null;
  }

  DmnDecisionService? decisionServiceById(String id) {
    for (final s in decisionServices) {
      if (s.id == id) return s;
    }
    return null;
  }

  DmnTextAnnotation? annotationById(String id) {
    for (final a in textAnnotations) {
      if (a.id == id) return a;
    }
    return null;
  }

  DmnRequirement? requirementById(String id) {
    for (final r in requirements) {
      if (r.id == id) return r;
    }
    return null;
  }

  Object? elementById(String id) =>
      decisionById(id) ??
      inputDataById(id) ??
      bkmById(id) ??
      knowledgeSourceById(id) ??
      decisionServiceById(id) ??
      annotationById(id) ??
      requirementById(id);

  DmnBounds? boundsOf(String id) => switch (elementById(id)) {
    final DmnDecision d => d.bounds,
    final DmnInputData i => i.bounds,
    final DmnBusinessKnowledgeModel b => b.bounds,
    final DmnKnowledgeSource k => k.bounds,
    final DmnDecisionService s => s.bounds,
    final DmnTextAnnotation a => a.bounds,
    _ => null,
  };

  void setBounds(String id, DmnBounds bounds) {
    switch (elementById(id)) {
      case final DmnDecision d:
        d.bounds = bounds;
      case final DmnInputData i:
        i.bounds = bounds;
      case final DmnBusinessKnowledgeModel b:
        b.bounds = bounds;
      case final DmnKnowledgeSource k:
        k.bounds = bounds;
      case final DmnDecisionService s:
        s.bounds = bounds;
      case final DmnTextAnnotation a:
        a.bounds = bounds;
      default:
        break;
    }
  }

  Set<String> get allIds => <String>{
    for (final d in decisions) d.id,
    for (final i in inputData) i.id,
    for (final b in businessKnowledgeModels) b.id,
    for (final k in knowledgeSources) k.id,
    for (final s in decisionServices) s.id,
    for (final a in textAnnotations) a.id,
    for (final r in requirements) r.id,
  };

  DmnDefinitions copy() => DmnDefinitions(
    id: id,
    name: name,
    namespace: namespace,
    diagramId: diagramId,
    decisions: decisions.map((e) => e.copy()).toList(),
    inputData: inputData.map((e) => e.copy()).toList(),
    businessKnowledgeModels: businessKnowledgeModels
        .map((e) => e.copy())
        .toList(),
    knowledgeSources: knowledgeSources.map((e) => e.copy()).toList(),
    decisionServices: decisionServices.map((e) => e.copy()).toList(),
    textAnnotations: textAnnotations.map((e) => e.copy()).toList(),
    requirements: requirements.map((e) => e.copy()).toList(),
    extensionAttributes: Map<String, String>.of(extensionAttributes),
    preservedUnknownXml: List<String>.of(preservedUnknownXml),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'namespace': namespace,
    'diagramId': diagramId,
    'decisions': decisions.map((e) => e.toJson()).toList(),
    'inputData': inputData.map((e) => e.toJson()).toList(),
    'businessKnowledgeModels': businessKnowledgeModels
        .map((e) => e.toJson())
        .toList(),
    'knowledgeSources': knowledgeSources.map((e) => e.toJson()).toList(),
    'decisionServices': decisionServices.map((e) => e.toJson()).toList(),
    'textAnnotations': textAnnotations.map((e) => e.toJson()).toList(),
    'requirements': requirements.map((e) => e.toJson()).toList(),
    if (extensionAttributes.isNotEmpty)
      'extensionAttributes': extensionAttributes,
    if (preservedUnknownXml.isNotEmpty)
      'preservedUnknownXml': preservedUnknownXml,
  };

  factory DmnDefinitions.fromJson(Map<String, Object?> json) => DmnDefinitions(
    id: (json['id'] as String?) ?? 'Definitions_1',
    name: (json['name'] as String?) ?? 'Definitions',
    namespace: (json['namespace'] as String?) ?? 'http://coim.uk/schema/dmn',
    diagramId: (json['diagramId'] as String?) ?? 'DMNDiagram_1',
    decisions: ((json['decisions'] as List?) ?? const [])
        .map((e) => DmnDecision.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    inputData: ((json['inputData'] as List?) ?? const [])
        .map((e) => DmnInputData.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    businessKnowledgeModels:
        ((json['businessKnowledgeModels'] as List?) ?? const [])
            .map(
              (e) => DmnBusinessKnowledgeModel.fromJson(
                (e as Map).cast<String, Object?>(),
              ),
            )
            .toList(),
    knowledgeSources: ((json['knowledgeSources'] as List?) ?? const [])
        .map(
          (e) =>
              DmnKnowledgeSource.fromJson((e as Map).cast<String, Object?>()),
        )
        .toList(),
    decisionServices: ((json['decisionServices'] as List?) ?? const [])
        .map(
          (e) =>
              DmnDecisionService.fromJson((e as Map).cast<String, Object?>()),
        )
        .toList(),
    textAnnotations: ((json['textAnnotations'] as List?) ?? const [])
        .map(
          (e) => DmnTextAnnotation.fromJson((e as Map).cast<String, Object?>()),
        )
        .toList(),
    requirements: ((json['requirements'] as List?) ?? const [])
        .map((e) => DmnRequirement.fromJson((e as Map).cast<String, Object?>()))
        .toList(),
    extensionAttributes:
        (json['extensionAttributes'] as Map?)?.cast<String, String>() ??
        const <String, String>{},
    preservedUnknownXml:
        (json['preservedUnknownXml'] as List?)?.cast<String>().toList() ??
        const <String>[],
  );
}
