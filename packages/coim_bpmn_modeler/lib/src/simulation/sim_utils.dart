import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'scope_traits.dart';

/// Event descriptor used for subscribing and matching inside [BpmnTokenSimulator],
/// matching upstream `EventsUtil.js` and `Simulator.getEvent`.
class SimulatorEvent {
  const SimulatorEvent({
    required this.type,
    this.element,
    this.interrupting = false,
    this.boundary = false,
    this.hasIref = false,
    this.iref,
    this.name,
    this.hasRef = false,
    this.ref,
    this.persistent = false,
    this.traits,
  });

  final String type;
  final DiagramElement? element;
  final bool interrupting;
  final bool boundary;
  final bool hasIref;
  final String? iref;
  final String? name;
  final bool hasRef;
  final Object? ref;
  final bool persistent;
  final int? traits;

  SimulatorEvent copyWith({
    String? type,
    DiagramElement? element,
    bool? interrupting,
    bool? boundary,
    bool? hasIref,
    String? iref,
    String? name,
    bool? hasRef,
    Object? ref,
    bool? persistent,
    int? traits,
  }) {
    return SimulatorEvent(
      type: type ?? this.type,
      element: element ?? this.element,
      interrupting: interrupting ?? this.interrupting,
      boundary: boundary ?? this.boundary,
      hasIref: hasIref ?? this.hasIref,
      iref: iref ?? this.iref,
      name: name ?? this.name,
      hasRef: hasRef ?? this.hasRef,
      ref: ref ?? this.ref,
      persistent: persistent ?? this.persistent,
      traits: traits ?? this.traits,
    );
  }
}

/// Port of `bpmn-js-token-simulation/lib/simulator/util/EventsUtil.js`.
bool simEventsMatch(SimulatorEvent a, SimulatorEvent b) {
  if (a.type != b.type) return false;
  if (a.name != null && a.name != b.name) return false;
  if (a.hasIref && a.iref != b.iref) return false;

  final catchAllMatch =
      b.ref == null && (b.type == 'error' || b.type == 'escalation');
  return catchAllMatch || simRefsMatch(a, b);
}

bool simRefsMatch(SimulatorEvent a, SimulatorEvent b) {
  if (!a.hasRef) return true;
  if (identical(a.ref, b.ref)) return true;
  if (a.ref is ModdleElement && b.ref is ModdleElement) {
    final aId = (a.ref as ModdleElement).get('id');
    final bId = (b.ref as ModdleElement).get('id');
    return a.ref == b.ref || (aId != null && aId == bId);
  }
  return a.ref == b.ref;
}

/// Pure-Dart helpers mirroring `bpmn-js-token-simulation/lib/simulator/util/ModelUtil.js`.
List<DiagramConnection> simFilterSequenceFlows(
  Iterable<DiagramConnection> flows,
) => flows.where((f) => isBpmn(f, 'bpmn:SequenceFlow')).toList();

bool simIsMessageFlow(Object? element) => isBpmn(element, 'bpmn:MessageFlow');

bool simIsSequenceFlow(Object? element) => isBpmn(element, 'bpmn:SequenceFlow');

bool simIsLabel(Object? element) => element is DiagramLabel;

bool simIsCatchEvent(Object? element) =>
    (isBpmn(element, 'bpmn:CatchEvent') ||
        isBpmn(element, 'bpmn:ReceiveTask')) &&
    !simIsLabel(element);

bool simIsBoundaryEvent(Object? element) =>
    isBpmn(element, 'bpmn:BoundaryEvent') && !simIsLabel(element);

bool simIsStartEvent(Object? element) =>
    isBpmn(element, 'bpmn:StartEvent') && !simIsLabel(element);

bool simIsEventSubProcess(Object? element) =>
    getBusinessObject(element)?.get('triggeredByEvent') == true;

bool simIsCompensationActivity(Object? element) =>
    isBpmn(element, 'bpmn:Activity') &&
    getBusinessObject(element)?.get('isForCompensation') == true;

bool simIsTypedEvent(Object? element, [String? eventDefinitionType]) {
  final defs = simGetEventDefinitions(element);
  if (defs.isEmpty) return false;
  if (eventDefinitionType == null) return true;
  return defs.any((d) => d.instanceOf(eventDefinitionType));
}

List<ModdleElement> simGetEventDefinitions(Object? element) {
  final raw = getBusinessObject(element)?.get('eventDefinitions');
  if (raw is List) {
    return raw.whereType<ModdleElement>().toList();
  }
  return const <ModdleElement>[];
}

ModdleElement? simGetEventDefinition(Object? element, String type) {
  for (final d in simGetEventDefinitions(element)) {
    if (d.instanceOf(type)) return d;
  }
  return null;
}

bool simIsLinkCatch(Object? element) =>
    simIsCatchEvent(element) &&
    simIsTypedEvent(element, 'bpmn:LinkEventDefinition');

bool simIsLinkThrow(Object? element) =>
    isBpmn(element, 'bpmn:IntermediateThrowEvent') &&
    simIsTypedEvent(element, 'bpmn:LinkEventDefinition');

bool simIsCompensationEvent(Object? element) =>
    simIsCatchEvent(element) &&
    simIsTypedEvent(element, 'bpmn:CompensateEventDefinition');

bool simIsNoneStartEvent(Object? element) =>
    simIsStartEvent(element) && !simIsTypedEvent(element);

bool simIsImplicitStartEvent(Object? element) {
  if (simIsLabel(element) || element is! DiagramShape) return false;
  if (!isAnyBpmn(element, const <String>[
    'bpmn:Activity',
    'bpmn:IntermediateCatchEvent',
    'bpmn:IntermediateThrowEvent',
    'bpmn:Gateway',
    'bpmn:EndEvent',
  ])) {
    return false;
  }
  if (simIsLinkCatch(element)) return false;
  if (element.incoming.any(simIsSequenceFlow)) return false;
  if (simIsCompensationActivity(element)) return false;
  if (simIsEventSubProcess(element)) return false;
  return true;
}

bool simIsInterrupting(Object? element) {
  final bo = getBusinessObject(element);
  if (bo == null) return false;
  if (isBpmn(element, 'bpmn:StartEvent')) {
    return bo.get('isInterrupting') != false;
  }
  if (isBpmn(element, 'bpmn:BoundaryEvent')) {
    return bo.get('cancelActivity') != false;
  }
  return false;
}

bool simIsImplicitMessageCatch(DiagramElement element) {
  if (isBpmn(element, 'bpmn:ReceiveTask')) return true;
  if (element is DiagramShape) {
    return element.incoming.any(simIsMessageFlow);
  }
  return false;
}

bool simIsSpecialBoundaryEvent(DiagramElement element) {
  if (!simIsBoundaryEvent(element)) return false;
  final defs = simGetEventDefinitions(element);
  if (defs.isEmpty) return true;
  return defs.first.instanceOf('bpmn:ConditionalEventDefinition') ||
      defs.first.instanceOf('bpmn:TimerEventDefinition');
}

/// Resolves direct children of [element], including collapsed SubProcess planes
/// via [elementRegistry] (matching upstream `ModelUtil.getChildren`).
List<DiagramElement> simGetChildren(
  DiagramElement element,
  ElementRegistry elementRegistry,
) {
  if (element is DiagramContainer) {
    final container = element as DiagramContainer;
    if (container.children.isNotEmpty) {
      return container.children;
    }
  }
  final di = getDi(element);
  final diExpanded = di?.get('isExpanded') == true;
  if (isBpmn(element, 'bpmn:SubProcess') && !diExpanded) {
    final plane = elementRegistry.get(getPlaneIdFromShape(element));
    if (plane is DiagramContainer) {
      final container = plane as DiagramContainer;
      return container.children;
    }
  }
  return const <DiagramElement>[];
}

/// Computes the visual traits filter for subscription cleanup.
int simEffectiveSubscriptionTrait(SimulatorEvent event) =>
    event.traits ?? ScopeTraits.active;
