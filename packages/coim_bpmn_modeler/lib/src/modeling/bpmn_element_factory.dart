import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'bpmn_factory.dart';

/// BPMN-specific [BpmnViewerElementFactory] that creates graph elements paired
/// with newly allocated BPMN semantic `businessObject`s and `bpmndi` `di`
/// descriptors (matching `bpmn-js/lib/features/modeling/ElementFactory.js`).
class BpmnElementFactory extends BpmnViewerElementFactory {
  BpmnElementFactory(this.bpmnFactory);

  final BpmnFactory bpmnFactory;

  @override
  DiagramRoot createRoot({
    String? id,
    String type = 'bpmn:Process',
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    final bo = businessObject is ModdleElement
        ? businessObject
        : bpmnFactory.create<ModdleElement>(type);
    final boId = bo.get('id') as String? ?? nextId('root_');
    final resolvedDi = di is ModdleElement
        ? di
        : bpmnFactory.createDiPlane(bo, <String, Object?>{'id': '${boId}_di'});

    return super.createRoot(
      id: id ?? boId,
      type: bo.moddleType,
      businessObject: bo,
      di: resolvedDi,
      metadata: metadata,
    );
  }

  @override
  DiagramLabel createLabel({
    String? id,
    String type = 'label',
    double x = 0,
    double y = 0,
    double width = defaultLabelWidth,
    double height = defaultLabelHeight,
    DiagramElement? labelTarget,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    final targetDi = labelTarget?.di;
    final resolvedDi = di is ModdleElement
        ? di
        : (targetDi is ModdleElement ? targetDi : bpmnFactory.createDiLabel());
    return super.createLabel(
      id: id ?? (labelTarget != null ? '${labelTarget.id}_label' : null),
      type: 'label',
      x: x,
      y: y,
      width: width,
      height: height,
      labelTarget: labelTarget,
      businessObject: businessObject ?? labelTarget?.businessObject,
      di: resolvedDi,
      metadata: metadata,
    );
  }

  @override
  DiagramShape createShape({
    String? id,
    String type = 'shape',
    double x = 0,
    double y = 0,
    double width = 0,
    double height = 0,
    bool collapsed = false,
    bool isFrame = false,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    if (type.contains(':') || businessObject is ModdleElement) {
      return createBpmnShape(
        id: id,
        type: type.contains(':') ? type : null,
        businessObject: businessObject is ModdleElement ? businessObject : null,
        di: di is ModdleElement ? di : null,
        x: x,
        y: y,
        width: width > 0 ? width : null,
        height: height > 0 ? height : null,
        collapsed: collapsed ? true : null,
        isFrame: isFrame ? true : null,
        metadata: metadata,
      );
    }
    return super.createShape(
      id: id,
      type: type,
      x: x,
      y: y,
      width: width,
      height: height,
      collapsed: collapsed,
      isFrame: isFrame,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  @override
  DiagramConnection createConnection({
    String? id,
    String type = 'connection',
    List<DiagramPoint>? waypoints,
    DiagramElement? source,
    DiagramElement? target,
    Object? businessObject,
    Object? di,
    Map<String, Object?>? metadata,
  }) {
    if (type.contains(':') || businessObject is ModdleElement) {
      return createBpmnConnection(
        id: id,
        type: type.contains(':') ? type : null,
        businessObject: businessObject is ModdleElement ? businessObject : null,
        di: di is ModdleElement ? di : null,
        source: source,
        target: target,
        waypoints: waypoints,
        metadata: metadata,
      );
    }
    return super.createConnection(
      id: id,
      type: type,
      waypoints: waypoints,
      source: source,
      target: target,
      businessObject: businessObject,
      di: di,
      metadata: metadata,
    );
  }

  /// Creates a BPMN shape with automatic semantic + DI creation and defaults.
  DiagramShape createBpmnShape({
    String? id,
    String? type,
    ModdleElement? businessObject,
    ModdleElement? di,
    double? x,
    double? y,
    double? width,
    double? height,
    bool? isExpanded,
    bool? isHorizontal,
    bool? triggeredByEvent,
    bool? cancelActivity,
    bool? isInterrupting,
    bool? isForCompensation,
    ModdleElement? processRef,
    String? eventDefinitionType,
    Map<String, Object?>? eventDefinitionAttrs,
    bool? collapsed,
    bool? isFrame,
    Map<String, Object?>? metadata,
  }) {
    final bo =
        businessObject ??
        bpmnFactory.create<ModdleElement>(
          type ??
              (throw ArgumentError(
                'Either type or businessObject is required',
              )),
        );
    final boId = bo.get('id') as String? ?? nextId('shape_');

    final resolvedDi = di is ModdleElement
        ? di
        : bpmnFactory.createDiShape(bo, <String, Object?>{'id': '${boId}_di'});

    if (processRef != null) bo.set('processRef', processRef);
    if (isInterrupting != null) bo.set('isInterrupting', isInterrupting);
    if (isForCompensation != null) {
      bo.set('isForCompensation', isForCompensation);
    }
    if (triggeredByEvent != null) {
      bo.set('triggeredByEvent', triggeredByEvent);
    }
    if (cancelActivity != null) bo.set('cancelActivity', cancelActivity);

    if (isExpanded != null) {
      resolvedDi.set('isExpanded', isExpanded);
    }
    if (isAnyBpmn(bo, const <String>['bpmn:Lane', 'bpmn:Participant']) &&
        isHorizontal != null) {
      resolvedDi.set('isHorizontal', isHorizontal);
    }
    if (bo.instanceOf('bpmn:ExclusiveGateway') &&
        !resolvedDi.hasProperty('isMarkerVisible')) {
      resolvedDi.set('isMarkerVisible', true);
    }

    if (eventDefinitionType != null) {
      final eventDefs = bo.get('eventDefinitions') as List<Object?>;
      final newDef = bpmnFactory.create<ModdleElement>(
        eventDefinitionType,
        eventDefinitionAttrs,
      );
      if (eventDefinitionType == 'bpmn:ConditionalEventDefinition') {
        newDef.set(
          'condition',
          bpmnFactory.create<ModdleElement>('bpmn:FormalExpression'),
        );
      }
      newDef.moddleParent = bo;
      eventDefs.add(newDef);
    }

    final defaultSize = getDefaultBpmnSize(bo, resolvedDi);
    final isSubCollapsed =
        (bo.instanceOf('bpmn:SubProcess') ||
            bo.instanceOf('bpmn:SubChoreography')) &&
        !isExpandedFlag(bo, resolvedDi);

    return super.createShape(
      id: id ?? boId,
      type: bo.moddleType,
      x: x ?? 0,
      y: y ?? 0,
      width: width ?? defaultSize.width,
      height: height ?? defaultSize.height,
      collapsed: collapsed ?? isSubCollapsed,
      isFrame: isFrame ?? bo.instanceOf('bpmn:Group'),
      businessObject: bo,
      di: resolvedDi,
      metadata: metadata,
    );
  }

  /// Creates a BPMN connection with automatic semantic + DI edge creation.
  DiagramConnection createBpmnConnection({
    String? id,
    String? type,
    ModdleElement? businessObject,
    ModdleElement? di,
    DiagramElement? source,
    DiagramElement? target,
    List<DiagramPoint>? waypoints,
    String? associationDirection,
    Map<String, Object?>? metadata,
  }) {
    final bo =
        businessObject ??
        bpmnFactory.create<ModdleElement>(
          type ??
              (throw ArgumentError(
                'Either type or businessObject is required',
              )),
        );
    final boId = bo.get('id') as String? ?? nextId('flow_');

    if (associationDirection != null) {
      bo.set('associationDirection', associationDirection);
    }

    final resolvedDi = di is ModdleElement
        ? di
        : bpmnFactory.createDiEdge(bo, <String, Object?>{'id': '${boId}_di'});

    return super.createConnection(
      id: id ?? boId,
      type: bo.moddleType,
      waypoints: waypoints,
      source: source,
      target: target,
      businessObject: bo,
      di: resolvedDi,
      metadata: metadata,
    );
  }

  static bool isExpandedFlag(ModdleElement bo, ModdleElement di) =>
      isExpanded(bo, di);
}
