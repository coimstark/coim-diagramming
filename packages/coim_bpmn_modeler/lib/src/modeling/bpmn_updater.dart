import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'bpmn_factory.dart';

/// Command interceptor that keeps the BPMN 2.0 semantic model (`ModdleElement`)
/// and BPMN DI model (`bpmndi:*`) synchronized on every executed/reverted
/// modeling command (matching `bpmn-js/lib/features/modeling/BpmnUpdater.js`).
class BpmnUpdater extends CommandInterceptor {
  BpmnUpdater({
    required EventBus eventBus,
    required this.bpmnFactory,
    required this.connectionDocking,
  }) : super(eventBus) {
    // 1) Crop connection ends during create/layout BEFORE DI waypoint sync.
    void cropConnection(
      String command,
      CommandContext context,
      DiagramEvent _,
    ) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (context['cropped'] != true &&
          hints['createElementsBehavior'] != false) {
        final connection = context['connection'] as DiagramConnection;
        connection.waypoints = connectionDocking.getCroppedWaypoints(
          connection,
        );
        context['cropped'] = true;
      }
    }

    executed(const <String>[
      'connection.layout',
      'connection.create',
    ], cropConnection);
    reverted(const <String>['connection.layout'], (command, context, _) {
      context.remove('cropped');
    });

    // 2) Update semantic + DI parent on structural commands.
    void handleUpdateParent(
      String cmd,
      CommandContext context,
      DiagramEvent _,
    ) {
      final element =
          (context['shape'] ?? context['connection']) as DiagramElement;
      updateParent(element, context['oldParent'] as DiagramElement?);
    }

    void handleReverseUpdateParent(
      String cmd,
      CommandContext context,
      DiagramEvent _,
    ) {
      final element =
          (context['shape'] ?? context['connection']) as DiagramElement;
      final oldParent =
          (context['parent'] ?? context['newParent']) as DiagramElement?;
      updateParent(element, oldParent);
    }

    const parentMutatingCommands = <String>[
      'shape.move',
      'shape.create',
      'shape.delete',
      'connection.create',
      'connection.move',
      'connection.delete',
    ];

    executed(parentMutatingCommands, _ifBpmn(handleUpdateParent));
    reverted(parentMutatingCommands, _ifBpmn(handleReverseUpdateParent));

    // 3) Root updates (Process <-> Collaboration morphing).
    void handleUpdateRoot(String cmd, CommandContext context, DiagramEvent _) {
      final oldRoot = context['oldRoot'] as DiagramContainer?;
      if (oldRoot == null) return;
      for (final child in List<DiagramElement>.of(oldRoot.children)) {
        if (isBpmn(child, 'bpmn:BaseElement')) {
          updateParent(child);
        }
      }
    }

    executed(const <String>['canvas.updateRoot'], handleUpdateRoot);
    reverted(const <String>['canvas.updateRoot'], handleUpdateRoot);

    // 4) Shape & label bounds sync.
    void handleUpdateBounds(
      String cmd,
      CommandContext context,
      DiagramEvent _,
    ) {
      final shape = context['shape'];
      if (shape is! DiagramShape || shape.isLabel) return;
      if (!isBpmn(shape, 'bpmn:BaseElement')) return;
      updateBounds(shape);
    }

    const boundsCommands = <String>[
      'shape.move',
      'shape.create',
      'shape.resize',
    ];
    executed(boundsCommands, _ifBpmn(handleUpdateBounds));
    reverted(boundsCommands, _ifBpmn(handleUpdateBounds));

    eventBus.on('shape.changed', (event) {
      final element = event['element'];
      if (element is DiagramLabel && isBpmn(element, 'bpmn:BaseElement')) {
        updateBounds(element);
      }
      return null;
    });

    // 5) Connection endpoints, waypoints & DI sync.
    void handleUpdateConnection(
      String cmd,
      CommandContext context,
      DiagramEvent _,
    ) {
      updateConnection(context);
    }

    const connectionCommands = <String>[
      'connection.create',
      'connection.move',
      'connection.delete',
      'connection.reconnect',
    ];
    executed(connectionCommands, _ifBpmn(handleUpdateConnection));
    reverted(connectionCommands, _ifBpmn(handleUpdateConnection));

    void handleUpdateWaypoints(
      String cmd,
      CommandContext context,
      DiagramEvent _,
    ) {
      final connection = context['connection'];
      if (connection is DiagramConnection) {
        updateConnectionWaypoints(connection);
      }
    }

    const waypointCommands = <String>[
      'connection.layout',
      'connection.move',
      'connection.updateWaypoints',
    ];
    executed(waypointCommands, _ifBpmn(handleUpdateWaypoints));
    reverted(waypointCommands, _ifBpmn(handleUpdateWaypoints));

    // 6) Conditional/default sequence flow cleanup on reconnect.
    executed(
      const <String>['connection.reconnect'],
      _ifBpmn((cmd, context, _) {
        final connection = context['connection'] as DiagramConnection;
        final oldSource = context['oldSource'] as DiagramElement?;
        final newSource = context['newSource'] as DiagramElement?;
        final connectionBo = getBusinessObject(connection);
        final oldSourceBo = getBusinessObject(oldSource);
        final newSourceBo = getBusinessObject(newSource);
        if (connectionBo == null) return;

        final condExpr = connectionBo.get('conditionExpression');
        if (condExpr != null &&
            !isAnyBpmn(newSourceBo, const <String>[
              'bpmn:Activity',
              'bpmn:ExclusiveGateway',
              'bpmn:InclusiveGateway',
            ])) {
          context['oldConditionExpression'] = condExpr;
          connectionBo.set('conditionExpression', null);
        }

        if (!identical(oldSource, newSource) &&
            oldSourceBo != null &&
            identical(oldSourceBo.get('default'), connectionBo)) {
          context['oldDefault'] = connectionBo;
          oldSourceBo.set('default', null);
        }
      }),
    );

    reverted(
      const <String>['connection.reconnect'],
      _ifBpmn((cmd, context, _) {
        final connection = context['connection'] as DiagramConnection;
        final newSource = context['newSource'] as DiagramElement?;
        final oldSource = context['oldSource'] as DiagramElement?;
        final connectionBo = getBusinessObject(connection);
        final oldSourceBo = getBusinessObject(oldSource);
        final newSourceBo = getBusinessObject(newSource);
        if (connectionBo == null) return;

        if (context.containsKey('oldConditionExpression')) {
          connectionBo.set(
            'conditionExpression',
            context['oldConditionExpression'],
          );
        }

        if (context.containsKey('oldDefault') && oldSourceBo != null) {
          oldSourceBo.set('default', context['oldDefault']);
          newSourceBo?.set('default', null);
        }
      }),
    );

    // 7) Attachment sync (`attachedToRef`).
    void handleUpdateAttachment(
      String cmd,
      CommandContext context,
      DiagramEvent _,
    ) {
      updateAttachment(context);
    }

    executed(const <String>[
      'element.updateAttachment',
    ], _ifBpmn(handleUpdateAttachment));
    reverted(const <String>[
      'element.updateAttachment',
    ], _ifBpmn(handleUpdateAttachment));

    // 8) Internal BPMNLabel sync on `element.updateLabel`.
    void updateBpmnLabel(String cmd, CommandContext context, DiagramEvent _) {
      final element = context['element'];
      if (element is! DiagramElement) return;
      final di = getDi(element);
      if (di == null) return;
      if (isLabelExternal(element) || di.instanceOf('bpmndi:BPMNPlane')) {
        return;
      }
      final label = getLabel(element);
      final diLabel = di.get('label');
      if (label.isNotEmpty && diLabel == null) {
        di.set('label', bpmnFactory.create<ModdleElement>('bpmndi:BPMNLabel'));
      } else if (label.isEmpty && diLabel != null) {
        di.set('label', null);
      }
    }

    executed(const <String>['element.updateLabel'], _ifBpmn(updateBpmnLabel));
    reverted(const <String>['element.updateLabel'], _ifBpmn(updateBpmnLabel));

    // 9) Remove/restore DI BPMNLabel when external DiagramLabel shape is deleted.
    executed(
      const <String>['shape.delete'],
      _ifBpmn((cmd, context, _) {
        final labelTarget = context['labelTarget'];
        if (labelTarget is! DiagramElement) return;
        final di = getDi(labelTarget);
        final diLabel = di?.get('label');
        if (diLabel == null || di == null) return;
        context['oldDiLabel'] = diLabel;
        di.set('label', null);
      }),
    );

    reverted(
      const <String>['shape.delete'],
      _ifBpmn((cmd, context, _) {
        final labelTarget = context['labelTarget'];
        final oldDiLabel = context['oldDiLabel'];
        if (labelTarget is DiagramElement && oldDiLabel != null) {
          getDi(labelTarget)?.set('label', oldDiLabel);
        }
      }),
    );

    // 10) Sync Choreography participant band DI cleanup on ChoreographyActivity delete/undo.
    preExecute(
      const <String>['shape.delete'],
      _ifBpmn((cmd, context, _) {
        final shape = context['shape'];
        if (shape is! DiagramShape || !isChoreographyActivity(shape)) return;
        final bandDis = getChoreographyBandDis(shape);
        if (bandDis.isEmpty) return;
        final activityDi = getDi(shape);
        final plane = activityDi?.moddleParent;
        if (plane == null) return;
        context['removedBandDis'] = List<ModdleElement>.of(bandDis);
        context['bandPlane'] = plane;
      }),
    );

    executed(
      const <String>['shape.delete'],
      _ifBpmn((cmd, context, _) {
        final bandDis = context['removedBandDis'] as List<ModdleElement>?;
        final plane = context['bandPlane'] as ModdleElement?;
        final planeElements = plane?.get('planeElement') as List<Object?>?;
        if (bandDis == null || planeElements == null) return;
        for (final bDi in bandDis) {
          planeElements.remove(bDi);
          bDi.moddleParent = null;
        }
      }),
    );

    reverted(
      const <String>['shape.delete'],
      _ifBpmn((cmd, context, _) {
        final removed = context['removedBandDis'] as List<ModdleElement>?;
        final plane = context['bandPlane'] as ModdleElement?;
        if (removed == null || plane == null) return;
        final planeElements = plane.get('planeElement') as List<Object?>?;
        if (planeElements == null) return;
        for (final bDi in removed) {
          bDi.moddleParent = plane;
          if (!planeElements.contains(bDi)) {
            planeElements.add(bDi);
          }
        }
      }),
    );
  }

  final BpmnFactory bpmnFactory;
  final ConnectionDocking connectionDocking;

  static void Function(String, CommandContext, DiagramEvent) _ifBpmn(
    void Function(String, CommandContext, DiagramEvent) fn,
  ) {
    return (command, context, event) {
      final element =
          context['shape'] ?? context['connection'] ?? context['element'];
      if (isBpmn(element, 'bpmn:BaseElement')) {
        fn(command, context, event);
      }
    };
  }

  void updateAttachment(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final bo = getBusinessObject(shape);
    final hostBo = getBusinessObject(shape.host);
    bo?.set('attachedToRef', hostBo);
  }

  void updateParent(DiagramElement element, [DiagramElement? oldParent]) {
    if (element.isLabel) return;

    if (isBpmn(element, 'bpmn:DataStoreReference') &&
        element.parent != null &&
        isBpmn(element.parent, 'bpmn:Collaboration')) {
      return;
    }

    final parentShape = element.parent;
    final businessObject = getBusinessObject(element);
    final di = getDi(element);
    if (businessObject == null) return;

    ModdleElement? parentBusinessObject = getBusinessObject(parentShape);
    final parentDi = getDi(parentShape);

    if (isBpmn(element, 'bpmn:FlowNode')) {
      updateFlowNodeRefs(
        businessObject,
        parentBusinessObject,
        getBusinessObject(oldParent),
      );
    }

    if (isBpmn(element, 'bpmn:DataOutputAssociation') &&
        element is DiagramConnection) {
      parentBusinessObject = getBusinessObject(element.source);
    } else if (isBpmn(element, 'bpmn:DataInputAssociation') &&
        element is DiagramConnection) {
      parentBusinessObject = getBusinessObject(element.target);
    }

    updateSemanticParent(businessObject, parentBusinessObject);

    if (isBpmn(element, 'bpmn:DataObjectReference')) {
      final dataObjectRef = businessObject.get('dataObjectRef');
      if (dataObjectRef is ModdleElement) {
        updateSemanticParent(dataObjectRef, parentBusinessObject);
      }
    }

    if (di != null) {
      updateDiParent(di, parentDi);
    }
  }

  void updateBounds(DiagramShape shape) {
    final di = getDi(shape);
    if (di == null) return;

    final embeddedLabelBounds = _getEmbeddedLabelBounds(shape);
    final diBounds = di.get('bounds') as ModdleElement?;
    if (embeddedLabelBounds != null && diBounds != null) {
      final dx =
          (embeddedLabelBounds.get('x') as num? ?? 0).toDouble() -
          (diBounds.get('x') as num? ?? 0).toDouble();
      final dy =
          (embeddedLabelBounds.get('y') as num? ?? 0).toDouble() -
          (diBounds.get('y') as num? ?? 0).toDouble();
      embeddedLabelBounds.set('x', shape.x + dx);
      embeddedLabelBounds.set('y', shape.y + dy);
    }

    final target = shape.isLabel ? _getOrCreateDiLabel(di) : di;
    var bounds = target.get('bounds') as ModdleElement?;
    if (bounds == null) {
      bounds = bpmnFactory.createDiBounds();
      target.set('bounds', bounds);
    }

    bounds.set('x', shape.x);
    bounds.set('y', shape.y);
    bounds.set('width', shape.width);
    bounds.set('height', shape.height);

    if (isChoreographyActivity(shape)) {
      final bandDis = getChoreographyBandDis(shape);
      if (bandDis.isNotEmpty) {
        layoutChoreographyBandDis(
          shape.bounds,
          bandDis,
          bpmnFactory.createDiBounds,
        );
      }
    }
  }

  void updateFlowNodeRefs(
    ModdleElement businessObject,
    ModdleElement? newContainment,
    ModdleElement? oldContainment,
  ) {
    if (identical(oldContainment, newContainment)) return;

    if (oldContainment != null && oldContainment.instanceOf('bpmn:Lane')) {
      final oldRefs = oldContainment.get('flowNodeRef') as List<Object?>?;
      oldRefs?.remove(businessObject);
    }

    if (newContainment != null && newContainment.instanceOf('bpmn:Lane')) {
      final newRefs = newContainment.get('flowNodeRef') as List<Object?>?;
      if (newRefs != null && !newRefs.contains(businessObject)) {
        newRefs.add(businessObject);
      }
    }
  }

  void updateDiConnection(
    DiagramConnection connection,
    DiagramElement? newSource,
    DiagramElement? newTarget,
  ) {
    final connectionDi = getDi(connection);
    if (connectionDi == null) return;
    final newSourceDi = getDi(newSource);
    final newTargetDi = getDi(newTarget);

    final srcDi = connectionDi.get('sourceElement') as ModdleElement?;
    if (srcDi != null &&
        !identical(srcDi.get('bpmnElement'), getBusinessObject(newSource))) {
      connectionDi.set('sourceElement', newSource != null ? newSourceDi : null);
    }

    final tgtDi = connectionDi.get('targetElement') as ModdleElement?;
    if (tgtDi != null &&
        !identical(tgtDi.get('bpmnElement'), getBusinessObject(newTarget))) {
      connectionDi.set('targetElement', newTarget != null ? newTargetDi : null);
    }
  }

  void updateDiParent(ModdleElement di, ModdleElement? parentDi) {
    if (di.instanceOf('bpmndi:BPMNPlane')) return;
    var resolvedParent = parentDi;
    if (resolvedParent != null &&
        !resolvedParent.instanceOf('bpmndi:BPMNPlane')) {
      resolvedParent = resolvedParent.moddleParent;
    }

    if (identical(di.moddleParent, resolvedParent)) return;

    final plane = resolvedParent ?? di.moddleParent;
    final planeElements = plane?.get('planeElement') as List<Object?>?;

    if (resolvedParent != null) {
      if (planeElements != null && !planeElements.contains(di)) {
        planeElements.add(di);
      }
      di.moddleParent = resolvedParent;
    } else {
      planeElements?.remove(di);
      di.moddleParent = null;
    }
  }

  ModdleElement? getLaneSet(ModdleElement container) {
    if (container.instanceOf('bpmn:Lane')) {
      var laneSet = container.get('childLaneSet') as ModdleElement?;
      if (laneSet == null) {
        laneSet = bpmnFactory.create<ModdleElement>('bpmn:LaneSet');
        container.set('childLaneSet', laneSet);
        laneSet.moddleParent = container;
      }
      return laneSet;
    }

    ModdleElement? host = container;
    if (host.instanceOf('bpmn:Participant')) {
      host = host.get('processRef') as ModdleElement?;
    }
    if (host == null ||
        !host.moddleDescriptor.propertiesByName.containsKey('laneSets')) {
      return null;
    }

    final laneSets = host.get('laneSets') as List<Object?>;
    if (laneSets.isNotEmpty) {
      return laneSets.first! as ModdleElement;
    }
    final laneSet = bpmnFactory.create<ModdleElement>('bpmn:LaneSet');
    laneSet.moddleParent = host;
    laneSets.add(laneSet);
    return laneSet;
  }

  void updateSemanticParent(
    ModdleElement businessObject,
    ModdleElement? newParent,
  ) {
    var resolvedParent = newParent;
    if (identical(businessObject.moddleParent, resolvedParent)) return;

    if (businessObject.instanceOf('bpmn:DataInput') ||
        businessObject.instanceOf('bpmn:DataOutput')) {
      if (resolvedParent != null &&
          resolvedParent.instanceOf('bpmn:Participant') &&
          resolvedParent.hasProperty('processRef')) {
        resolvedParent = resolvedParent.get('processRef') as ModdleElement?;
      }
      if (resolvedParent != null &&
          resolvedParent.hasProperty('ioSpecification') &&
          identical(
            resolvedParent.get('ioSpecification'),
            businessObject.moddleParent,
          )) {
        return;
      }
    }

    final String containment;
    if (businessObject.instanceOf('bpmn:Lane')) {
      if (resolvedParent != null) {
        resolvedParent = getLaneSet(resolvedParent);
        if (resolvedParent == null) {
          throw StateError(
            'Cannot place lane <${businessObject.get('id')}> inside '
            'container without laneSets / processRef',
          );
        }
      }
      containment = 'lanes';
    } else if (businessObject.instanceOf('bpmn:FlowElement')) {
      if (resolvedParent != null) {
        if (resolvedParent.instanceOf('bpmn:Participant')) {
          resolvedParent = resolvedParent.get('processRef') as ModdleElement?;
        } else if (resolvedParent.instanceOf('bpmn:Lane')) {
          ModdleElement? current = resolvedParent;
          while (current != null && current.instanceOf('bpmn:Lane')) {
            current = current.moddleParent?.moddleParent;
          }
          resolvedParent = current;
        }
      }
      containment = 'flowElements';
    } else if (businessObject.instanceOf('bpmn:Artifact')) {
      var current = resolvedParent;
      while (current != null &&
          !current.instanceOf('bpmn:Process') &&
          !current.instanceOf('bpmn:SubProcess') &&
          !current.instanceOf('bpmn:SubChoreography') &&
          !current.instanceOf('bpmn:Collaboration')) {
        if (current.instanceOf('bpmn:Participant')) {
          current = current.get('processRef') as ModdleElement?;
          break;
        }
        current = current.moddleParent;
      }
      resolvedParent = current;
      containment = 'artifacts';
    } else if (businessObject.instanceOf('bpmn:MessageFlow')) {
      containment = 'messageFlows';
    } else if (businessObject.instanceOf('bpmn:ConversationNode')) {
      containment = 'conversations';
    } else if (businessObject.instanceOf('bpmn:ConversationLink')) {
      containment = 'conversationLinks';
    } else if (businessObject.instanceOf('bpmn:Participant')) {
      containment = 'participants';
      final process = businessObject.get('processRef') as ModdleElement?;
      if (process != null) {
        final definitions = _getDefinitions(
          businessObject.moddleParent ?? resolvedParent,
        );
        final rootElements = definitions?.get('rootElements') as List<Object?>?;
        if (businessObject.moddleParent != null) {
          rootElements?.remove(process);
          process.moddleParent = null;
        }
        if (resolvedParent != null && definitions != null) {
          if (rootElements != null && !rootElements.contains(process)) {
            rootElements.add(process);
          }
          process.moddleParent = definitions;
        }
      }
    } else if (businessObject.instanceOf('bpmn:DataOutputAssociation')) {
      containment = 'dataOutputAssociations';
    } else if (businessObject.instanceOf('bpmn:DataInputAssociation')) {
      containment = 'dataInputAssociations';
    } else {
      throw StateError(
        'no semantic parent containment for <${businessObject.get('id')}> '
        'in <${resolvedParent?.get('id')}>',
      );
    }

    if (businessObject.moddleParent != null) {
      final oldChildren =
          businessObject.moddleParent!.get(containment) as List<Object?>?;
      oldChildren?.remove(businessObject);
    }

    if (resolvedParent == null) {
      businessObject.moddleParent = null;
    } else {
      if (!resolvedParent.moddleDescriptor.propertiesByName.containsKey(
        containment,
      )) {
        throw StateError(
          'Cannot place ${businessObject.moddleType} inside '
          '${resolvedParent.moddleType} (no "$containment" containment)',
        );
      }
      final rawChildren = resolvedParent.get(containment);
      if (rawChildren is! List<Object?>) {
        throw StateError(
          'Cannot place ${businessObject.moddleType} inside '
          '${resolvedParent.moddleType} ("$containment" is not a list)',
        );
      }
      if (!rawChildren.contains(businessObject)) {
        rawChildren.add(businessObject);
      }
      businessObject.moddleParent = resolvedParent;
    }
  }

  void updateConnectionWaypoints(DiagramConnection connection) {
    final di = getDi(connection);
    if (di == null) return;
    di.set('waypoint', bpmnFactory.createDiWaypoints(connection.waypoints));
  }

  void updateConnection(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final bo = getBusinessObject(connection);
    if (bo == null) return;

    final newSource = connection.source;
    final newSourceBo = getBusinessObject(newSource);
    final newTarget = connection.target;
    final newTargetBo = getBusinessObject(newTarget);

    if (!bo.instanceOf('bpmn:DataAssociation')) {
      final inverseSet = bo.instanceOf('bpmn:SequenceFlow');

      final oldSourceBo = bo.get('sourceRef') as ModdleElement?;
      if (!identical(oldSourceBo, newSourceBo)) {
        if (inverseSet) {
          final oldOutgoing = oldSourceBo?.get('outgoing') as List<Object?>?;
          oldOutgoing?.remove(bo);
          final newOutgoing = newSourceBo?.get('outgoing') as List<Object?>?;
          if (newOutgoing != null && !newOutgoing.contains(bo)) {
            newOutgoing.add(bo);
          }
        }
        bo.set('sourceRef', newSourceBo);
      }

      final oldTargetBo = bo.get('targetRef') as ModdleElement?;
      if (!identical(oldTargetBo, newTargetBo)) {
        if (inverseSet) {
          final oldIncoming = oldTargetBo?.get('incoming') as List<Object?>?;
          oldIncoming?.remove(bo);
          final newIncoming = newTargetBo?.get('incoming') as List<Object?>?;
          if (newIncoming != null && !newIncoming.contains(bo)) {
            newIncoming.add(bo);
          }
        }
        bo.set('targetRef', newTargetBo);
      }
    } else if (bo.instanceOf('bpmn:DataInputAssociation')) {
      final sourceRefs = bo.get('sourceRef') as List<Object?>;
      if (newSourceBo == null) {
        sourceRefs.clear();
      } else if (sourceRefs.isEmpty) {
        sourceRefs.add(newSourceBo);
      } else {
        sourceRefs[0] = newSourceBo;
      }
      updateSemanticParent(bo, newTargetBo);
    } else if (bo.instanceOf('bpmn:DataOutputAssociation')) {
      updateSemanticParent(bo, newSourceBo);
      bo.set('targetRef', newTargetBo);
    }

    updateConnectionWaypoints(connection);
    updateDiConnection(connection, newSource, newTarget);
  }

  ModdleElement _getOrCreateDiLabel(ModdleElement di) {
    var label = di.get('label') as ModdleElement?;
    if (label == null) {
      label = bpmnFactory.createDiLabel();
      di.set('label', label);
    }
    return label;
  }

  static ModdleElement? _getEmbeddedLabelBounds(DiagramShape shape) {
    if (!isBpmn(shape, 'bpmn:Activity')) return null;
    final di = getDi(shape);
    final label = di?.get('label') as ModdleElement?;
    return label?.get('bounds') as ModdleElement?;
  }

  static ModdleElement? _getDefinitions(ModdleElement? element) {
    var current = element;
    while (current != null && !current.instanceOf('bpmn:Definitions')) {
      current = current.moddleParent;
    }
    return current;
  }
}
