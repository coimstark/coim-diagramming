import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Maps BPMN element types to geometric boundary outlines for exact
/// connection endpoint cropping in `GeometricConnectionDocking`.
ShapeOutlineDescriptor resolveBpmnShapeOutline(DiagramElement element) {
  if (isBpmn(element, 'bpmn:Event') ||
      isBpmn(element, 'bpmn:ConversationNode')) {
    return const ShapeOutlineDescriptor.circle();
  }
  if (isBpmn(element, 'bpmn:Gateway')) {
    return const ShapeOutlineDescriptor.diamond();
  }
  if (isAnyBpmn(element, const <String>[
    'bpmn:Activity',
    'bpmn:ChoreographyActivity',
    'bpmn:Group',
  ])) {
    return const ShapeOutlineDescriptor.roundedRectangle(10);
  }
  return const ShapeOutlineDescriptor.rectangle();
}
