import 'package:coim_cmmn_core/coim_cmmn_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'cmmn_auto_layout.dart';
import 'cmmn_rules.dart';

/// Transactional undo/redo modeling API for OMG CMMN 1.1 models.
final class CmmnModeling {
  CmmnModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required CmmnDefinitions? Function() getDefinitions,
    required void Function(CmmnDefinitions) setDefinitions,
  }) : _getDefs = getDefinitions,
       _setDefs = setDefinitions {
    commandStack.register(
      'cmmn.model.mutate',
      _CmmnMutateHandler(setDefinitions: _setDefs, rebuild: rebuildScene),
    );
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final CmmnRules rules;
  final CmmnDefinitions? Function() _getDefs;
  final void Function(CmmnDefinitions) _setDefs;
  int _seq = 0;

  String _nextId(String prefix) {
    final existing = _getDefs()?.allIds ?? const <String>{};
    while (true) {
      final candidate = '${prefix}_${++_seq}';
      if (!existing.contains(candidate)) return candidate;
    }
  }

  void rebuildScene() {
    final defs = _getDefs();
    if (defs == null) return;
    const CmmnSceneBuilder().build(defs, diagram);
  }

  void mutate(
    String action,
    void Function(CmmnDefinitions draft) apply, {
    String? elementId,
  }) {
    final before = _getDefs();
    if (before == null) throw StateError('No CMMN definitions loaded.');
    final after = before.copy();
    apply(after);
    commandStack.execute('cmmn.model.mutate', <String, Object?>{
      'action': action,
      'elementId': ?elementId,
      '__before': before,
      '__after': after,
    });
  }

  void syncBoundsFromScene(DiagramElement element) {
    final defs = _getDefs();
    if (defs == null || element is! DiagramShape) return;
    final b = element.bounds;
    defs.setBounds(
      element.id,
      CmmnBounds(x: b.x, y: b.y, width: b.width, height: b.height),
    );
  }

  /// Computes a non-overlapping position for a newly created item when the
  /// caller omits explicit coordinates.
  (double, double) _autoOffset(
    CmmnCasePlanModel cp, {
    required double baseX,
    required double baseY,
    String? parentStageId,
  }) {
    var startX = baseX;
    var startY = baseY;
    if (parentStageId != null) {
      final parentBounds = cp.planItemById(parentStageId)?.bounds;
      if (parentBounds != null) {
        startX = parentBounds.x + 24;
        startY = parentBounds.y + 44;
      }
    }
    final occupied = <(double, double)>[
      for (final p in cp.planItems)
        if (p.bounds != null) (p.bounds!.x, p.bounds!.y),
      for (final f in cp.caseFileItems)
        if (f.bounds != null) (f.bounds!.x, f.bounds!.y),
    ];
    for (var step = 0; step < 48; step++) {
      final cx = startX + (step % 6) * 28.0 + (step ~/ 6) * 16.0;
      final cy = startY + (step % 6) * 24.0 + (step ~/ 6) * 18.0;
      final collides = occupied.any(
        (pt) => (pt.$1 - cx).abs() < 12 && (pt.$2 - cy).abs() < 12,
      );
      if (!collides) return (cx, cy);
    }
    return (startX + 32, startY + 32);
  }

  (double, double) _resolvePosition({
    required double? x,
    required double? y,
    required double baseX,
    required double baseY,
    String? parentStageId,
  }) {
    if (x != null && y != null) return (x, y);
    final cp = _getDefs()?.primaryCase.casePlanModel;
    if (cp == null) return (x ?? baseX, y ?? baseY);
    final auto = _autoOffset(
      cp,
      baseX: baseX,
      baseY: baseY,
      parentStageId: parentStageId,
    );
    return (x ?? auto.$1, y ?? auto.$2);
  }

  CmmnPlanItem createStage({
    String? id,
    String name = 'Stage',
    String? parentStageId,
    bool autoComplete = false,
    double? x,
    double? y,
    double width = 320,
    double height = 180,
  }) {
    final pos = _resolvePosition(
      x: x,
      y: y,
      baseX: 90,
      baseY: 100,
      parentStageId: parentStageId,
    );
    final item = CmmnPlanItem(
      id: id ?? _nextId('Stage'),
      name: name,
      kind: CmmnPlanItemKind.stage,
      parentStageId: parentStageId,
      itemControl: CmmnItemControl(autoComplete: autoComplete),
      bounds: CmmnBounds(x: pos.$1, y: pos.$2, width: width, height: height),
    );
    mutate(
      'createStage',
      (d) => d.primaryCase.casePlanModel.planItems.add(item.copy()),
      elementId: item.id,
    );
    return item;
  }

  CmmnPlanItem createTask({
    String? id,
    String name = 'Task',
    CmmnTaskKind taskKind = CmmnTaskKind.human,
    String? parentStageId,
    bool isDiscretionary = false,
    String? roleId,
    double? x,
    double? y,
  }) {
    final pos = _resolvePosition(
      x: x,
      y: y,
      baseX: 120,
      baseY: 140,
      parentStageId: parentStageId,
    );
    final item = CmmnPlanItem(
      id: id ?? _nextId('Task'),
      name: name,
      kind: CmmnPlanItemKind.task,
      taskKind: taskKind,
      parentStageId: parentStageId,
      isDiscretionary: isDiscretionary,
      roleId: roleId,
      bounds: CmmnBounds(x: pos.$1, y: pos.$2, width: 140, height: 80),
    );
    mutate(
      'createTask',
      (d) => d.primaryCase.casePlanModel.planItems.add(item.copy()),
      elementId: item.id,
    );
    return item;
  }

  CmmnPlanItem createMilestone({
    String? id,
    String name = 'Milestone',
    String? parentStageId,
    double? x,
    double? y,
  }) {
    final pos = _resolvePosition(
      x: x,
      y: y,
      baseX: 320,
      baseY: 156,
      parentStageId: parentStageId,
    );
    final item = CmmnPlanItem(
      id: id ?? _nextId('Milestone'),
      name: name,
      kind: CmmnPlanItemKind.milestone,
      parentStageId: parentStageId,
      bounds: CmmnBounds(x: pos.$1, y: pos.$2, width: 140, height: 48),
    );
    mutate(
      'createMilestone',
      (d) => d.primaryCase.casePlanModel.planItems.add(item.copy()),
      elementId: item.id,
    );
    return item;
  }

  CmmnPlanItem createEventListener({
    String? id,
    String name = 'Event',
    CmmnEventListenerKind listenerKind = CmmnEventListenerKind.user,
    String? parentStageId,
    double? x,
    double? y,
  }) {
    final pos = _resolvePosition(
      x: x,
      y: y,
      baseX: 120,
      baseY: 260,
      parentStageId: parentStageId,
    );
    final item = CmmnPlanItem(
      id: id ?? _nextId('Listener'),
      name: name,
      kind: CmmnPlanItemKind.eventListener,
      eventListenerKind: listenerKind,
      parentStageId: parentStageId,
      bounds: CmmnBounds(x: pos.$1, y: pos.$2, width: 44, height: 44),
    );
    mutate(
      'createEventListener',
      (d) => d.primaryCase.casePlanModel.planItems.add(item.copy()),
      elementId: item.id,
    );
    return item;
  }

  CmmnCaseFileItem createCaseFileItem({
    String? id,
    String name = 'Case Document',
    String definitionType = 'document',
    String? parentStageId,
    double? x,
    double? y,
  }) {
    final pos = _resolvePosition(
      x: x,
      y: y,
      baseX: 110,
      baseY: 320,
      parentStageId: parentStageId,
    );
    final item = CmmnCaseFileItem(
      id: id ?? _nextId('CFI'),
      name: name,
      definitionType: definitionType,
      parentStageId: parentStageId,
      bounds: CmmnBounds(x: pos.$1, y: pos.$2, width: 92, height: 64),
    );
    mutate(
      'createCaseFileItem',
      (d) => d.primaryCase.casePlanModel.caseFileItems.add(item.copy()),
      elementId: item.id,
    );
    return item;
  }

  CmmnRole addRole({String? id, required String name}) {
    final role = CmmnRole(id: id ?? _nextId('Role'), name: name);
    mutate('addRole', (d) => d.primaryCase.roles.add(role.copy()), elementId: role.id);
    return role;
  }

  void updateRole(String roleId, String name) {
    mutate('updateRole', (d) {
      for (final r in d.primaryCase.roles) {
        if (r.id == roleId) {
          r.name = name;
          break;
        }
      }
    }, elementId: roleId);
  }

  void removeRole(String roleId) {
    mutate('removeRole', (d) {
      d.primaryCase.roles.removeWhere((r) => r.id == roleId);
      for (final p in d.primaryCase.casePlanModel.planItems) {
        if (p.roleId == roleId) p.roleId = null;
      }
    }, elementId: roleId);
  }

  void assignRole(String planItemId, String? roleId) {
    mutate('assignRole', (d) {
      final pi = d.primaryCase.casePlanModel.planItemById(planItemId);
      if (pi == null) return;
      if (roleId != null && !d.primaryCase.roles.any((r) => r.id == roleId)) {
        return;
      }
      pi.roleId = roleId;
    }, elementId: planItemId);
  }

  void renameElement(String id, String name) {
    mutate('renameElement', (d) {
      final el = d.elementById(id);
      switch (el) {
        case final CmmnPlanItem pi:
          pi.name = name;
        case final CmmnCaseFileItem f:
          f.name = name;
        case final CmmnTextAnnotation a:
          a.text = name;
        case final CmmnCasePlanModel cp:
          cp.name = name;
        case final CmmnCase c:
          c.name = name;
        case final CmmnRole r:
          r.name = name;
        case final CmmnSentry s:
          s.name = name;
        case final CmmnCriterion cr:
          final sentry = d.primaryCase.casePlanModel.sentryById(cr.sentryRef);
          if (sentry != null) sentry.name = name;
        default:
          break;
      }
    }, elementId: id);
  }

  bool reparentPlanItem(String itemId, String? newParentStageId) {
    final defs = _getDefs();
    if (defs == null) return false;
    final cp = defs.primaryCase.casePlanModel;
    final existing = cp.planItemById(itemId);
    if (existing == null) return false;
    if (!rules.canNestInto(itemId, newParentStageId)) return false;
    if (existing.parentStageId == newParentStageId) return true;
    mutate('reparentPlanItem', (d) {
      final pi = d.primaryCase.casePlanModel.planItemById(itemId);
      if (pi != null) pi.parentStageId = newParentStageId;
    }, elementId: itemId);
    return true;
  }

  void toggleStageCollapsed(String stageId, {bool? collapsed}) {
    mutate('toggleStageCollapsed', (d) {
      final pi = d.primaryCase.casePlanModel.planItemById(stageId);
      if (pi == null || pi.kind != CmmnPlanItemKind.stage) return;
      pi.collapsed = collapsed ?? !pi.collapsed;
    }, elementId: stageId);
  }

  CmmnCriterion? addCriterion(
    String ownerId, {
    required bool isExit,
    String? sentryRef,
    String? ifPart,
    String? name,
    String? id,
  }) {
    final kind = isExit ? CmmnCriterionKind.exit : CmmnCriterionKind.entry;
    if (!rules.canAttachCriterion(ownerId, kind)) return null;
    CmmnSentry? createdSentry;
    final resolvedSentryRef = sentryRef ?? (createdSentry = CmmnSentry(
      id: _nextId('Sentry'),
      name: name ?? '',
      ifPart: ifPart,
    )).id;
    final criterion = CmmnCriterion(
      id: id ?? _nextId('Crit'),
      kind: kind,
      planItemId: ownerId,
      sentryRef: resolvedSentryRef,
    );
    mutate('addCriterion', (d) {
      final cp = d.primaryCase.casePlanModel;
      if (createdSentry != null) cp.sentries.add(createdSentry.copy());
      cp.criteria.add(criterion.copy());
    }, elementId: criterion.id);
    return criterion;
  }

  void updateCriterion(
    String criterionId, {
    CmmnCriterionKind? kind,
    String? sentryRef,
    String? ownerId,
  }) {
    if (ownerId != null || kind != null) {
      final defs = _getDefs();
      final existing = defs?.primaryCase.casePlanModel.criterionById(criterionId);
      if (existing == null) return;
      final nextOwner = ownerId ?? existing.planItemId;
      final nextKind = kind ?? existing.kind;
      if (!rules.canAttachCriterion(nextOwner, nextKind)) return;
    }
    mutate('updateCriterion', (d) {
      final cr = d.primaryCase.casePlanModel.criterionById(criterionId);
      if (cr == null) return;
      if (kind != null) {
        if (cr.kind != kind) cr.bounds = null;
        cr.kind = kind;
      }
      if (sentryRef != null) cr.sentryRef = sentryRef;
      if (ownerId != null) {
        if (cr.planItemId != ownerId) cr.bounds = null;
        cr.planItemId = ownerId;
      }
    }, elementId: criterionId);
  }

  void deleteSentry(String sentryId) {
    mutate('deleteSentry', (d) {
      final cp = d.primaryCase.casePlanModel;
      cp.criteria.removeWhere((c) => c.sentryRef == sentryId);
      cp.sentries.removeWhere((s) => s.id == sentryId);
    }, elementId: sentryId);
  }

  void updateSentry(
    String sentryId, {
    String? name,
    String? ifPart,
    bool clearIfPart = false,
    String? onPartId,
    CmmnStandardEvent? standardEvent,
  }) {
    mutate('updateSentry', (d) {
      final s = d.primaryCase.casePlanModel.sentryById(sentryId);
      if (s == null) return;
      if (name != null) s.name = name;
      if (clearIfPart) {
        s.ifPart = null;
      } else if (ifPart != null) {
        s.ifPart = ifPart;
      }
      if (standardEvent != null) {
        for (final op in s.onParts) {
          if (onPartId == null || op.id == onPartId) {
            op.standardEvent = standardEvent;
          }
        }
      }
    }, elementId: sentryId);
  }

  CmmnCriterion? connectWithSentry({
    required String sourcePlanItemId,
    required String targetPlanItemId,
    CmmnCriterionKind kind = CmmnCriterionKind.entry,
    CmmnStandardEvent standardEvent = CmmnStandardEvent.complete,
    String? ifPart,
  }) {
    if (!rules.canAttachCriterion(targetPlanItemId, kind)) return null;
    if (!rules.canConnectSentry(sourcePlanItemId, targetPlanItemId)) return null;
    final sentry = CmmnSentry(
      id: _nextId('Sentry'),
      ifPart: ifPart,
      onParts: <CmmnPlanItemOnPart>[
        CmmnPlanItemOnPart(
          id: _nextId('OnPart'),
          sourceRef: sourcePlanItemId,
          standardEvent: standardEvent,
        ),
      ],
    );
    final criterion = CmmnCriterion(
      id: _nextId('Crit'),
      kind: kind,
      planItemId: targetPlanItemId,
      sentryRef: sentry.id,
    );
    mutate('connectWithSentry', (d) {
      d.primaryCase.casePlanModel.sentries.add(sentry.copy());
      d.primaryCase.casePlanModel.criteria.add(criterion.copy());
    }, elementId: criterion.id);
    return criterion;
  }

  CmmnAssociation associate(String sourceId, String targetId, {String? id}) {
    final assoc = CmmnAssociation(
      id: id ?? _nextId('Assoc'),
      sourceRef: sourceId,
      targetRef: targetId,
    );
    mutate(
      'associate',
      (d) => d.primaryCase.casePlanModel.associations.add(assoc.copy()),
      elementId: assoc.id,
    );
    return assoc;
  }

  void updatePlanItem(
    String id, {
    String? name,
    CmmnTaskKind? taskKind,
    CmmnEventListenerKind? eventListenerKind,
    bool? isDiscretionary,
    bool? requiredRule,
    bool? repetitionRule,
    bool? manualActivationRule,
    bool? autoComplete,
    bool? collapsed,
    String? roleId,
    bool clearRoleId = false,
    String? timerExpression,
    String? processOrDecisionRef,
    String? description,
  }) {
    mutate('updatePlanItem', (d) {
      final pi = d.primaryCase.casePlanModel.planItemById(id);
      if (pi == null) return;
      if (name != null) pi.name = name;
      if (taskKind != null) pi.taskKind = taskKind;
      if (eventListenerKind != null) pi.eventListenerKind = eventListenerKind;
      if (isDiscretionary != null) pi.isDiscretionary = isDiscretionary;
      if (requiredRule != null) pi.itemControl.requiredRule = requiredRule;
      if (repetitionRule != null) pi.itemControl.repetitionRule = repetitionRule;
      if (manualActivationRule != null) {
        pi.itemControl.manualActivationRule = manualActivationRule;
      }
      if (autoComplete != null) pi.itemControl.autoComplete = autoComplete;
      if (collapsed != null && pi.kind == CmmnPlanItemKind.stage) {
        pi.collapsed = collapsed;
      }
      if (clearRoleId) {
        pi.roleId = null;
      } else if (roleId != null) {
        pi.roleId = roleId;
      }
      if (timerExpression != null) pi.timerExpression = timerExpression;
      if (processOrDecisionRef != null) {
        pi.processOrDecisionRef = processOrDecisionRef;
      }
      if (description != null) pi.description = description;
    }, elementId: id);
  }

  void updateCasePlanModel(
    String id, {
    String? name,
    bool? autoComplete,
  }) {
    mutate('updateCasePlanModel', (d) {
      final cp = d.primaryCase.casePlanModel;
      if (cp.id != id) return;
      if (name != null) cp.name = name;
      if (autoComplete != null) cp.autoComplete = autoComplete;
    }, elementId: id);
  }

  void updateSentryIfPart(String sentryId, String? ifPart) {
    mutate('updateSentryIfPart', (d) {
      final s = d.primaryCase.casePlanModel.sentryById(sentryId);
      if (s != null) s.ifPart = ifPart;
    }, elementId: sentryId);
  }

  void deleteElement(String id) {
    mutate('deleteElement', (d) {
      final cp = d.primaryCase.casePlanModel;
      final removedCriteria = cp.criteria
          .where((c) => c.id == id || c.planItemId == id)
          .toList();
      final candidateSentries = removedCriteria.map((c) => c.sentryRef).toSet();
      cp.planItems.removeWhere((p) => p.id == id);
      for (final p in cp.planItems) {
        if (p.parentStageId == id) p.parentStageId = null;
      }
      for (final f in cp.caseFileItems) {
        if (f.parentStageId == id) f.parentStageId = null;
      }
      cp.caseFileItems.removeWhere((f) => f.id == id);
      cp.textAnnotations.removeWhere((a) => a.id == id);
      cp.criteria.removeWhere((c) => c.id == id || c.planItemId == id);
      for (final s in cp.sentries) {
        s.onParts.removeWhere((o) => o.sourceRef == id || o.id == id);
      }
      cp.sentries.removeWhere(
        (s) =>
            s.id == id ||
            (candidateSentries.contains(s.id) &&
                !cp.criteria.any((c) => c.sentryRef == s.id)),
      );
      cp.associations.removeWhere(
        (a) => a.id == id || a.sourceRef == id || a.targetRef == id,
      );
    }, elementId: id);
  }

  void runAutoLayout() {
    mutate('autoLayout', (d) => const CmmnAutoLayout().layout(d));
  }
}

final class _CmmnMutateHandler implements CommandHandler {
  _CmmnMutateHandler({
    required this.setDefinitions,
    required this.rebuild,
  });

  final void Function(CmmnDefinitions) setDefinitions;
  final void Function() rebuild;

  @override
  void preExecute(CommandContext context) {}

  @override
  List<DiagramElement> execute(CommandContext context) {
    setDefinitions(context['__after']! as CmmnDefinitions);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  void postExecute(CommandContext context) {}

  @override
  List<DiagramElement> revert(CommandContext context) {
    setDefinitions(context['__before']! as CmmnDefinitions);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  bool? canExecute(CommandContext context) => true;
}
