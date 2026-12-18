import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'model_util.dart';

/// Returns `true` if [element] represents an expanded container (SubProcess,
/// Participant with `processRef`, or Collaboration/Process root), matching
/// `bpmn-js/lib/util/DiUtil.js`.
bool isExpanded(Object? element, [ModdleElement? di]) {
  if (element is DiagramElement &&
      element is! DiagramRoot &&
      element is DiagramShape &&
      (isBpmn(element, 'bpmn:SubProcess') ||
          isBpmn(element, 'bpmn:SubChoreography'))) {
    final resolvedDi = di ?? getDi(element);
    if (resolvedDi != null && resolvedDi.hasProperty('isExpanded')) {
      return resolvedDi.get('isExpanded') == true;
    }
    return !element.collapsed;
  }

  final bo = getBusinessObject(element);
  final resolvedDi = di ?? getDi(element);

  if (bo == null) return false;

  if (bo.instanceOf('bpmn:Event')) return false;
  if (bo.instanceOf('bpmn:CallActivity')) return false;

  if (bo.instanceOf('bpmn:SubProcess') ||
      bo.instanceOf('bpmn:SubChoreography')) {
    if (resolvedDi != null && resolvedDi.instanceOf('bpmndi:BPMNPlane')) {
      return true;
    }
    if (bo.get('triggeredByEvent') == true) {
      return resolvedDi?.get('isExpanded') == true;
    }
    return resolvedDi?.get('isExpanded') == true;
  }

  if (bo.instanceOf('bpmn:Participant')) {
    return bo.get('processRef') != null;
  }

  return true;
}

/// Returns `true` if a Participant or Lane is oriented horizontally.
bool isHorizontal(Object? element, [ModdleElement? di]) {
  final resolvedDi = di ?? getDi(element);
  if (resolvedDi == null) return true;
  final val = resolvedDi.get('isHorizontal');
  return val == null ? true : val == true;
}

/// Returns `true` if [element] is an Event Sub-Process (`triggeredByEvent`).
bool isEventSubProcess(Object? element) {
  final bo = getBusinessObject(element);
  return bo != null &&
      bo.instanceOf('bpmn:SubProcess') &&
      bo.get('triggeredByEvent') == true;
}

/// Returns `true` if an event (StartEvent or BoundaryEvent) is interrupting.
bool isInterrupting(Object? element) {
  final bo = getBusinessObject(element);
  if (bo == null) return true;
  if (bo.instanceOf('bpmn:BoundaryEvent')) {
    return bo.get('cancelActivity') != false;
  }
  if (bo.instanceOf('bpmn:StartEvent')) {
    return bo.get('isInterrupting') != false;
  }
  return true;
}

/// Returns the first event definition on [element], or one matching
/// [eventDefType] if specified.
ModdleElement? getEventDefinition(Object? element, [String? eventDefType]) {
  final bo = getBusinessObject(element);
  if (bo == null) return null;
  final defs = bo.get('eventDefinitions');
  if (defs is! List<Object?>) return null;
  for (final item in defs) {
    if (item is ModdleElement) {
      if (eventDefType == null || item.instanceOf(eventDefType)) {
        return item;
      }
    }
  }
  return null;
}

/// Returns `true` if [element] has an event definition of [eventDefType].
bool hasEventDefinition(Object? element, String eventDefType) =>
    getEventDefinition(element, eventDefType) != null;

/// Resolves fill color from `color:background-color` or legacy `bioc:fill`.
String? getFillColor(Object? element, [String? defaultColor]) {
  final di = getDi(element);
  if (di == null) return defaultColor;
  final color = di.get('color:background-color') as String?;
  if (color != null && color.isNotEmpty) return color;
  final bioc = di.get('bioc:fill') as String?;
  if (bioc != null && bioc.isNotEmpty) return bioc;
  return defaultColor;
}

/// Resolves stroke color from `color:border-color` or legacy `bioc:stroke`.
String? getStrokeColor(Object? element, [String? defaultColor]) {
  final di = getDi(element);
  if (di == null) return defaultColor;
  final color = di.get('color:border-color') as String?;
  if (color != null && color.isNotEmpty) return color;
  final bioc = di.get('bioc:stroke') as String?;
  if (bioc != null && bioc.isNotEmpty) return bioc;
  return defaultColor;
}

/// Resolves label color from `bpmndi:BPMNLabel.color`.
String? getLabelColor(Object? element, [String? defaultColor]) {
  final di = getDi(element);
  if (di == null) return defaultColor;
  final label = di.get('label');
  if (label is ModdleElement) {
    final color = label.get('color:color') as String?;
    if (color != null && color.isNotEmpty) return color;
  }
  return defaultColor;
}
