/// Bounding box stored in CMMNDI.
final class CmmnBounds {
  CmmnBounds({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  double x;
  double y;
  double width;
  double height;

  CmmnBounds copy() => CmmnBounds(x: x, y: y, width: width, height: height);

  Map<String, Object?> toJson() => {
    'x': x,
    'y': y,
    'width': width,
    'height': height,
  };

  factory CmmnBounds.fromJson(Map<String, Object?> json) => CmmnBounds(
    x: (json['x'] as num?)?.toDouble() ?? 0,
    y: (json['y'] as num?)?.toDouble() ?? 0,
    width: (json['width'] as num?)?.toDouble() ?? 120,
    height: (json['height'] as num?)?.toDouble() ?? 80,
  );
}

/// Edge waypoint stored in CMMNDI.
final class CmmnWaypoint {
  const CmmnWaypoint(this.x, this.y);
  final double x;
  final double y;

  Map<String, Object?> toJson() => {'x': x, 'y': y};

  factory CmmnWaypoint.fromJson(Map<String, Object?> json) => CmmnWaypoint(
    (json['x'] as num?)?.toDouble() ?? 0,
    (json['y'] as num?)?.toDouble() ?? 0,
  );
}

/// CMMN 1.1 plan item kinds.
enum CmmnPlanItemKind {
  stage,
  task,
  milestone,
  eventListener,
}

/// CMMN 1.1 task specializations.
enum CmmnTaskKind {
  generic('task'),
  human('humanTask'),
  process('processTask'),
  decision('decisionTask'),
  caseTask('caseTask');

  const CmmnTaskKind(this.xmlElement);
  final String xmlElement;

  static CmmnTaskKind fromXml(String localName) {
    for (final k in values) {
      if (k.xmlElement == localName || k.name == localName) return k;
    }
    return CmmnTaskKind.generic;
  }
}

/// CMMN 1.1 event listener specializations.
enum CmmnEventListenerKind {
  generic('eventListener'),
  timer('timerEventListener'),
  user('userEventListener');

  const CmmnEventListenerKind(this.xmlElement);
  final String xmlElement;

  static CmmnEventListenerKind fromXml(String localName) {
    for (final k in values) {
      if (k.xmlElement == localName || k.name == localName) return k;
    }
    return CmmnEventListenerKind.generic;
  }
}

/// Application-driven CMMN 1.1 lifecycle states (no execution server required).
enum CmmnLifecycleState {
  available,
  enabled,
  active,
  suspended,
  completed,
  terminated,
  failed,
}

/// CMMN 1.1 sentry criterion kinds.
enum CmmnCriterionKind { entry, exit }

/// CMMN 1.1 standard lifecycle events referenced by `planItemOnPart`.
enum CmmnStandardEvent {
  complete,
  start,
  create,
  enable,
  disable,
  reenable,
  suspend,
  resume,
  terminate,
  exit,
  fault,
  occur,
  close,
  manualStart,
  parentSuspend,
  parentResume,
  parentTerminate,
}

/// CMMN item control decorators (`!`, `#`, `>`, autoComplete).
final class CmmnItemControl {
  CmmnItemControl({
    this.requiredRule = false,
    this.repetitionRule = false,
    this.manualActivationRule = false,
    this.autoComplete = false,
  });

  bool requiredRule;
  bool repetitionRule;
  bool manualActivationRule;
  bool autoComplete;

  CmmnItemControl copy() => CmmnItemControl(
    requiredRule: requiredRule,
    repetitionRule: repetitionRule,
    manualActivationRule: manualActivationRule,
    autoComplete: autoComplete,
  );

  Map<String, Object?> toJson() => {
    'requiredRule': requiredRule,
    'repetitionRule': repetitionRule,
    'manualActivationRule': manualActivationRule,
    'autoComplete': autoComplete,
  };

  factory CmmnItemControl.fromJson(Map<String, Object?> json) =>
      CmmnItemControl(
        requiredRule: (json['requiredRule'] as bool?) ?? false,
        repetitionRule: (json['repetitionRule'] as bool?) ?? false,
        manualActivationRule: (json['manualActivationRule'] as bool?) ?? false,
        autoComplete: (json['autoComplete'] as bool?) ?? false,
      );
}

/// CMMN 1.1 case role.
final class CmmnRole {
  CmmnRole({required this.id, required this.name});
  String id;
  String name;

  CmmnRole copy() => CmmnRole(id: id, name: name);

  Map<String, Object?> toJson() => {'id': id, 'name': name};

  factory CmmnRole.fromJson(Map<String, Object?> json) => CmmnRole(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
  );
}

/// CMMN 1.1 case file item (document/data artifact in case model).
final class CmmnCaseFileItem {
  CmmnCaseFileItem({
    required this.id,
    this.name = 'Case File Item',
    this.definitionType = 'document',
    this.multiplicity = 'Unspecified',
    this.parentStageId,
    this.bounds,
  });

  String id;
  String name;
  String definitionType;
  String multiplicity;
  String? parentStageId;
  CmmnBounds? bounds;

  CmmnCaseFileItem copy() => CmmnCaseFileItem(
    id: id,
    name: name,
    definitionType: definitionType,
    multiplicity: multiplicity,
    parentStageId: parentStageId,
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'definitionType': definitionType,
    'multiplicity': multiplicity,
    if (parentStageId != null) 'parentStageId': parentStageId,
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory CmmnCaseFileItem.fromJson(Map<String, Object?> json) =>
      CmmnCaseFileItem(
        id: (json['id'] as String?) ?? '',
        name: (json['name'] as String?) ?? '',
        definitionType: (json['definitionType'] as String?) ?? 'document',
        multiplicity: (json['multiplicity'] as String?) ?? 'Unspecified',
        parentStageId: json['parentStageId'] as String?,
        bounds: json['bounds'] is Map<String, Object?>
            ? CmmnBounds.fromJson(json['bounds']! as Map<String, Object?>)
            : null,
      );
}

/// CMMN 1.1 `planItemOnPart` connecting a sentry to a source plan item.
final class CmmnPlanItemOnPart {
  CmmnPlanItemOnPart({
    required this.id,
    required this.sourceRef,
    this.standardEvent = CmmnStandardEvent.complete,
    List<CmmnWaypoint>? waypoints,
  }) : waypoints = waypoints ?? <CmmnWaypoint>[];

  String id;
  String sourceRef;
  CmmnStandardEvent standardEvent;
  final List<CmmnWaypoint> waypoints;

  CmmnPlanItemOnPart copy() => CmmnPlanItemOnPart(
    id: id,
    sourceRef: sourceRef,
    standardEvent: standardEvent,
    waypoints: List<CmmnWaypoint>.of(waypoints),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceRef': sourceRef,
    'standardEvent': standardEvent.name,
    if (waypoints.isNotEmpty)
      'waypoints': waypoints.map((w) => w.toJson()).toList(),
  };

  factory CmmnPlanItemOnPart.fromJson(Map<String, Object?> json) =>
      CmmnPlanItemOnPart(
        id: (json['id'] as String?) ?? '',
        sourceRef: (json['sourceRef'] as String?) ?? '',
        standardEvent: CmmnStandardEvent.values.firstWhere(
          (e) => e.name == json['standardEvent'],
          orElse: () => CmmnStandardEvent.complete,
        ),
        waypoints: (json['waypoints'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnWaypoint.fromJson)
            .toList(),
      );
}

/// CMMN 1.1 sentry containing zero or more `planItemOnPart`s and optional `ifPart`.
final class CmmnSentry {
  CmmnSentry({
    required this.id,
    this.name = '',
    this.ifPart,
    List<CmmnPlanItemOnPart>? onParts,
  }) : onParts = onParts ?? <CmmnPlanItemOnPart>[];

  String id;
  String name;
  String? ifPart;
  final List<CmmnPlanItemOnPart> onParts;

  CmmnSentry copy() => CmmnSentry(
    id: id,
    name: name,
    ifPart: ifPart,
    onParts: onParts.map((o) => o.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    if (name.isNotEmpty) 'name': name,
    if (ifPart != null) 'ifPart': ifPart,
    'onParts': onParts.map((o) => o.toJson()).toList(),
  };

  factory CmmnSentry.fromJson(Map<String, Object?> json) => CmmnSentry(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    ifPart: json['ifPart'] as String?,
    onParts: (json['onParts'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(CmmnPlanItemOnPart.fromJson)
        .toList(),
  );
}

/// Entry or exit criterion attached to a plan item or stage boundary.
final class CmmnCriterion {
  CmmnCriterion({
    required this.id,
    required this.kind,
    required this.planItemId,
    required this.sentryRef,
    this.bounds,
  });

  String id;
  CmmnCriterionKind kind;
  String planItemId;
  String sentryRef;
  CmmnBounds? bounds;

  CmmnCriterion copy() => CmmnCriterion(
    id: id,
    kind: kind,
    planItemId: planItemId,
    sentryRef: sentryRef,
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'planItemId': planItemId,
    'sentryRef': sentryRef,
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory CmmnCriterion.fromJson(Map<String, Object?> json) => CmmnCriterion(
    id: (json['id'] as String?) ?? '',
    kind: json['kind'] == 'exit'
        ? CmmnCriterionKind.exit
        : CmmnCriterionKind.entry,
    planItemId: (json['planItemId'] as String?) ?? '',
    sentryRef: (json['sentryRef'] as String?) ?? '',
    bounds: json['bounds'] is Map<String, Object?>
        ? CmmnBounds.fromJson(json['bounds']! as Map<String, Object?>)
        : null,
  );
}

/// Planning table attached to a human task or stage for discretionary items.
final class CmmnPlanningTable {
  CmmnPlanningTable({
    required this.id,
    this.ownerId,
    this.expanded = true,
    List<String>? authorizedRoleIds,
  }) : authorizedRoleIds = authorizedRoleIds ?? <String>[];

  String id;
  String? ownerId;
  bool expanded;
  final List<String> authorizedRoleIds;

  CmmnPlanningTable copy() => CmmnPlanningTable(
    id: id,
    ownerId: ownerId,
    expanded: expanded,
    authorizedRoleIds: List<String>.of(authorizedRoleIds),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    if (ownerId != null) 'ownerId': ownerId,
    'expanded': expanded,
    'authorizedRoleIds': authorizedRoleIds,
  };

  factory CmmnPlanningTable.fromJson(Map<String, Object?> json) =>
      CmmnPlanningTable(
        id: (json['id'] as String?) ?? '',
        ownerId: json['ownerId'] as String?,
        expanded: (json['expanded'] as bool?) ?? true,
        authorizedRoleIds: (json['authorizedRoleIds'] as List<Object?>? ?? const [])
            .whereType<String>()
            .toList(),
      );
}

/// CMMN 1.1 plan item (stage, task, milestone, or event listener) or
/// discretionary item.
final class CmmnPlanItem {
  CmmnPlanItem({
    required this.id,
    this.name = '',
    required this.kind,
    this.taskKind = CmmnTaskKind.generic,
    this.eventListenerKind = CmmnEventListenerKind.generic,
    this.parentStageId,
    this.isDiscretionary = false,
    this.isBlocking = true,
    this.roleId,
    this.processOrDecisionRef,
    this.timerExpression,
    this.collapsed = false,
    this.description = '',
    this.planningTable,
    CmmnItemControl? itemControl,
    this.bounds,
  }) : itemControl = itemControl ?? CmmnItemControl();

  String id;
  String name;
  CmmnPlanItemKind kind;
  CmmnTaskKind taskKind;
  CmmnEventListenerKind eventListenerKind;
  String? parentStageId;
  bool isDiscretionary;
  bool isBlocking;
  String? roleId;
  String? processOrDecisionRef;
  String? timerExpression;
  bool collapsed;
  String description;
  CmmnPlanningTable? planningTable;
  CmmnItemControl itemControl;
  CmmnBounds? bounds;

  CmmnPlanItem copy() => CmmnPlanItem(
    id: id,
    name: name,
    kind: kind,
    taskKind: taskKind,
    eventListenerKind: eventListenerKind,
    parentStageId: parentStageId,
    isDiscretionary: isDiscretionary,
    isBlocking: isBlocking,
    roleId: roleId,
    processOrDecisionRef: processOrDecisionRef,
    timerExpression: timerExpression,
    collapsed: collapsed,
    description: description,
    planningTable: planningTable?.copy(),
    itemControl: itemControl.copy(),
    bounds: bounds?.copy(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind.name,
    if (kind == CmmnPlanItemKind.task) 'taskKind': taskKind.name,
    if (kind == CmmnPlanItemKind.eventListener)
      'eventListenerKind': eventListenerKind.name,
    if (parentStageId != null) 'parentStageId': parentStageId,
    if (isDiscretionary) 'isDiscretionary': true,
    if (!isBlocking) 'isBlocking': false,
    if (roleId != null) 'roleId': roleId,
    if (processOrDecisionRef != null)
      'processOrDecisionRef': processOrDecisionRef,
    if (timerExpression != null) 'timerExpression': timerExpression,
    if (collapsed) 'collapsed': true,
    if (description.isNotEmpty) 'description': description,
    if (planningTable != null) 'planningTable': planningTable!.toJson(),
    'itemControl': itemControl.toJson(),
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory CmmnPlanItem.fromJson(Map<String, Object?> json) => CmmnPlanItem(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    kind: CmmnPlanItemKind.values.firstWhere(
      (k) => k.name == json['kind'],
      orElse: () => CmmnPlanItemKind.task,
    ),
    taskKind: CmmnTaskKind.values.firstWhere(
      (k) => k.name == json['taskKind'],
      orElse: () => CmmnTaskKind.generic,
    ),
    eventListenerKind: CmmnEventListenerKind.values.firstWhere(
      (k) => k.name == json['eventListenerKind'],
      orElse: () => CmmnEventListenerKind.generic,
    ),
    parentStageId: json['parentStageId'] as String?,
    isDiscretionary: (json['isDiscretionary'] as bool?) ?? false,
    isBlocking: (json['isBlocking'] as bool?) ?? true,
    roleId: json['roleId'] as String?,
    processOrDecisionRef: json['processOrDecisionRef'] as String?,
    timerExpression: json['timerExpression'] as String?,
    collapsed: (json['collapsed'] as bool?) ?? false,
    description: (json['description'] as String?) ?? '',
    planningTable: json['planningTable'] is Map<String, Object?>
        ? CmmnPlanningTable.fromJson(
            json['planningTable']! as Map<String, Object?>,
          )
        : null,
    itemControl: json['itemControl'] is Map<String, Object?>
        ? CmmnItemControl.fromJson(json['itemControl']! as Map<String, Object?>)
        : null,
    bounds: json['bounds'] is Map<String, Object?>
        ? CmmnBounds.fromJson(json['bounds']! as Map<String, Object?>)
        : null,
  );
}

/// CMMN 1.1 text annotation.
final class CmmnTextAnnotation {
  CmmnTextAnnotation({required this.id, this.text = '', this.bounds});
  String id;
  String text;
  CmmnBounds? bounds;

  CmmnTextAnnotation copy() =>
      CmmnTextAnnotation(id: id, text: text, bounds: bounds?.copy());

  Map<String, Object?> toJson() => {
    'id': id,
    'text': text,
    if (bounds != null) 'bounds': bounds!.toJson(),
  };

  factory CmmnTextAnnotation.fromJson(Map<String, Object?> json) =>
      CmmnTextAnnotation(
        id: (json['id'] as String?) ?? '',
        text: (json['text'] as String?) ?? '',
        bounds: json['bounds'] is Map<String, Object?>
            ? CmmnBounds.fromJson(json['bounds']! as Map<String, Object?>)
            : null,
      );
}

/// CMMN 1.1 association connecting plan items, case file items, or annotations.
final class CmmnAssociation {
  CmmnAssociation({
    required this.id,
    required this.sourceRef,
    required this.targetRef,
    this.isDiscretionaryLink = false,
    List<CmmnWaypoint>? waypoints,
  }) : waypoints = waypoints ?? <CmmnWaypoint>[];

  String id;
  String sourceRef;
  String targetRef;
  bool isDiscretionaryLink;
  final List<CmmnWaypoint> waypoints;

  CmmnAssociation copy() => CmmnAssociation(
    id: id,
    sourceRef: sourceRef,
    targetRef: targetRef,
    isDiscretionaryLink: isDiscretionaryLink,
    waypoints: List<CmmnWaypoint>.of(waypoints),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'sourceRef': sourceRef,
    'targetRef': targetRef,
    if (isDiscretionaryLink) 'isDiscretionaryLink': true,
    if (waypoints.isNotEmpty)
      'waypoints': waypoints.map((w) => w.toJson()).toList(),
  };

  factory CmmnAssociation.fromJson(Map<String, Object?> json) =>
      CmmnAssociation(
        id: (json['id'] as String?) ?? '',
        sourceRef: (json['sourceRef'] as String?) ?? '',
        targetRef: (json['targetRef'] as String?) ?? '',
        isDiscretionaryLink: (json['isDiscretionaryLink'] as bool?) ?? false,
        waypoints: (json['waypoints'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnWaypoint.fromJson)
            .toList(),
      );
}

/// Root `casePlanModel` container inside a [CmmnCase].
final class CmmnCasePlanModel {
  CmmnCasePlanModel({
    required this.id,
    this.name = 'Case Plan Model',
    this.autoComplete = false,
    this.bounds,
    List<CmmnPlanItem>? planItems,
    List<CmmnSentry>? sentries,
    List<CmmnCriterion>? criteria,
    List<CmmnCaseFileItem>? caseFileItems,
    List<CmmnTextAnnotation>? textAnnotations,
    List<CmmnAssociation>? associations,
  }) : planItems = planItems ?? <CmmnPlanItem>[],
       sentries = sentries ?? <CmmnSentry>[],
       criteria = criteria ?? <CmmnCriterion>[],
       caseFileItems = caseFileItems ?? <CmmnCaseFileItem>[],
       textAnnotations = textAnnotations ?? <CmmnTextAnnotation>[],
       associations = associations ?? <CmmnAssociation>[];

  String id;
  String name;
  bool autoComplete;
  CmmnBounds? bounds;
  final List<CmmnPlanItem> planItems;
  final List<CmmnSentry> sentries;
  final List<CmmnCriterion> criteria;
  final List<CmmnCaseFileItem> caseFileItems;
  final List<CmmnTextAnnotation> textAnnotations;
  final List<CmmnAssociation> associations;

  CmmnPlanItem? planItemById(String id) {
    for (final p in planItems) {
      if (p.id == id) return p;
    }
    return null;
  }

  CmmnSentry? sentryById(String id) {
    for (final s in sentries) {
      if (s.id == id) return s;
    }
    return null;
  }

  CmmnCriterion? criterionById(String id) {
    for (final c in criteria) {
      if (c.id == id) return c;
    }
    return null;
  }

  CmmnCaseFileItem? caseFileItemById(String id) {
    for (final f in caseFileItems) {
      if (f.id == id) return f;
    }
    return null;
  }

  CmmnCasePlanModel copy() => CmmnCasePlanModel(
    id: id,
    name: name,
    autoComplete: autoComplete,
    bounds: bounds?.copy(),
    planItems: planItems.map((e) => e.copy()).toList(),
    sentries: sentries.map((e) => e.copy()).toList(),
    criteria: criteria.map((e) => e.copy()).toList(),
    caseFileItems: caseFileItems.map((e) => e.copy()).toList(),
    textAnnotations: textAnnotations.map((e) => e.copy()).toList(),
    associations: associations.map((e) => e.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'autoComplete': autoComplete,
    if (bounds != null) 'bounds': bounds!.toJson(),
    'planItems': planItems.map((e) => e.toJson()).toList(),
    'sentries': sentries.map((e) => e.toJson()).toList(),
    'criteria': criteria.map((e) => e.toJson()).toList(),
    'caseFileItems': caseFileItems.map((e) => e.toJson()).toList(),
    'textAnnotations': textAnnotations.map((e) => e.toJson()).toList(),
    'associations': associations.map((e) => e.toJson()).toList(),
  };

  factory CmmnCasePlanModel.fromJson(Map<String, Object?> json) =>
      CmmnCasePlanModel(
        id: (json['id'] as String?) ?? 'CasePlanModel_1',
        name: (json['name'] as String?) ?? 'Case Plan Model',
        autoComplete: (json['autoComplete'] as bool?) ?? false,
        bounds: json['bounds'] is Map<String, Object?>
            ? CmmnBounds.fromJson(json['bounds']! as Map<String, Object?>)
            : null,
        planItems: (json['planItems'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnPlanItem.fromJson)
            .toList(),
        sentries: (json['sentries'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnSentry.fromJson)
            .toList(),
        criteria: (json['criteria'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnCriterion.fromJson)
            .toList(),
        caseFileItems: (json['caseFileItems'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnCaseFileItem.fromJson)
            .toList(),
        textAnnotations: (json['textAnnotations'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnTextAnnotation.fromJson)
            .toList(),
        associations: (json['associations'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnAssociation.fromJson)
            .toList(),
      );
}

/// CMMN 1.1 `cmmn:case`.
final class CmmnCase {
  CmmnCase({
    required this.id,
    this.name = 'Case',
    CmmnCasePlanModel? casePlanModel,
    List<CmmnRole>? roles,
  }) : casePlanModel =
           casePlanModel ??
           CmmnCasePlanModel(
             id: 'CasePlanModel_$id',
             name: name,
             bounds: CmmnBounds(x: 40, y: 40, width: 720, height: 420),
           ),
       roles = roles ?? <CmmnRole>[];

  String id;
  String name;
  CmmnCasePlanModel casePlanModel;
  final List<CmmnRole> roles;

  CmmnCase copy() => CmmnCase(
    id: id,
    name: name,
    casePlanModel: casePlanModel.copy(),
    roles: roles.map((r) => r.copy()).toList(),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'casePlanModel': casePlanModel.toJson(),
    'roles': roles.map((r) => r.toJson()).toList(),
  };

  factory CmmnCase.fromJson(Map<String, Object?> json) => CmmnCase(
    id: (json['id'] as String?) ?? 'Case_1',
    name: (json['name'] as String?) ?? 'Case',
    casePlanModel: json['casePlanModel'] is Map<String, Object?>
        ? CmmnCasePlanModel.fromJson(
            json['casePlanModel']! as Map<String, Object?>,
          )
        : null,
    roles: (json['roles'] as List<Object?>? ?? const [])
        .whereType<Map<String, Object?>>()
        .map(CmmnRole.fromJson)
        .toList(),
  );
}

/// Root OMG CMMN 1.1 `definitions` document.
final class CmmnDefinitions {
  CmmnDefinitions({
    required this.id,
    this.name = 'CMMN Definitions',
    this.targetNamespace = 'http://coim.uk/schema/cmmn',
    this.diagramId = 'CMMNDiagram_1',
    List<CmmnCase>? cases,
    Map<String, String>? extensionAttributes,
    List<String>? preservedUnknownXml,
  }) : cases = cases ?? <CmmnCase>[],
       extensionAttributes = extensionAttributes ?? <String, String>{},
       preservedUnknownXml = preservedUnknownXml ?? <String>[];

  String id;
  String name;
  String targetNamespace;
  String diagramId;
  final List<CmmnCase> cases;
  final Map<String, String> extensionAttributes;
  final List<String> preservedUnknownXml;

  CmmnCase get primaryCase => cases.isNotEmpty
      ? cases.first
      : (cases..add(CmmnCase(id: 'Case_1', name: name))).first;

  Object? elementById(String id) {
    for (final c in cases) {
      if (c.id == id) return c;
      final cp = c.casePlanModel;
      if (cp.id == id) return cp;
      final pi = cp.planItemById(id);
      if (pi != null) return pi;
      final s = cp.sentryById(id);
      if (s != null) return s;
      final cr = cp.criterionById(id);
      if (cr != null) return cr;
      final f = cp.caseFileItemById(id);
      if (f != null) return f;
      for (final a in cp.textAnnotations) {
        if (a.id == id) return a;
      }
      for (final assoc in cp.associations) {
        if (assoc.id == id) return assoc;
      }
      for (final r in c.roles) {
        if (r.id == id) return r;
      }
    }
    return null;
  }

  CmmnBounds? boundsOf(String id) => switch (elementById(id)) {
    final CmmnCasePlanModel cp => cp.bounds,
    final CmmnPlanItem pi => pi.bounds,
    final CmmnCriterion cr => cr.bounds,
    final CmmnCaseFileItem f => f.bounds,
    final CmmnTextAnnotation a => a.bounds,
    _ => null,
  };

  void setBounds(String id, CmmnBounds bounds) {
    switch (elementById(id)) {
      case final CmmnCasePlanModel cp:
        cp.bounds = bounds;
      case final CmmnPlanItem pi:
        pi.bounds = bounds;
      case final CmmnCriterion cr:
        cr.bounds = bounds;
      case final CmmnCaseFileItem f:
        f.bounds = bounds;
      case final CmmnTextAnnotation a:
        a.bounds = bounds;
      default:
        break;
    }
  }

  Set<String> get allIds => <String>{
    for (final c in cases) ...<String>[
      c.id,
      c.casePlanModel.id,
      for (final p in c.casePlanModel.planItems) p.id,
      for (final s in c.casePlanModel.sentries) s.id,
      for (final cr in c.casePlanModel.criteria) cr.id,
      for (final f in c.casePlanModel.caseFileItems) f.id,
      for (final a in c.casePlanModel.textAnnotations) a.id,
      for (final assoc in c.casePlanModel.associations) assoc.id,
      for (final r in c.roles) r.id,
    ],
  };

  CmmnDefinitions copy() => CmmnDefinitions(
    id: id,
    name: name,
    targetNamespace: targetNamespace,
    diagramId: diagramId,
    cases: cases.map((c) => c.copy()).toList(),
    extensionAttributes: Map<String, String>.of(extensionAttributes),
    preservedUnknownXml: List<String>.of(preservedUnknownXml),
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'targetNamespace': targetNamespace,
    'diagramId': diagramId,
    'cases': cases.map((c) => c.toJson()).toList(),
    if (extensionAttributes.isNotEmpty)
      'extensionAttributes': extensionAttributes,
    if (preservedUnknownXml.isNotEmpty)
      'preservedUnknownXml': preservedUnknownXml,
  };

  factory CmmnDefinitions.fromJson(Map<String, Object?> json) =>
      CmmnDefinitions(
        id: (json['id'] as String?) ?? 'Definitions_1',
        name: (json['name'] as String?) ?? 'CMMN Definitions',
        targetNamespace:
            (json['targetNamespace'] as String?) ?? 'http://coim.uk/schema/cmmn',
        diagramId: (json['diagramId'] as String?) ?? 'CMMNDiagram_1',
        cases: (json['cases'] as List<Object?>? ?? const [])
            .whereType<Map<String, Object?>>()
            .map(CmmnCase.fromJson)
            .toList(),
        extensionAttributes:
            (json['extensionAttributes'] as Map<String, Object?>? ?? const {})
                .map((k, v) => MapEntry(k, '$v')),
        preservedUnknownXml:
            (json['preservedUnknownXml'] as List<Object?>? ?? const [])
                .whereType<String>()
                .toList(),
      );
}
