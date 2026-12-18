import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

/// Extracts the underlying semantic [ModdleElement] (`businessObject`) from a
/// [DiagramElement] or returns [element] if it is already a [ModdleElement].
ModdleElement? getBusinessObject(Object? element) {
  if (element is ModdleElement) return element;
  if (element is DiagramElement) {
    final bo = element.businessObject;
    return bo is ModdleElement ? bo : null;
  }
  return null;
}

/// Extracts the underlying DI [ModdleElement] (`bpmndi:BPMNShape`,
/// `bpmndi:BPMNEdge`, `bpmndi:BPMNPlane`, `bpmndi:BPMNLabel`) from [element].
ModdleElement? getDi(Object? element) {
  if (element is DiagramElement) {
    final d = element.di;
    return d is ModdleElement ? d : null;
  }
  return null;
}

/// Returns `true` if [element]'s business object is an instance of [type].
bool isBpmn(Object? element, String type) {
  final bo = getBusinessObject(element);
  return bo != null && bo.instanceOf(type);
}

/// Returns `true` if [element]'s business object is an instance of any type
/// in [types].
bool isAnyBpmn(Object? element, Iterable<String> types) {
  final bo = getBusinessObject(element);
  if (bo == null) return false;
  for (final t in types) {
    if (bo.instanceOf(t)) return true;
  }
  return false;
}

/// Walks up the graphical parent chain of [element] returning the first
/// ancestor matching [type], or `null`.
DiagramElement? getBpmnParentByType(DiagramElement? element, String type) {
  final firstParent = element?.parent;
  DiagramElement? current = firstParent is DiagramElement
      ? firstParent as DiagramElement
      : null;
  while (current != null) {
    if (isBpmn(current, type)) return current;
    final nextParent = current.parent;
    current = nextParent is DiagramElement
        ? nextParent as DiagramElement
        : null;
  }
  return null;
}

/// Formats a [ModdleElement] or [DiagramElement] for diagnostic messages.
String bpmnElementToString(Object? element) {
  final bo = getBusinessObject(element);
  if (bo == null) return '<null>';
  final id = bo.get('id');
  return '<${bo.moddleType}${id != null ? ' id="$id"' : ''}>';
}
