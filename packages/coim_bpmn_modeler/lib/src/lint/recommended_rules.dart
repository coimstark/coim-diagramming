import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

import 'lint_types.dart';

List<ModdleElement> _elemList(ModdleElement node, String prop) {
  final val = node.get(prop);
  if (val is! List) return const <ModdleElement>[];
  return val.whereType<ModdleElement>().toList();
}

ModdleElement? _findParent(ModdleElement? node, String type) {
  if (node == null) return null;
  final parent = node.moddleParent;
  if (parent == null) return node;
  if (parent.instanceOf(type)) return parent;
  return _findParent(parent, type);
}

bool _hasCondition(ModdleElement flow) =>
    flow.get('conditionExpression') != null;

bool _isDefaultFlow(ModdleElement owner, ModdleElement flow) =>
    identical(owner.get('default'), flow);

bool _isLinkEvent(ModdleElement node) {
  if (!node.instanceOf('bpmn:Event')) return false;
  return _elemList(
    node,
    'eventDefinitions',
  ).any((d) => d.instanceOf('bpmn:LinkEventDefinition'));
}

String? _linkName(ModdleElement event) {
  for (final d in _elemList(event, 'eventDefinitions')) {
    if (d.instanceOf('bpmn:LinkEventDefinition')) {
      return d.get('name') as String?;
    }
  }
  return null;
}

bool _isInExecutableProcess(ModdleElement node) {
  final process = _findParent(node, 'bpmn:Process');
  return process != null && process.get('isExecutable') == true;
}

abstract class _BuiltInBpmnLintRule extends BpmnLintRule {
  const _BuiltInBpmnLintRule();

  @override
  String? get documentationUrl =>
      'https://github.com/bpmn-io/bpmnlint/blob/main/docs/rules/$id.md';
}

/// All 27 recommended rules from `bpmnlint@12.2.0` plus `conditional-event`
/// and `standard-size` optional rules.
List<BpmnLintRule> createBuiltInBpmnLintRules() => const <BpmnLintRule>[
  _AdHocSubProcessRule(),
  _ConditionalFlowsRule(),
  _EndEventRequiredRule(),
  _EventBasedGatewayRule(),
  _EventSubProcessTypedStartEventRule(),
  _FakeJoinRule(),
  _GlobalElementsRule(),
  _LabelRequiredRule(),
  _LinkEventRule(),
  _NoBpmndiRule(),
  _DiscouragedTypeRule(
    id: 'no-complex-gateway',
    type: 'bpmn:ComplexGateway',
    category: BpmnLintCategory.modeling,
    defaultSeverity: BpmnLintSeverity.error,
    suggestion:
        'Replace ComplexGateway with Exclusive/Parallel/Inclusive gateways.',
  ),
  _NoDisconnectedRule(),
  _NoDuplicateSequenceFlowsRule(),
  _NoGatewayJoinForkRule(),
  _NoImplicitSplitRule(),
  _NoImplicitEndRule(),
  _NoImplicitStartRule(),
  _DiscouragedTypeRule(
    id: 'no-inclusive-gateway',
    type: 'bpmn:InclusiveGateway',
    category: BpmnLintCategory.engine,
    defaultSeverity: BpmnLintSeverity.warning,
    suggestion: 'Prefer ExclusiveGateway or ParallelGateway when possible.',
  ),
  _NoMultiInstanceTerminationRule(),
  _NoOverlappingElementsRule(),
  _SingleBlankStartEventRule(),
  _SingleEventDefinitionRule(),
  _StartEventRequiredRule(),
  _SubProcessBlankStartEventRule(),
  _SuperfluousGatewayRule(),
  _SuperfluousLabelRule(),
  _SuperfluousTerminationRule(),
  _ConditionalEventRule(),
  _StandardSizeRule(),
];

// 1. ad-hoc-sub-process
final class _AdHocSubProcessRule extends BpmnLintRule {
  const _AdHocSubProcessRule();

  @override
  String get id => 'ad-hoc-sub-process';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:AdHocSubProcess')) return;
    for (final fe in _elemList(node, 'flowElements')) {
      if (fe.instanceOf('bpmn:StartEvent')) {
        reporter.report(
          fe.get('id') as String?,
          'A <Start Event> is not allowed in <Ad Hoc Sub Process>',
          suggestedResolution:
              'Remove the start event inside the ad-hoc subprocess.',
        );
      }
      if (fe.instanceOf('bpmn:EndEvent')) {
        reporter.report(
          fe.get('id') as String?,
          'An <End Event> is not allowed in <Ad Hoc Sub Process>',
          suggestedResolution:
              'Remove the end event inside the ad-hoc subprocess.',
        );
      }
    }
  }
}

// 2. conditional-flows
final class _ConditionalFlowsRule extends BpmnLintRule {
  const _ConditionalFlowsRule();

  @override
  String get id => 'conditional-flows';
  @override
  BpmnLintCategory get category => BpmnLintCategory.engine;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    final outgoing = _elemList(node, 'outgoing');
    final isConditionalFork =
        node.get('default') != null || outgoing.any(_hasCondition);
    if (!isConditionalFork) return;

    for (final flow in outgoing) {
      if (!_hasCondition(flow) && !_isDefaultFlow(node, flow)) {
        reporter.report(
          flow.get('id') as String?,
          'Sequence flow is missing condition',
          property: 'conditionExpression',
          suggestedResolution:
              'Add a conditionExpression or mark the flow as default.',
        );
      }
    }
  }
}

// 3. end-event-required
final class _EndEventRequiredRule extends BpmnLintRule {
  const _EndEventRequiredRule();

  @override
  String get id => 'end-event-required';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if ((!node.instanceOf('bpmn:Process') &&
            !node.instanceOf('bpmn:SubProcess')) ||
        node.instanceOf('bpmn:AdHocSubProcess')) {
      return;
    }
    final hasEnd = _elemList(
      node,
      'flowElements',
    ).any((fe) => fe.instanceOf('bpmn:EndEvent'));
    if (!hasEnd) {
      final kind = node.instanceOf('bpmn:SubProcess')
          ? 'Sub process'
          : 'Process';
      reporter.report(
        node.get('id') as String?,
        '$kind is missing end event',
        suggestedResolution: 'Add an EndEvent at the completion path.',
      );
    }
  }
}

// 4. event-based-gateway
final class _EventBasedGatewayRule extends BpmnLintRule {
  const _EventBasedGatewayRule();

  @override
  String get id => 'event-based-gateway';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:EventBasedGateway')) return;
    final outgoing = _elemList(node, 'outgoing');
    if (outgoing.length < 2) {
      reporter.report(
        node.get('id') as String?,
        'An <Event-based Gateway> must have at least 2 outgoing <Sequence Flows>',
      );
    }
    for (final flow in outgoing) {
      if (_hasCondition(flow)) {
        reporter.report(
          flow.get('id') as String?,
          'A <Sequence Flow> outgoing from an <Event-based Gateway> must not be conditional',
          property: 'conditionExpression',
        );
      }
    }
  }
}

// 5. event-sub-process-typed-start-event
final class _EventSubProcessTypedStartEventRule extends BpmnLintRule {
  const _EventSubProcessTypedStartEventRule();

  @override
  String get id => 'event-sub-process-typed-start-event';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:SubProcess') ||
        node.get('triggeredByEvent') != true) {
      return;
    }
    for (final fe in _elemList(node, 'flowElements')) {
      if (!fe.instanceOf('bpmn:StartEvent')) continue;
      if (_elemList(fe, 'eventDefinitions').isEmpty) {
        reporter.report(
          fe.get('id') as String?,
          'Start event is missing event definition',
          property: 'eventDefinitions',
        );
      }
    }
  }
}

// 6. fake-join
final class _FakeJoinRule extends BpmnLintRule {
  const _FakeJoinRule();

  @override
  String get id => 'fake-join';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (node.instanceOf('bpmn:FlowElementsContainer')) {
      final links = _elemList(
        node,
        'flowElements',
      ).where(_isLinkEvent).toList();
      final byName = <String, List<ModdleElement>>{};
      for (final l in links) {
        final name = _linkName(l);
        if (name != null && name.isNotEmpty) {
          byName.putIfAbsent(name, () => <ModdleElement>[]).add(l);
        }
      }
      for (final entry in byName.entries) {
        final throwsCount = entry.value
            .where((e) => e.instanceOf('bpmn:ThrowEvent'))
            .length;
        final catches = entry.value
            .where((e) => e.instanceOf('bpmn:CatchEvent'))
            .toList();
        if (throwsCount > 1 && catches.length == 1) {
          reporter.report(
            catches.first.get('id') as String?,
            'Link throw events with link name <${entry.key}> do not join',
          );
        }
      }
    }

    if (!node.instanceOf('bpmn:Activity') && !node.instanceOf('bpmn:Event')) {
      return;
    }

    if (_elemList(node, 'incoming').length > 1) {
      reporter.report(
        node.get('id') as String?,
        'Incoming flows do not join',
        suggestedResolution:
            'Insert an explicit ExclusiveGateway before merging flows.',
      );
    }
  }
}

// 7. global
final class _GlobalElementsRule extends BpmnLintRule {
  const _GlobalElementsRule();

  @override
  String get id => 'global';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  static const Set<String> _globalTypes = <String>{
    'bpmn:Error',
    'bpmn:Escalation',
    'bpmn:Message',
    'bpmn:Signal',
  };

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Definitions')) return;

    final rootGlobals = _elemList(
      node,
      'rootElements',
    ).where((e) => _globalTypes.any(e.instanceOf)).toList();
    if (rootGlobals.isEmpty) return;

    final referencing = <ModdleElement>[];
    void collectRefs(ModdleElement el) {
      if (el.instanceOf('bpmn:Definitions')) {
        for (final r in _elemList(el, 'rootElements')) {
          collectRefs(r);
        }
      }
      if (el.instanceOf('bpmn:FlowElementsContainer')) {
        for (final fe in _elemList(el, 'flowElements')) {
          collectRefs(fe);
        }
      }
      if (el.instanceOf('bpmn:Event')) {
        referencing.addAll(_elemList(el, 'eventDefinitions'));
      }
      if (el.instanceOf('bpmn:Collaboration')) {
        for (final mf in _elemList(el, 'messageFlows')) {
          collectRefs(mf);
        }
      }
      if (el.instanceOf('bpmn:MessageFlow') ||
          el.instanceOf('bpmn:ReceiveTask') ||
          el.instanceOf('bpmn:SendTask')) {
        referencing.add(el);
      }
    }

    collectRefs(node);

    for (final g in rootGlobals) {
      final gid = g.get('id') as String?;
      final name = g.get('name') as String?;
      if (name != null && name.trim().isEmpty) {
        reporter.report(gid, 'Element is missing name', property: 'name');
      } else if (name == null) {
        // upstream uses `event.name?.trim() !== ''`, which passes when null unless string is empty;
        // retain exact parity with bpmnlint/rules/global.js!
      }

      var isUsed = false;
      if (g.instanceOf('bpmn:Error')) {
        isUsed = referencing.any(
          (r) =>
              r.instanceOf('bpmn:ErrorEventDefinition') &&
              (r.get('errorRef') as ModdleElement?)?.get('id') == gid,
        );
      } else if (g.instanceOf('bpmn:Escalation')) {
        isUsed = referencing.any(
          (r) =>
              r.instanceOf('bpmn:EscalationEventDefinition') &&
              (r.get('escalationRef') as ModdleElement?)?.get('id') == gid,
        );
      } else if (g.instanceOf('bpmn:Message')) {
        isUsed = referencing.any(
          (r) =>
              (r.instanceOf('bpmn:MessageEventDefinition') ||
                  r.instanceOf('bpmn:MessageFlow') ||
                  r.instanceOf('bpmn:ReceiveTask') ||
                  r.instanceOf('bpmn:SendTask')) &&
              (r.get('messageRef') as ModdleElement?)?.get('id') == gid,
        );
      } else if (g.instanceOf('bpmn:Signal')) {
        isUsed = referencing.any(
          (r) =>
              r.instanceOf('bpmn:SignalEventDefinition') &&
              (r.get('signalRef') as ModdleElement?)?.get('id') == gid,
        );
      }

      if (!isUsed) {
        reporter.report(gid, 'Element is unused');
      }

      final sameNameCount = rootGlobals
          .where((o) => o.instanceOf(g.moddleType) && o.get('name') == name)
          .length;
      if (sameNameCount != 1) {
        reporter.report(gid, 'Element name is not unique', property: 'name');
      }
    }
  }
}

// 8. label-required
final class _LabelRequiredRule extends BpmnLintRule {
  const _LabelRequiredRule();

  @override
  String get id => 'label-required';
  @override
  BpmnLintCategory get category => BpmnLintCategory.organizational;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (node.instanceOf('bpmn:ParallelGateway') ||
        node.instanceOf('bpmn:EventBasedGateway')) {
      return;
    }

    if (node.instanceOf('bpmn:Gateway') &&
        _elemList(node, 'outgoing').length <= 1) {
      return;
    }

    if (node.instanceOf('bpmn:SubProcess')) {
      return;
    }

    if (node.instanceOf('bpmn:SequenceFlow') && !_hasCondition(node)) {
      return;
    }

    if (node.instanceOf('bpmn:FlowNode') ||
        node.instanceOf('bpmn:SequenceFlow') ||
        node.instanceOf('bpmn:Participant') ||
        node.instanceOf('bpmn:Lane')) {
      final name = (node.get('name') as String? ?? '').trim();
      if (name.isEmpty) {
        reporter.report(
          node.get('id') as String?,
          'Element is missing label/name',
          property: 'name',
          suggestedResolution: 'Give the element a descriptive name.',
        );
      }
    }
  }
}

// 9. link-event
final class _LinkEventRule extends BpmnLintRule {
  const _LinkEventRule();

  @override
  String get id => 'link-event';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:FlowElementsContainer')) return;

    final links = _elemList(node, 'flowElements').where(_isLinkEvent).toList();
    for (final link in links) {
      final ln = _linkName(link);
      if (ln == null || ln.isEmpty) {
        reporter.report(
          link.get('id') as String?,
          'Link event is missing link name',
        );
      }
    }

    final grouped = <String, List<ModdleElement>>{};
    for (final l in links) {
      final ln = _linkName(l);
      if (ln == null || ln.isEmpty) continue;
      grouped.putIfAbsent(ln, () => <ModdleElement>[]).add(l);
    }

    for (final entry in grouped.entries) {
      final name = entry.key;
      final events = entry.value;
      if (events.length == 1) {
        final ev = events.first;
        final kind = ev.instanceOf('bpmn:ThrowEvent') ? 'catch' : 'throw';
        reporter.report(
          ev.get('id') as String?,
          'Link $kind event with link name <$name> missing in scope',
        );
        continue;
      }

      final catches = events
          .where((e) => e.instanceOf('bpmn:CatchEvent'))
          .toList();
      if (catches.length > 1) {
        for (final ev in catches) {
          reporter.report(
            ev.get('id') as String?,
            'Duplicate link catch event with link name <$name> in scope',
          );
        }
      } else if (catches.isEmpty) {
        for (final ev in events) {
          reporter.report(
            ev.get('id') as String?,
            'Link catch event with link name <$name> missing in scope',
          );
        }
      }
    }
  }
}

// 10. no-bpmndi
final class _NoBpmndiRule extends BpmnLintRule {
  const _NoBpmndiRule();

  @override
  String get id => 'no-bpmndi';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  static void _collectVisual(ModdleElement container, List<ModdleElement> out) {
    for (final fe in _elemList(container, 'flowElements')) {
      out.add(fe);
      if (fe.hasProperty('flowElements') ||
          fe.hasProperty('artifacts') ||
          fe.hasProperty('laneSets')) {
        _collectVisual(fe, out);
      }
    }
    out.addAll(_elemList(container, 'participants'));
    out.addAll(_elemList(container, 'artifacts'));
    out.addAll(_elemList(container, 'messageFlows'));

    ModdleElement? laneSet;
    final laneSets = _elemList(container, 'laneSets');
    if (laneSets.isNotEmpty) {
      laneSet = laneSets.first;
    } else if (container.hasProperty('childLaneSet')) {
      laneSet = container.get('childLaneSet') as ModdleElement?;
    }
    if (laneSet != null) {
      for (final lane in _elemList(laneSet, 'lanes')) {
        out.add(lane);
        if (lane.get('childLaneSet') != null) {
          _collectVisual(lane, out);
        }
      }
    }
  }

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Definitions')) return;

    final allElements = <ModdleElement>[];
    for (final r in _elemList(node, 'rootElements')) {
      _collectVisual(r, allElements);
    }

    for (final el in allElements) {
      if (el.moddleType == 'bpmn:DataObject') continue;
      final id = el.get('id') as String?;
      if (id == null || !ctx.diByElementId.containsKey(id)) {
        reporter.report(
          id,
          'Element is missing bpmndi',
          elementType: el.moddleType,
        );
      }
    }
  }
}

// 11 & 18. Discouraged element type rule
final class _DiscouragedTypeRule extends BpmnLintRule {
  const _DiscouragedTypeRule({
    required this.id,
    required this.type,
    required this.category,
    required this.defaultSeverity,
    required this.suggestion,
  });

  @override
  final String id;
  final String type;
  @override
  final BpmnLintCategory category;
  @override
  final BpmnLintSeverity defaultSeverity;
  final String suggestion;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (node.instanceOf(type)) {
      reporter.report(
        node.get('id') as String?,
        'Element type <$type> is discouraged',
        suggestedResolution: suggestion,
      );
    }
  }
}

// 12. no-disconnected
final class _NoDisconnectedRule extends BpmnLintRule {
  const _NoDisconnectedRule();

  @override
  String get id => 'no-disconnected';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  static bool _isCompensationBoundary(ModdleElement node) {
    if (!node.instanceOf('bpmn:BoundaryEvent')) return false;
    final defs = _elemList(node, 'eventDefinitions');
    return defs.length == 1 &&
        defs.first.instanceOf('bpmn:CompensateEventDefinition');
  }

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if ((!node.instanceOf('bpmn:Task') &&
            !node.instanceOf('bpmn:Gateway') &&
            !node.instanceOf('bpmn:SubProcess') &&
            !node.instanceOf('bpmn:Event')) ||
        node.get('triggeredByEvent') == true) {
      return;
    }

    if (_isCompensationBoundary(node) ||
        node.get('isForCompensation') == true) {
      return;
    }

    if (node.moddleParent?.instanceOf('bpmn:AdHocSubProcess') == true) {
      return;
    }

    if (_elemList(node, 'incoming').isEmpty &&
        _elemList(node, 'outgoing').isEmpty) {
      reporter.report(
        node.get('id') as String?,
        'Element is not connected',
        suggestedResolution:
            'Connect the element with SequenceFlows or remove it.',
      );
    }
  }
}

// 13. no-duplicate-sequence-flows
final class _DuplicateFlowTracker {
  final Map<String, ModdleElement> keyed = <String, ModdleElement>{};
  final Set<String> outgoingReported = <String>{};
  final Set<String> incomingReported = <String>{};
}

final class _NoDuplicateSequenceFlowsRule extends _BuiltInBpmnLintRule {
  const _NoDuplicateSequenceFlowsRule();

  @override
  String get id => 'no-duplicate-sequence-flows';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:SequenceFlow')) return;
    final tracker = ctx.ruleState.putIfAbsent(
      id,
      () => _DuplicateFlowTracker(),
    ) as _DuplicateFlowTracker;

    final condExpr = node.get('conditionExpression') as ModdleElement?;
    final condition = (condExpr?.get('body') as String?) ?? '';
    final src = node.get('sourceRef') as ModdleElement?;
    final tgt = node.get('targetRef') as ModdleElement?;
    final flowId = node.get('id') as String?;
    final sourceId = (src?.get('id') as String?) ?? flowId ?? '';
    final targetId = (tgt?.get('id') as String?) ?? flowId ?? '';
    final key = '$sourceId#$targetId#$condition';

    if (tracker.keyed.containsKey(key)) {
      reporter.report(flowId, 'SequenceFlow is a duplicate');
      if (sourceId.isNotEmpty && tracker.outgoingReported.add(sourceId)) {
        reporter.report(sourceId, 'Duplicate outgoing sequence flows');
      }
      if (targetId.isNotEmpty && tracker.incomingReported.add(targetId)) {
        reporter.report(targetId, 'Duplicate incoming sequence flows');
      }
    } else {
      tracker.keyed[key] = node;
    }
  }
}

// 14. no-gateway-join-fork
final class _NoGatewayJoinForkRule extends BpmnLintRule {
  const _NoGatewayJoinForkRule();

  @override
  String get id => 'no-gateway-join-fork';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Gateway')) return;
    if (_elemList(node, 'incoming').length > 1 &&
        _elemList(node, 'outgoing').length > 1) {
      reporter.report(
        node.get('id') as String?,
        'Gateway forks and joins',
        suggestedResolution:
            'Split joining and forking into two separate gateways.',
      );
    }
  }
}

// 15. no-implicit-split
final class _NoImplicitSplitRule extends BpmnLintRule {
  const _NoImplicitSplitRule();

  @override
  String get id => 'no-implicit-split';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Activity') && !node.instanceOf('bpmn:Event')) {
      return;
    }
    final unconditional = _elemList(
      node,
      'outgoing',
    ).where((f) => !_hasCondition(f) && !_isDefaultFlow(node, f)).length;
    if (unconditional > 1) {
      reporter.report(
        node.get('id') as String?,
        'Flow splits implicitly',
        suggestedResolution: 'Use a ParallelGateway to split flow explicitly.',
      );
    }
  }
}

// 16. no-implicit-end
final class _NoImplicitEndRule extends BpmnLintRule {
  const _NoImplicitEndRule();

  @override
  String get id => 'no-implicit-end';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  static bool _isCompensationEvent(ModdleElement node) {
    final defs = _elemList(node, 'eventDefinitions');
    return defs.isNotEmpty &&
        defs.every((d) => d.instanceOf('bpmn:CompensateEventDefinition'));
  }

  static bool _hasCompensationActivity(ModdleElement node) {
    final parent = _findParent(node, 'bpmn:Process');
    if (parent == null) return false;
    final nodeId = node.get('id');
    return _elemList(parent, 'artifacts').any((el) {
      if (!el.instanceOf('bpmn:Association')) return false;
      final source = el.get('sourceRef') as ModdleElement?;
      return source?.get('id') == nodeId;
    });
  }

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Event') &&
        !node.instanceOf('bpmn:Activity') &&
        !node.instanceOf('bpmn:Gateway')) {
      return;
    }

    if (node.instanceOf('bpmn:SubProcess') &&
        node.get('triggeredByEvent') == true) {
      return;
    }
    if (node.instanceOf('bpmn:IntermediateThrowEvent') && _isLinkEvent(node)) {
      return;
    }
    if (node.moddleParent?.instanceOf('bpmn:AdHocSubProcess') == true) {
      return;
    }
    if (node.instanceOf('bpmn:EndEvent')) return;
    if (node.instanceOf('bpmn:BoundaryEvent') &&
        _isCompensationEvent(node) &&
        _hasCompensationActivity(node)) {
      return;
    }
    if (node.instanceOf('bpmn:Activity') &&
        node.get('isForCompensation') == true) {
      return;
    }

    if (_elemList(node, 'outgoing').isEmpty) {
      reporter.report(node.get('id') as String?, 'Element is an implicit end');
    }
  }
}

// 17. no-implicit-start
final class _NoImplicitStartRule extends BpmnLintRule {
  const _NoImplicitStartRule();

  @override
  String get id => 'no-implicit-start';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Event') &&
        !node.instanceOf('bpmn:Activity') &&
        !node.instanceOf('bpmn:Gateway')) {
      return;
    }

    if (node.instanceOf('bpmn:Activity') &&
        node.get('isForCompensation') == true) {
      return;
    }
    if (node.moddleParent?.instanceOf('bpmn:AdHocSubProcess') == true) {
      return;
    }
    if (node.instanceOf('bpmn:SubProcess') &&
        node.get('triggeredByEvent') == true) {
      return;
    }
    if (node.instanceOf('bpmn:IntermediateCatchEvent') && _isLinkEvent(node)) {
      return;
    }
    if (node.instanceOf('bpmn:StartEvent') ||
        node.instanceOf('bpmn:BoundaryEvent')) {
      return;
    }

    if (_elemList(node, 'incoming').isEmpty) {
      reporter.report(
        node.get('id') as String?,
        'Element is an implicit start',
      );
    }
  }
}

// 19. no-multi-instance-termination
final class _NoMultiInstanceTerminationRule extends BpmnLintRule {
  const _NoMultiInstanceTerminationRule();

  @override
  String get id => 'no-multi-instance-termination';
  @override
  BpmnLintCategory get category => BpmnLintCategory.engine;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:EndEvent')) return;
    final parent = node.moddleParent;
    if (parent == null || !parent.instanceOf('bpmn:SubProcess')) return;
    final loop = parent.get('loopCharacteristics') as ModdleElement?;
    if (loop == null ||
        !loop.instanceOf('bpmn:MultiInstanceLoopCharacteristics')) {
      return;
    }
    final defs = <ModdleElement>[
      ..._elemList(node, 'eventDefinitions'),
      ..._elemList(node, 'eventDefinitionRef'),
    ];
    if (defs.any((d) => d.instanceOf('bpmn:TerminateEventDefinition'))) {
      reporter.report(
        node.get('id') as String?,
        'Termination affects only this multi-instance iteration; other iterations are not canceled.',
      );
    }
  }
}

// 20. no-overlapping-elements
typedef _BoundsBox = ({
  ModdleElement el,
  double left,
  double top,
  double right,
  double bottom,
});

final class _NoOverlappingElementsRule extends BpmnLintRule {
  const _NoOverlappingElementsRule();

  @override
  String get id => 'no-overlapping-elements';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  static _BoundsBox? _boundsOf(ModdleElement el, BpmnLintContext ctx) {
    final di = ctx.diByElement[el];
    final b = di?.get('bounds') as ModdleElement?;
    if (b == null) return null;
    final x = (b.get('x') as num?)?.toDouble();
    final y = (b.get('y') as num?)?.toDouble();
    final w = (b.get('width') as num?)?.toDouble();
    final h = (b.get('height') as num?)?.toDouble();
    if (x == null || y == null || w == null || h == null) return null;
    if (x.isNaN || y.isNaN || w.isNaN || h.isNaN) return null;
    return (el: el, left: x, top: y, right: x + w, bottom: y + h);
  }

  static void _checkArray(
    List<ModdleElement> elements,
    Set<ModdleElement> overlaps,
    BpmnLintContext ctx,
  ) {
    final shapes = <_BoundsBox>[];
    for (final e in elements) {
      final box = _boundsOf(e, ctx);
      if (box != null) shapes.add(box);
    }
    shapes.sort((a, b) => a.left.compareTo(b.left));

    final colliding = <ModdleElement>{};
    for (var i = 0; i < shapes.length; i++) {
      final s = shapes[i];
      for (var j = i + 1; j < shapes.length && shapes[j].left <= s.right; j++) {
        final o = shapes[j];
        final hitX = s.right >= o.left && o.right >= s.left;
        final hitY = s.bottom >= o.top && o.bottom >= s.top;
        if (!hitX || !hitY) continue;
        if (identical(s.el.get('attachedToRef'), o.el) ||
            identical(o.el.get('attachedToRef'), s.el)) {
          continue;
        }
        colliding.add(s.el);
        colliding.add(o.el);
      }
    }
    for (final e in elements) {
      if (colliding.contains(e)) overlaps.add(e);
    }
  }

  static void _checkProcess(
    ModdleElement processOrSub,
    Set<ModdleElement> overlaps,
    Set<ModdleElement> outside,
    BpmnLintContext ctx,
    _BoundsBox? parentBox,
  ) {
    final flowElements = _elemList(processOrSub, 'flowElements');
    final withDi = flowElements.where(ctx.diByElement.containsKey).toList();
    _checkArray(withDi, overlaps, ctx);

    if (parentBox != null) {
      for (final e in withDi) {
        if (e.instanceOf('bpmn:DataStoreReference')) continue;
        final b = _boundsOf(e, ctx);
        if (b == null) continue;
        final inside =
            b.left >= parentBox.left &&
            b.top >= parentBox.top &&
            b.right <= parentBox.right &&
            b.bottom <= parentBox.bottom;
        if (!inside) outside.add(e);
      }
    }

    for (final fe in flowElements) {
      if (fe.instanceOf('bpmn:SubProcess')) {
        final subDi = ctx.diByElement[fe];
        final subParent = subDi?.get('isExpanded') == true
            ? _boundsOf(fe, ctx)
            : null;
        _checkProcess(fe, overlaps, outside, ctx, subParent);
      }
    }
  }

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Definitions')) return;

    final overlaps = <ModdleElement>{};
    final outside = <ModdleElement>{};
    final processParentMap = <ModdleElement, _BoundsBox?>{};

    for (final r in _elemList(node, 'rootElements')) {
      if (r.instanceOf('bpmn:Collaboration')) {
        final participants = _elemList(r, 'participants');
        _checkArray(participants, overlaps, ctx);
        for (final p in participants) {
          final proc = p.get('processRef') as ModdleElement?;
          if (proc != null) {
            processParentMap[proc] = _boundsOf(p, ctx);
          }
        }
      }
    }

    for (final r in _elemList(node, 'rootElements')) {
      if (r.instanceOf('bpmn:Process')) {
        _checkProcess(r, overlaps, outside, ctx, processParentMap[r]);
      }
    }

    for (final e in overlaps) {
      reporter.report(
        e.get('id') as String?,
        'Element overlaps with other element',
      );
    }
    for (final e in outside) {
      reporter.report(
        e.get('id') as String?,
        'Element is outside of parent boundary',
      );
    }
  }
}

// 21. single-blank-start-event
final class _SingleBlankStartEventRule extends BpmnLintRule {
  const _SingleBlankStartEventRule();

  @override
  String get id => 'single-blank-start-event';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:FlowElementsContainer')) return;
    final blankStarts = _elemList(node, 'flowElements').where((fe) {
      return fe.instanceOf('bpmn:StartEvent') &&
          _elemList(fe, 'eventDefinitions').isEmpty;
    }).length;
    if (blankStarts > 1) {
      final kind = node.instanceOf('bpmn:SubProcess')
          ? 'Sub process'
          : 'Process';
      reporter.report(
        node.get('id') as String?,
        '$kind has multiple blank start events',
      );
    }
  }
}

// 22. single-event-definition
final class _SingleEventDefinitionRule extends BpmnLintRule {
  const _SingleEventDefinitionRule();

  @override
  String get id => 'single-event-definition';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Event')) return;
    if (_elemList(node, 'eventDefinitions').length > 1) {
      reporter.report(
        node.get('id') as String?,
        'Event has multiple event definitions',
        property: 'eventDefinitions',
      );
    }
  }
}

// 23. start-event-required
final class _StartEventRequiredRule extends BpmnLintRule {
  const _StartEventRequiredRule();

  @override
  String get id => 'start-event-required';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if ((!node.instanceOf('bpmn:Process') &&
            !node.instanceOf('bpmn:SubProcess')) ||
        node.instanceOf('bpmn:AdHocSubProcess')) {
      return;
    }
    final hasStart = _elemList(
      node,
      'flowElements',
    ).any((fe) => fe.instanceOf('bpmn:StartEvent'));
    if (!hasStart) {
      final kind = node.instanceOf('bpmn:SubProcess')
          ? 'Sub process'
          : 'Process';
      reporter.report(
        node.get('id') as String?,
        '$kind is missing start event',
      );
    }
  }
}

// 24. sub-process-blank-start-event
final class _SubProcessBlankStartEventRule extends BpmnLintRule {
  const _SubProcessBlankStartEventRule();

  @override
  String get id => 'sub-process-blank-start-event';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.error;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:SubProcess') ||
        node.get('triggeredByEvent') == true) {
      return;
    }
    for (final fe in _elemList(node, 'flowElements')) {
      if (!fe.instanceOf('bpmn:StartEvent')) continue;
      if (_elemList(fe, 'eventDefinitions').isNotEmpty) {
        reporter.report(
          fe.get('id') as String?,
          'Start event must be blank',
          property: 'eventDefinitions',
        );
      }
    }
  }
}

// 25. superfluous-gateway
final class _SuperfluousGatewayRule extends BpmnLintRule {
  const _SuperfluousGatewayRule();

  @override
  String get id => 'superfluous-gateway';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Gateway')) return;
    if (_elemList(node, 'incoming').length == 1 &&
        _elemList(node, 'outgoing').length == 1) {
      reporter.report(
        node.get('id') as String?,
        'Gateway is superfluous. It only has one source and target.',
      );
    }
  }
}

// 26. superfluous-label
final class _SuperfluousLabelRule extends BpmnLintRule {
  const _SuperfluousLabelRule();

  @override
  String get id => 'superfluous-label';
  @override
  BpmnLintCategory get category => BpmnLintCategory.organizational;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:SequenceFlow')) return;
    final name = (node.get('name') as String? ?? '').trim();
    if (name.isEmpty) return;

    final src = node.get('sourceRef') as ModdleElement?;
    final isDefault = src != null && identical(src.get('default'), node);
    final isDecisionFork =
        src != null &&
        (src.instanceOf('bpmn:ExclusiveGateway') ||
            src.instanceOf('bpmn:InclusiveGateway')) &&
        _elemList(src, 'outgoing').length > 1;

    if (_hasCondition(node) || isDefault || isDecisionFork) return;

    reporter.report(
      node.get('id') as String?,
      'Sequence flow has superfluous label',
      property: 'name',
    );
  }
}

// 27. superfluous-termination
final class _SuperfluousTerminationRule extends BpmnLintRule {
  const _SuperfluousTerminationRule();

  @override
  String get id => 'superfluous-termination';
  @override
  BpmnLintCategory get category => BpmnLintCategory.modeling;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  static bool _isTerminateEnd(ModdleElement el) =>
      el.instanceOf('bpmn:EndEvent') &&
      _elemList(
        el,
        'eventDefinitions',
      ).any((d) => d.instanceOf('bpmn:TerminateEventDefinition'));

  static bool _isInterruptingEventSub(ModdleElement el) =>
      el.instanceOf('bpmn:SubProcess') &&
      el.get('triggeredByEvent') == true &&
      _elemList(el, 'flowElements').any(
        (c) =>
            c.instanceOf('bpmn:StartEvent') && c.get('isInterrupting') == true,
      );

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmn:Process') &&
        !node.instanceOf('bpmn:SubProcess')) {
      return;
    }
    final ends = _elemList(node, 'flowElements')
        .where(
          (fe) =>
              fe.instanceOf('bpmn:FlowNode') &&
              _elemList(fe, 'outgoing').isEmpty,
        )
        .toList();
    final terminateEnds = ends.where(_isTerminateEnd).toList();
    if (terminateEnds.length != 1) return;

    final superfluous = ends.every(
      (e) => _isInterruptingEventSub(e) || _isTerminateEnd(e),
    );
    if (superfluous) {
      for (final te in terminateEnds) {
        reporter.report(te.get('id') as String?, 'Termination is superfluous.');
      }
    }
  }
}

// Optional rule: conditional-event (off by default unless enabled in config)
final class _ConditionalEventRule extends _BuiltInBpmnLintRule {
  const _ConditionalEventRule();

  @override
  String get id => 'conditional-event';
  @override
  BpmnLintCategory get category => BpmnLintCategory.structural;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!_isInExecutableProcess(node)) return;
    if (!node.instanceOf('bpmn:Event')) return;
    for (final def in _elemList(node, 'eventDefinitions')) {
      if (def.instanceOf('bpmn:ConditionalEventDefinition')) {
        final cond = def.get('condition') as ModdleElement?;
        final body = (cond?.get('body') as String? ?? '').trim();
        if (cond == null || body.isEmpty) {
          reporter.report(
            node.get('id') as String?,
            'Conditional event is missing a condition',
            property: 'condition',
          );
        }
      }
    }
  }
}

// Optional rule: standard-size (off by default unless enabled in config)
final class _StandardSizeRule extends _BuiltInBpmnLintRule {
  const _StandardSizeRule();

  static const Map<String, ({double? width, double? height})> _defaultSizes =
      <String, ({double? width, double? height})>{
        'bpmn:Task': (width: 100, height: 80),
        'bpmn:CallActivity': (width: 100, height: 80),
        'bpmn:SubProcess': (width: 100, height: 80),
        'bpmn:Gateway': (width: 50, height: 50),
        'bpmn:Event': (width: 36, height: 36),
        'bpmn:DataObjectReference': (width: 36, height: 50),
        'bpmn:DataStoreReference': (width: 50, height: 50),
        'bpmn:Participant': (width: 60, height: 60),
      };

  static const List<String> _checkedTypes = <String>[
    'bpmn:SubProcess',
    'bpmn:CallActivity',
    'bpmn:Task',
    'bpmn:Gateway',
    'bpmn:Event',
    'bpmn:DataObjectReference',
    'bpmn:DataStoreReference',
  ];

  @override
  String get id => 'standard-size';
  @override
  BpmnLintCategory get category => BpmnLintCategory.organizational;
  @override
  BpmnLintSeverity get defaultSeverity => BpmnLintSeverity.warning;

  static ({bool present, ({double? width, double? height})? size})
  _resolveConfigured(Map<String, Object?>? custom, String key) {
    if (custom == null || !custom.containsKey(key)) {
      return (present: false, size: _defaultSizes[key]);
    }
    final raw = custom[key];
    if (raw is! Map) {
      return (present: true, size: null);
    }
    return (
      present: true,
      size: (
        width: (raw['width'] as num?)?.toDouble(),
        height: (raw['height'] as num?)?.toDouble(),
      ),
    );
  }

  @override
  void enter(
    ModdleElement node,
    BpmnLintReporter reporter,
    BpmnLintContext ctx,
  ) {
    if (!node.instanceOf('bpmndi:BPMNShape')) return;

    final element = node.get('bpmnElement');
    final bounds = node.get('bounds');
    if (element is! ModdleElement ||
        bounds is! ModdleElement ||
        !bounds.instanceOf('dc:Bounds')) {
      return;
    }

    final width = (bounds.get('width') as num?)?.toDouble();
    final height = (bounds.get('height') as num?)?.toDouble();
    if (width == null || height == null) return;

    final rawOpts = ctx.optionsFor(id);
    final customSizes = rawOpts is Map ? rawOpts.cast<String, Object?>() : null;

    double? expectedWidth;
    double? expectedHeight;

    if (element.instanceOf('bpmn:Participant')) {
      if (element.get('processRef') != null) return;
      final resolved = _resolveConfigured(customSizes, 'bpmn:Participant');
      final size = resolved.size;
      if (size == null) return;
      final isHorizVal = node.get('isHorizontal');
      final horizontal = isHorizVal == null || isHorizVal == true;
      if (horizontal) {
        expectedHeight = size.height;
      } else {
        expectedWidth = size.width;
      }
    } else if (element.instanceOf('bpmn:Lane')) {
      return;
    } else if (element.instanceOf('bpmn:SubProcess') &&
        node.get('isExpanded') == true) {
      return;
    } else {
      String? matched;
      for (final type in _checkedTypes) {
        if (element.instanceOf(type)) {
          matched = type;
          break;
        }
      }
      if (matched == null) return;
      final resolved = _resolveConfigured(customSizes, matched);
      final size = resolved.size;
      if (size == null) return;
      expectedWidth = size.width;
      expectedHeight = size.height;
    }

    final widthMismatch = expectedWidth != null && width != expectedWidth;
    final heightMismatch = expectedHeight != null && height != expectedHeight;
    if (!widthMismatch && !heightMismatch) return;

    final String message;
    if (expectedHeight == null) {
      message =
          'Element has a non-standard width; expected width of ${expectedWidth!.round()}';
    } else if (expectedWidth == null) {
      message =
          'Element has a non-standard height; expected height of ${expectedHeight.round()}';
    } else {
      message =
          'Element has a non-standard size; expected ${expectedWidth.round()}x${expectedHeight.round()}';
    }

    reporter.report(element.get('id') as String?, message, property: 'bounds');
  }
}
