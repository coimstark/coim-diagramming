import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Result returned by [BpmnRules.canConnect] and [BpmnRules.canConnectDataAssociation].
final class BpmnConnectionRuleResult {
  const BpmnConnectionRuleResult({
    required this.type,
    this.associationDirection,
  });

  final String type;
  final String? associationDirection;

  @override
  bool operator ==(Object other) =>
      other is BpmnConnectionRuleResult &&
      other.type == type &&
      other.associationDirection == associationDirection;

  @override
  int get hashCode => Object.hash(type, associationDirection);

  @override
  String toString() =>
      'BpmnConnectionRuleResult(type: $type, associationDirection: $associationDirection)';
}

/// Suggestion returned inside [BpmnReplaceRuleResult].
final class BpmnReplaceSuggestion {
  const BpmnReplaceSuggestion({
    required this.oldElementId,
    required this.newElementType,
  });

  final String oldElementId;
  final String newElementType;

  @override
  bool operator ==(Object other) =>
      other is BpmnReplaceSuggestion &&
      other.oldElementId == oldElementId &&
      other.newElementType == newElementType;

  @override
  int get hashCode => Object.hash(oldElementId, newElementType);
}

/// Result returned by [BpmnRules.canReplace] when elements dropped onto a new
/// container require semantic/type conversion.
final class BpmnReplaceRuleResult {
  const BpmnReplaceRuleResult(this.replacements);

  final List<BpmnReplaceSuggestion> replacements;
}

/// Sentinel representing an unspecified `target` (as distinct from explicit
/// `null` target meaning "outside canvas" in `canMove`).
const Object _unsetTarget = Object();

/// BPMN-specific modeling rules matching `bpmn-js/lib/features/rules/BpmnRules.js`.
class BpmnRules extends RuleProvider {
  BpmnRules(super.eventBus);

  @override
  void init() {
    addRule('connection.start', (context) {
      return canStartConnection(context['source'] as DiagramElement?);
    });

    addRule('connection.create', (context) {
      final source = context['source'] as DiagramElement?;
      final target = context['target'] as DiagramElement?;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      final targetParent = hints['targetParent'] as DiagramElement?;
      final targetAttach = hints['targetAttach'];

      if (targetAttach != null && targetAttach != false) {
        return false;
      }

      return canConnect(source, target, targetParentOverride: targetParent) ??
          false;
    });

    addRule('connection.reconnect', (context) {
      final connection = context['connection'] as DiagramConnection?;
      final source = context['source'] as DiagramElement?;
      final target = context['target'] as DiagramElement?;
      return canConnect(source, target, connection: connection) ?? false;
    });

    addRule('connection.updateWaypoints', (context) => true);

    addRule('shape.resize', (context) {
      final shape = context['shape'];
      if (shape is! DiagramElement) return false;
      return canResize(
        shape,
        context['newBounds'] as DiagramRect?,
        context['direction'] as String?,
      );
    });

    addRule('elements.create', (context) {
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      final position = context['position'] as DiagramPoint?;
      final target =
          (context['target'] ?? context['parent']) as DiagramElement?;

      if (target is DiagramConnection &&
          !canInsert(elements, target, position)) {
        return false;
      }

      for (final element in elements) {
        if (element is DiagramConnection) {
          if (canConnect(element.source, element.target, connection: element) ==
              null) {
            return false;
          }
          continue;
        }
        if (element is DiagramShape && element.host != null) {
          if (canAttach(element, element.host, null, position) == null) {
            return false;
          }
          continue;
        }
        if (!canCreate(element, target, null, position)) {
          return false;
        }
      }
      return true;
    });

    addRule('elements.move', (context) {
      final hasTargetKey = context.containsKey('target');
      final hasNewParentKey = context.containsKey('newParent');
      final Object? targetArg = hasTargetKey
          ? context['target']
          : (hasNewParentKey ? context['newParent'] : _unsetTarget);
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final position = context['position'] as DiagramPoint?;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};

      if (hints['keyboardMove'] == true) {
        final hasAttachedWithoutHost = shapes.any(
          (shape) =>
              shape is DiagramShape &&
              _isBoundaryEvent(shape) &&
              !shapes.contains(shape.host),
        );
        if (hasAttachedWithoutHost) {
          return false;
        }
      }

      final DiagramElement? target = identical(targetArg, _unsetTarget)
          ? null
          : targetArg as DiagramElement?;

      return canAttach(shapes, target, null, position) ??
          canReplace(shapes, target, position) ??
          (canMove(
                shapes,
                identical(targetArg, _unsetTarget) ? _unsetTarget : target,
              ) ||
              canInsert(shapes, target, position));
    });

    addRule('shape.create', (context) {
      final shape = context['shape'] as DiagramElement?;
      if (shape == null) return false;
      final target =
          (context['target'] ?? context['parent']) as DiagramElement?;
      return canCreate(
        shape,
        target,
        context['source'] as DiagramElement?,
        context['position'] as DiagramPoint?,
      );
    });

    addRule('shape.attach', (context) {
      final shape = context['shape'];
      final target = context['target'] as DiagramElement?;
      final position = context['position'] as DiagramPoint?;
      return canAttach(shape, target, null, position) ?? false;
    });

    addRule('element.copy', (context) {
      final element = context['element'] as DiagramElement?;
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      if (element == null) {
        return elements.every((e) => canCopy(elements, e));
      }
      return canCopy(elements, element);
    });

    addRule('element.autoResize', (context) {
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      final target = context['target'] as DiagramElement?;
      return canAutoResize(elements, target);
    });
  }

  /// Checks whether [element] may start a connection (`connection.start`).
  bool? canStartConnection(DiagramElement? element) {
    if (_nonExistingOrLabel(element)) {
      return null;
    }

    return isAnyBpmn(element, const <String>[
      'bpmn:FlowNode',
      'bpmn:InteractionNode',
      'bpmn:DataObjectReference',
      'bpmn:DataStoreReference',
      'bpmn:Group',
      'bpmn:TextAnnotation',
    ]);
  }

  /// Checks whether a BPMN connection can be drawn between [source] and [target].
  /// Returns `null` if invalid or if either endpoint is missing/label; returns a
  /// [BpmnConnectionRuleResult] with connection type and attributes if valid.
  BpmnConnectionRuleResult? canConnect(
    DiagramElement? source,
    DiagramElement? target, {
    DiagramConnection? connection,
    DiagramElement? targetParentOverride,
  }) {
    if (_nonExistingOrLabel(source) || _nonExistingOrLabel(target)) {
      return null;
    }

    if (connection == null || !isBpmn(connection, 'bpmn:DataAssociation')) {
      if (canConnectConversationLink(
        source,
        target,
        targetParentOverride: targetParentOverride,
      )) {
        return const BpmnConnectionRuleResult(type: 'bpmn:ConversationLink');
      }

      if (canConnectMessageFlow(
        source,
        target,
        targetParentOverride: targetParentOverride,
      )) {
        return const BpmnConnectionRuleResult(type: 'bpmn:MessageFlow');
      }

      if (canConnectSequenceFlow(
        source,
        target,
        targetParentOverride: targetParentOverride,
      )) {
        return const BpmnConnectionRuleResult(type: 'bpmn:SequenceFlow');
      }
    }

    final dataAssociation = canConnectDataAssociation(source, target);
    if (dataAssociation != null) {
      return dataAssociation;
    }

    if (canConnectCompensationAssociation(
      source,
      target,
      targetParentOverride: targetParentOverride,
    )) {
      return const BpmnConnectionRuleResult(
        type: 'bpmn:Association',
        associationDirection: 'One',
      );
    }

    if (canConnectAssociation(
      source,
      target,
      targetParentOverride: targetParentOverride,
    )) {
      return const BpmnConnectionRuleResult(
        type: 'bpmn:Association',
        associationDirection: 'None',
      );
    }

    return null;
  }

  bool canConnectConversationLink(
    DiagramElement? source,
    DiagramElement? target, {
    DiagramElement? targetParentOverride,
  }) {
    if (source == null || target == null) return false;
    final srcConv = isBpmn(source, 'bpmn:ConversationNode');
    final tgtConv = isBpmn(target, 'bpmn:ConversationNode');
    if (srcConv == tgtConv) {
      return false; // exactly one must be ConversationNode
    }
    final other = srcConv ? target : source;
    if (!isBpmn(other, 'bpmn:Participant')) return false;
    return identical(
      _getRootElement(source),
      _getRootElement(target, parentOverride: targetParentOverride),
    );
  }

  bool canConnectMessageFlow(
    DiagramElement? source,
    DiagramElement? target, {
    DiagramElement? targetParentOverride,
  }) {
    if (source == null || target == null) return false;

    if (_getRootElement(source) != null &&
        _getRootElement(target, parentOverride: targetParentOverride) == null) {
      return false;
    }

    return _isMessageFlowSource(source) &&
        _isMessageFlowTarget(target) &&
        !_isSameOrganization(
          source,
          target,
          targetParentOverride: targetParentOverride,
        );
  }

  bool canConnectSequenceFlow(
    DiagramElement? source,
    DiagramElement? target, {
    DiagramElement? targetParentOverride,
  }) {
    if (source == null || target == null) return false;
    return _isSequenceFlowSource(source) &&
        _isSequenceFlowTarget(target) &&
        _isSameScope(
          source,
          target,
          targetParentOverride: targetParentOverride,
        ) &&
        !(isBpmn(source, 'bpmn:EventBasedGateway') &&
            !_isEventBasedTarget(target));
  }

  BpmnConnectionRuleResult? canConnectDataAssociation(
    DiagramElement? source,
    DiagramElement? target,
  ) {
    if (source == null || target == null) return null;

    if (isAnyBpmn(source, const <String>[
          'bpmn:DataObjectReference',
          'bpmn:DataStoreReference',
        ]) &&
        isAnyBpmn(target, const <String>['bpmn:Activity', 'bpmn:ThrowEvent'])) {
      return const BpmnConnectionRuleResult(type: 'bpmn:DataInputAssociation');
    }

    if (isAnyBpmn(target, const <String>[
          'bpmn:DataObjectReference',
          'bpmn:DataStoreReference',
        ]) &&
        isAnyBpmn(source, const <String>['bpmn:Activity', 'bpmn:CatchEvent'])) {
      return const BpmnConnectionRuleResult(type: 'bpmn:DataOutputAssociation');
    }

    return null;
  }

  bool canConnectAssociation(
    DiagramElement? source,
    DiagramElement? target, {
    DiagramElement? targetParentOverride,
  }) {
    if (source == null || target == null) return false;

    if (_isParent(target, source) ||
        _isParent(source, target, parentOverride: targetParentOverride)) {
      return false;
    }

    if (_isOneTextAnnotation(source, target)) {
      return true;
    }

    return canConnectDataAssociation(source, target) != null;
  }

  bool canConnectCompensationAssociation(
    DiagramElement? source,
    DiagramElement? target, {
    DiagramElement? targetParentOverride,
  }) {
    if (source == null || target == null) return false;
    return _isSameScope(
          source,
          target,
          targetParentOverride: targetParentOverride,
        ) &&
        _isCompensationBoundary(source) &&
        isBpmn(target, 'bpmn:Activity') &&
        !_isHostOfElement(target, source) &&
        !isEventSubProcess(target);
  }

  bool canDrop(DiagramElement element, DiagramElement? target) {
    if (target == null) return false;

    if (element.isLabel || _isGroup(element)) {
      return true;
    }

    if (isBpmn(target, 'bpmn:Participant') && !isExpanded(target)) {
      return false;
    }

    if (isBpmn(element, 'bpmn:Participant')) {
      return isBpmn(target, 'bpmn:Process') ||
          isBpmn(target, 'bpmn:Collaboration');
    }

    if (isAnyBpmn(element, const <String>[
      'bpmn:DataInput',
      'bpmn:DataOutput',
    ])) {
      if (element.parent != null) {
        return identical(target, element.parent);
      }
    }

    if (isBpmn(element, 'bpmn:Lane')) {
      return isBpmn(target, 'bpmn:Participant') || isBpmn(target, 'bpmn:Lane');
    }

    if (isBpmn(element, 'bpmn:BoundaryEvent') &&
        !_isDroppableBoundaryEvent(element)) {
      return false;
    }

    if (isBpmn(element, 'bpmn:ConversationNode')) {
      return isBpmn(target, 'bpmn:Collaboration') &&
          !isBpmn(target, 'bpmn:Choreography');
    }

    if (isBpmn(element, 'bpmn:ChoreographyActivity')) {
      if (isBpmn(target, 'bpmn:SubChoreography')) {
        return isExpanded(target);
      }
      return isBpmn(target, 'bpmn:Choreography');
    }

    if (isBpmn(element, 'bpmn:FlowElement') &&
        !isBpmn(element, 'bpmn:DataStoreReference')) {
      if (isBpmn(target, 'bpmn:FlowElementsContainer')) {
        return isExpanded(target);
      }
      return isAnyBpmn(target, const <String>['bpmn:Participant', 'bpmn:Lane']);
    }

    if (isBpmn(element, 'bpmn:DataStoreReference') &&
        isBpmn(target, 'bpmn:Collaboration')) {
      final participants = getBusinessObject(target)?.get('participants');
      if (participants is Iterable<Object?>) {
        return participants.any(
          (p) => p is ModdleElement && p.get('processRef') != null,
        );
      }
      return false;
    }

    if (isAnyBpmn(element, const <String>[
      'bpmn:Artifact',
      'bpmn:DataAssociation',
      'bpmn:DataStoreReference',
    ])) {
      return isAnyBpmn(target, const <String>[
        'bpmn:Collaboration',
        'bpmn:Lane',
        'bpmn:Participant',
        'bpmn:Process',
        'bpmn:SubProcess',
        'bpmn:SubChoreography',
      ]);
    }

    if (isBpmn(element, 'bpmn:MessageFlow') && element is DiagramConnection) {
      return isBpmn(target, 'bpmn:Collaboration') ||
          identical(element.source?.parent, target) ||
          identical(element.target?.parent, target);
    }

    return false;
  }

  /// Checks whether [elements] can be moved onto [target].
  /// Pass no target (or `_unsetTarget`) when checking move-start before hover.
  bool canMove(List<DiagramElement> elements, [Object? target = _unsetTarget]) {
    if (elements.any(_isLane)) {
      return false;
    }

    if (identical(target, _unsetTarget)) {
      return true;
    }

    if (target == null) {
      return false;
    }

    final targetEl = target as DiagramElement;
    return elements.every((element) => canDrop(element, targetEl));
  }

  bool canCreate(
    DiagramElement shape,
    DiagramElement? target, [
    DiagramElement? source,
    DiagramPoint? position,
  ]) {
    if (target == null) return false;
    if (shape.isLabel || _isGroup(shape)) return true;
    return canDrop(shape, target) || canInsert(shape, target, position);
  }

  bool canInsert(
    Object? shapeOrShapes,
    DiagramElement? targetConnection, [
    DiagramPoint? position,
  ]) {
    if (targetConnection is! DiagramConnection) {
      return false;
    }

    DiagramElement? shape;
    if (shapeOrShapes is List) {
      if (shapeOrShapes.length != 1) return false;
      final first = shapeOrShapes.first;
      if (first is! DiagramElement) return false;
      shape = first;
    } else if (shapeOrShapes is DiagramElement) {
      shape = shapeOrShapes;
    } else {
      return false;
    }

    if (identical(targetConnection.source, shape) ||
        identical(targetConnection.target, shape)) {
      return false;
    }

    return isAnyBpmn(targetConnection, const <String>[
          'bpmn:SequenceFlow',
          'bpmn:MessageFlow',
        ]) &&
        !targetConnection.isLabel &&
        isBpmn(shape, 'bpmn:FlowNode') &&
        !isBpmn(shape, 'bpmn:BoundaryEvent') &&
        canDrop(
          shape,
          targetConnection.parent is DiagramElement
              ? targetConnection.parent! as DiagramElement
              : null,
        );
  }

  /// Returns `'attach'` if [elementsOrElement] can attach as a boundary event
  /// onto [target], or `null` otherwise.
  String? canAttach(
    Object? elementsOrElement,
    DiagramElement? target, [
    DiagramElement? source,
    DiagramPoint? position,
  ]) {
    if (target == null) return null;

    final List<DiagramElement> elements;
    if (elementsOrElement is List) {
      if (elementsOrElement.length != 1) return null;
      final item = elementsOrElement.first;
      if (item is! DiagramElement) return null;
      elements = <DiagramElement>[item];
    } else if (elementsOrElement is DiagramElement) {
      elements = <DiagramElement>[elementsOrElement];
    } else {
      return null;
    }

    final element = elements.first;
    if (element.isLabel) return null;
    if (!_isBoundaryCandidate(element)) return null;
    if (isEventSubProcess(target)) return null;
    if (!isBpmn(target, 'bpmn:Activity') || _isForCompensation(target)) {
      return null;
    }

    if (position != null && target is DiagramShape) {
      if (getBoundaryAttachment(position, target.bounds) == null) {
        return null;
      }
    }

    if (_isReceiveTaskAfterEventBasedGateway(target)) {
      return null;
    }

    return 'attach';
  }

  BpmnReplaceRuleResult? canReplace(
    List<DiagramElement> elements, [
    DiagramElement? target,
    DiagramPoint? position,
  ]) {
    if (target == null) return null;

    final replacements = <BpmnReplaceSuggestion>[];
    for (final element in elements) {
      if (!isEventSubProcess(target)) {
        if (isBpmn(element, 'bpmn:StartEvent') &&
            !element.isLabel &&
            canDrop(element, target)) {
          if (!isInterrupting(element)) {
            replacements.add(
              BpmnReplaceSuggestion(
                oldElementId: element.id,
                newElementType: 'bpmn:StartEvent',
              ),
            );
          } else if (hasEventDefinition(element, 'bpmn:ErrorEventDefinition') ||
              hasEventDefinition(element, 'bpmn:EscalationEventDefinition') ||
              hasEventDefinition(element, 'bpmn:CompensateEventDefinition')) {
            replacements.add(
              BpmnReplaceSuggestion(
                oldElementId: element.id,
                newElementType: 'bpmn:StartEvent',
              ),
            );
          } else if (_hasOneOfEventDefinitions(element, const <String>[
                'bpmn:MessageEventDefinition',
                'bpmn:TimerEventDefinition',
                'bpmn:SignalEventDefinition',
                'bpmn:ConditionalEventDefinition',
              ]) &&
              isBpmn(target, 'bpmn:SubProcess')) {
            replacements.add(
              BpmnReplaceSuggestion(
                oldElementId: element.id,
                newElementType: 'bpmn:StartEvent',
              ),
            );
          }
        }
      }

      if (!isBpmn(target, 'bpmn:Transaction')) {
        if (hasEventDefinition(element, 'bpmn:CancelEventDefinition') &&
            !element.isLabel) {
          if (isBpmn(element, 'bpmn:EndEvent') && canDrop(element, target)) {
            replacements.add(
              BpmnReplaceSuggestion(
                oldElementId: element.id,
                newElementType: 'bpmn:EndEvent',
              ),
            );
          }
          if (isBpmn(element, 'bpmn:BoundaryEvent') &&
              canAttach(element, target, null, position) != null) {
            replacements.add(
              BpmnReplaceSuggestion(
                oldElementId: element.id,
                newElementType: 'bpmn:BoundaryEvent',
              ),
            );
          }
        }
      }
    }

    return replacements.isNotEmpty ? BpmnReplaceRuleResult(replacements) : null;
  }

  bool canResize(
    DiagramElement shape, [
    DiagramRect? newBounds,
    String? direction,
  ]) {
    if (isBpmn(shape, 'bpmn:ChoreographyActivity')) {
      return newBounds == null ||
          (newBounds.width >= 100 && newBounds.height >= 80);
    }

    if (isBpmn(shape, 'bpmn:SubProcess')) {
      return isExpanded(shape) &&
          (newBounds == null ||
              (newBounds.width >= 100 && newBounds.height >= 80));
    }

    if (isBpmn(shape, 'bpmn:Lane') || isBpmn(shape, 'bpmn:Participant')) {
      return true;
    }

    if (_isTextAnnotation(shape) || shape.isLabel) {
      if (direction != null) {
        return direction == 'e' || direction == 'w';
      }
      return true;
    }

    if (_isGroup(shape)) {
      return true;
    }

    return false;
  }

  bool canCopy(List<DiagramElement> elements, DiagramElement element) {
    if (element.isLabel) return true;

    if (isBpmn(element, 'bpmn:Lane') &&
        !(element.parent is DiagramElement &&
            elements.contains(element.parent! as DiagramElement))) {
      return false;
    }

    if (isBpmn(element, 'bpmn:MessageFlow') &&
        element is DiagramConnection &&
        !_canCopyMessageFlow(elements, element)) {
      return false;
    }

    return true;
  }

  bool canAutoResize(List<DiagramElement> elements, DiagramElement? target) {
    if (target == null) return false;
    if (isBpmn(getDi(target), 'bpmndi:BPMNPlane')) return false;
    if (!isBpmn(target, 'bpmn:Participant') &&
        !isBpmn(target, 'bpmn:Lane') &&
        !isBpmn(target, 'bpmn:SubProcess')) {
      return false;
    }
    for (final element in elements) {
      if (isBpmn(element, 'bpmn:Lane') || element.isLabel) {
        return false;
      }
    }
    return true;
  }

  /// Computes boundary attachment side/corner, matching `BpmnSnappingUtil.js`.
  static String? getBoundaryAttachment(
    DiagramPoint position,
    DiagramRect targetBounds,
  ) {
    final orientation = getOrientation(
      DiagramRect(position.x, position.y, 0, 0),
      targetBounds,
      paddingX: -15,
      paddingY: -15,
    );
    return orientation == RelativeOrientation.intersect
        ? null
        : orientation.label;
  }

  // ---- Internal helpers ----

  static bool _nonExistingOrLabel(DiagramElement? element) =>
      element == null || element.isLabel;

  static ModdleElement? _getOrganizationalParent(
    DiagramElement? element, {
    DiagramElement? parentOverride,
  }) {
    var current = element;
    var firstHop = true;
    while (current != null) {
      if (isBpmn(current, 'bpmn:Process')) {
        return getBusinessObject(current);
      }
      if (isBpmn(current, 'bpmn:Participant')) {
        final bo = getBusinessObject(current);
        return (bo?.get('processRef') as ModdleElement?) ?? bo;
      }
      final next = firstHop && parentOverride != null
          ? parentOverride
          : current.parent;
      firstHop = false;
      current = next is DiagramElement ? next : null;
    }
    return null;
  }

  static bool _isSameOrganization(
    DiagramElement a,
    DiagramElement b, {
    DiagramElement? targetParentOverride,
  }) => identical(
    _getOrganizationalParent(a),
    _getOrganizationalParent(b, parentOverride: targetParentOverride),
  );

  static ModdleElement? _getScopeParent(
    DiagramElement element, {
    DiagramElement? parentOverride,
  }) {
    var current = parentOverride ?? (element.parent as DiagramElement?);
    while (current != null) {
      if (isBpmn(current, 'bpmn:FlowElementsContainer')) {
        return getBusinessObject(current);
      }
      if (isBpmn(current, 'bpmn:Participant')) {
        return getBusinessObject(current)?.get('processRef') as ModdleElement?;
      }
      current = current.parent as DiagramElement?;
    }
    return null;
  }

  static bool _isSameScope(
    DiagramElement a,
    DiagramElement b, {
    DiagramElement? targetParentOverride,
  }) {
    return identical(
      _getScopeParent(a),
      _getScopeParent(b, parentOverride: targetParentOverride),
    );
  }

  static bool _isTextAnnotation(DiagramElement element) =>
      isBpmn(element, 'bpmn:TextAnnotation');

  static bool _isGroup(DiagramElement element) =>
      isBpmn(element, 'bpmn:Group') && !element.isLabel;

  static bool _isLane(DiagramElement element) => isBpmn(element, 'bpmn:Lane');

  static bool _isBoundaryEvent(DiagramElement element) =>
      !element.isLabel && isBpmn(element, 'bpmn:BoundaryEvent');

  static bool _isCompensationBoundary(DiagramElement element) =>
      isBpmn(element, 'bpmn:BoundaryEvent') &&
      hasEventDefinition(element, 'bpmn:CompensateEventDefinition');

  static bool _isForCompensation(DiagramElement element) =>
      getBusinessObject(element)?.get('isForCompensation') == true;

  static bool _hasNoEventDefinition(DiagramElement element) {
    final bo = getBusinessObject(element);
    if (bo == null) return false;
    final defs = bo.get('eventDefinitions');
    return defs is! List || defs.isEmpty;
  }

  static bool _hasEventDefinitionOrNone(
    DiagramElement element,
    String eventDefinition,
  ) {
    final bo = getBusinessObject(element);
    final defs = bo?.get('eventDefinitions');
    if (defs is! List) return true;
    return defs.every(
      (def) => def is ModdleElement && def.instanceOf(eventDefinition),
    );
  }

  static bool _hasOneOfEventDefinitions(
    DiagramElement element,
    List<String> eventDefinitions,
  ) => eventDefinitions.any((def) => hasEventDefinition(element, def));

  static bool _hasCommonBoundaryIntermediateEventDefinition(
    DiagramElement element,
  ) => _hasOneOfEventDefinitions(element, const <String>[
    'bpmn:MessageEventDefinition',
    'bpmn:TimerEventDefinition',
    'bpmn:SignalEventDefinition',
    'bpmn:ConditionalEventDefinition',
  ]);

  static bool _isBoundaryCandidate(DiagramElement element) {
    if (_isBoundaryEvent(element)) return true;
    if (isBpmn(element, 'bpmn:IntermediateThrowEvent') &&
        _hasNoEventDefinition(element)) {
      return true;
    }
    return isBpmn(element, 'bpmn:IntermediateCatchEvent') &&
        _hasCommonBoundaryIntermediateEventDefinition(element);
  }

  static bool _isDroppableBoundaryEvent(DiagramElement event) {
    return getBusinessObject(event)?.get('cancelActivity') == true &&
        (_hasNoEventDefinition(event) ||
            _hasCommonBoundaryIntermediateEventDefinition(event));
  }

  static bool _isMessageFlowSource(DiagramElement element) {
    return isBpmn(element, 'bpmn:InteractionNode') &&
        !isBpmn(element, 'bpmn:ConversationNode') &&
        !isBpmn(element, 'bpmn:BoundaryEvent') &&
        (!isBpmn(element, 'bpmn:Event') ||
            (isBpmn(element, 'bpmn:ThrowEvent') &&
                _hasEventDefinitionOrNone(
                  element,
                  'bpmn:MessageEventDefinition',
                )));
  }

  static bool _isMessageFlowTarget(DiagramElement element) {
    return isBpmn(element, 'bpmn:InteractionNode') &&
        !isBpmn(element, 'bpmn:ConversationNode') &&
        !_isForCompensation(element) &&
        (!isBpmn(element, 'bpmn:Event') ||
            (isBpmn(element, 'bpmn:CatchEvent') &&
                _hasEventDefinitionOrNone(
                  element,
                  'bpmn:MessageEventDefinition',
                ))) &&
        !(isBpmn(element, 'bpmn:BoundaryEvent') &&
            !hasEventDefinition(element, 'bpmn:MessageEventDefinition'));
  }

  static bool _isSequenceFlowSource(DiagramElement element) {
    return isBpmn(element, 'bpmn:FlowNode') &&
        !isBpmn(element, 'bpmn:EndEvent') &&
        !isEventSubProcess(element) &&
        !(isBpmn(element, 'bpmn:IntermediateThrowEvent') &&
            hasEventDefinition(element, 'bpmn:LinkEventDefinition')) &&
        !_isCompensationBoundary(element) &&
        !_isForCompensation(element);
  }

  static bool _isSequenceFlowTarget(DiagramElement element) {
    return isBpmn(element, 'bpmn:FlowNode') &&
        !isBpmn(element, 'bpmn:StartEvent') &&
        !isBpmn(element, 'bpmn:BoundaryEvent') &&
        !isEventSubProcess(element) &&
        !(isBpmn(element, 'bpmn:IntermediateCatchEvent') &&
            hasEventDefinition(element, 'bpmn:LinkEventDefinition')) &&
        !_isForCompensation(element);
  }

  static bool _isEventBasedTarget(DiagramElement element) {
    return isBpmn(element, 'bpmn:ReceiveTask') ||
        (isBpmn(element, 'bpmn:IntermediateCatchEvent') &&
            _hasOneOfEventDefinitions(element, const <String>[
              'bpmn:MessageEventDefinition',
              'bpmn:TimerEventDefinition',
              'bpmn:ConditionalEventDefinition',
              'bpmn:SignalEventDefinition',
            ]));
  }

  static bool _isReceiveTaskAfterEventBasedGateway(DiagramElement element) {
    if (!isBpmn(element, 'bpmn:ReceiveTask')) return false;
    return element.incoming.any(
      (incoming) => isBpmn(incoming.source, 'bpmn:EventBasedGateway'),
    );
  }

  static bool _isOneTextAnnotation(
    DiagramElement source,
    DiagramElement target,
  ) {
    final s = _isTextAnnotation(source);
    final t = _isTextAnnotation(target);
    return (s || t) && (s != t);
  }

  static bool _isParent(
    DiagramElement possibleParent,
    DiagramElement element, {
    DiagramElement? parentOverride,
  }) {
    final firstParent = parentOverride ?? element.parent;
    DiagramContainer? current = firstParent is DiagramContainer
        ? firstParent
        : null;
    while (current != null) {
      if (identical(current, possibleParent)) return true;
      current = current is DiagramElement
          ? (current as DiagramElement).parent
          : null;
    }
    return false;
  }

  static bool _isHostOfElement(
    DiagramElement potentialHost,
    DiagramElement element,
  ) =>
      potentialHost is DiagramShape &&
      potentialHost.attachers.contains(element);

  static DiagramElement? _getRootElement(
    DiagramElement element, {
    DiagramElement? parentOverride,
  }) {
    if (parentOverride != null) {
      if (isAnyBpmn(parentOverride, const <String>[
        'bpmn:Process',
        'bpmn:Collaboration',
      ])) {
        return parentOverride;
      }
      return getBpmnParentByType(parentOverride, 'bpmn:Process') ??
          getBpmnParentByType(parentOverride, 'bpmn:Collaboration');
    }
    return getBpmnParentByType(element, 'bpmn:Process') ??
        getBpmnParentByType(element, 'bpmn:Collaboration');
  }

  static DiagramElement? _getParticipant(DiagramElement? element) {
    var current = element;
    while (current != null) {
      if (isBpmn(current, 'bpmn:Participant')) return current;
      current = current.parent as DiagramElement?;
    }
    return null;
  }

  static bool _canCopyMessageFlow(
    List<DiagramElement> elements,
    DiagramConnection connection,
  ) {
    final sourceParticipant = _getParticipant(connection.source);
    final targetParticipant = _getParticipant(connection.target);
    return elements.contains(sourceParticipant) &&
        elements.contains(targetParticipant);
  }
}
