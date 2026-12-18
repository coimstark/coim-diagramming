import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'util/di_util.dart';
import 'util/element_size_util.dart';
import 'util/label_util.dart';

/// Read-only BPMN [DiagramElementFactory] wrapping already-parsed semantic
/// `ModdleElement`s and `bpmndi` DI objects into diagram graph elements
/// without allocating a semantic editing factory (`BpmnFactory`).
class BpmnViewerElementFactory extends DiagramElementFactory {
  BpmnViewerElementFactory();

  /// Creates a diagram shape from an existing BPMN semantic + DI pair.
  DiagramShape createImportedShape({
    String? id,
    required ModdleElement businessObject,
    required ModdleElement di,
    double? x,
    double? y,
    double? width,
    double? height,
    bool? collapsed,
    bool? isFrame,
    Map<String, Object?>? metadata,
  }) {
    final boId = businessObject.get('id') as String? ?? nextId('shape_');
    final defaultSize = getDefaultBpmnSize(businessObject, di);
    final isSubCollapsed =
        (businessObject.instanceOf('bpmn:SubProcess') ||
            businessObject.instanceOf('bpmn:SubChoreography')) &&
        !isExpanded(businessObject, di);
    return super.createShape(
      id: id ?? boId,
      type: businessObject.moddleType,
      x: x ?? 0,
      y: y ?? 0,
      width: width ?? defaultSize.width,
      height: height ?? defaultSize.height,
      collapsed: collapsed ?? isSubCollapsed,
      isFrame: isFrame ?? businessObject.instanceOf('bpmn:Group'),
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  /// Creates a diagram connection from an existing BPMN semantic + DI pair.
  DiagramConnection createImportedConnection({
    String? id,
    required ModdleElement businessObject,
    required ModdleElement di,
    DiagramElement? source,
    DiagramElement? target,
    List<DiagramPoint>? waypoints,
    Map<String, Object?>? metadata,
  }) {
    final boId = businessObject.get('id') as String? ?? nextId('flow_');
    return super.createConnection(
      id: id ?? boId,
      type: businessObject.moddleType,
      waypoints: waypoints,
      source: source,
      target: target,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  /// Creates a diagram label attached to [labelTarget] using an existing DI.
  DiagramLabel createImportedLabel({
    String? id,
    double x = 0,
    double y = 0,
    double width = defaultLabelWidth,
    double height = defaultLabelHeight,
    DiagramElement? labelTarget,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    return super.createLabel(
      id: id ?? (labelTarget != null ? '${labelTarget.id}_label' : null),
      type: 'label',
      x: x,
      y: y,
      width: width,
      height: height,
      labelTarget: labelTarget,
      businessObject: businessObject ?? labelTarget?.businessObject,
      di: di ?? labelTarget?.di,
      metadata: metadata,
    );
  }
}
