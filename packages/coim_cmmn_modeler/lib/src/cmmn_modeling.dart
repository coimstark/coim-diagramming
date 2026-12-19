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

  CmmnPlanItem createStage({
    String? id,
    String name = 'Stage',
    String? parentStageId,
    bool autoComplete = false,
    double x = 90,
    double y = 100,
    double width = 320,
    double height = 180,
  }) {
    final item = CmmnPlanItem(
      id: id ?? _nextId('Stage'),
      name: name,
      kind: CmmnPlanItemKind.stage,
      parentStageId: parentStageId,
      itemControl: CmmnItemControl(autoComplete: autoComplete),
      bounds: CmmnBounds(x: x, y: y, width: width, height: height),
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
    double x = 120,
    double y = 140,
  }) {
    final item = CmmnPlanItem(
      id: id ?? _nextId('Task'),
      name: name,
      kind: CmmnPlanItemKind.task,
      taskKind: taskKind,
      parentStageId: parentStageId,
      isDiscretionary: isDiscretionary,
      roleId: roleId,
      bounds: CmmnBounds(x: x, y: y, width: 140, height: 80),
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
    double x = 320,
    double y = 156,
  }) {
    final item = CmmnPlanItem(
      id: id ?? _nextId('Milestone'),
      name: name,
      kind: CmmnPlanItemKind.milestone,
      parentStageId: parentStageId,
      bounds: CmmnBounds(x: x, y: y, width: 140, height: 48),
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
    double x = 120,
    double y = 260,
  }) {
    final item = CmmnPlanItem(
      id: id ?? _nextId('Listener'),
      name: name,
      kind: CmmnPlanItemKind.eventListener,
      eventListenerKind: listenerKind,
      parentStageId: parentStageId,
      bounds: CmmnBounds(x: x, y: y, width: 44, height: 44),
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
    double x = 110,
    double y = 320,
  }) {
    final item = CmmnCaseFileItem(
      id: id ?? _nextId('CFI'),
      name: name,
      definitionType: definitionType,
      bounds: CmmnBounds(x: x, y: y, width: 92, height: 64),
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
    bool? isDiscretionary,
    bool? requiredRule,
    bool? repetitionRule,
    bool? manualActivationRule,
    bool? autoComplete,
    String? roleId,
    String? description,
  }) {
    mutate('updatePlanItem', (d) {
      final pi = d.primaryCase.casePlanModel.planItemById(id);
      if (pi == null) return;
      if (name != null) pi.name = name;
      if (taskKind != null) pi.taskKind = taskKind;
      if (isDiscretionary != null) pi.isDiscretionary = isDiscretionary;
      if (requiredRule != null) pi.itemControl.requiredRule = requiredRule;
      if (repetitionRule != null) pi.itemControl.repetitionRule = repetitionRule;
      if (manualActivationRule != null) {
        pi.itemControl.manualActivationRule = manualActivationRule;
      }
      if (autoComplete != null) pi.itemControl.autoComplete = autoComplete;
      if (roleId != null) pi.roleId = roleId;
      if (description != null) pi.description = description;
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
      cp.planItems.removeWhere((p) => p.id == id);
      for (final p in cp.planItems) {
        if (p.parentStageId == id) p.parentStageId = null;
      }
      cp.caseFileItems.removeWhere((f) => f.id == id);
      cp.textAnnotations.removeWhere((a) => a.id == id);
      cp.criteria.removeWhere((c) => c.id == id || c.planItemId == id);
      for (final s in cp.sentries) {
        s.onParts.removeWhere((o) => o.sourceRef == id || o.id == id);
      }
      cp.sentries.removeWhere((s) => s.id == id);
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
