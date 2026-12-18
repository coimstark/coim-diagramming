import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import '../replace/bpmn_replace.dart';
import '../replace/replace_options.dart';
import '../rules/bpmn_rules.dart';
import 'bpmn_commands.dart';
import 'bpmn_element_factory.dart';
import 'bpmn_factory.dart';
import 'bpmn_updater.dart';

/// BPMN 2.0 modeling entry point extending [Modeling] with semantic/DI property
/// updates, lane management, color styling, labels, root morphing, and element
/// replacement (matching `bpmn-js/lib/features/modeling/Modeling.js`).
class BpmnModeling extends Modeling {
  BpmnModeling({
    required super.eventBus,
    required BpmnElementFactory super.elementFactory,
    required super.commandStack,
    required super.canvas,
    required super.elementRegistry,
    required super.rules,
    required super.layouter,
    required this.bpmnFactory,
    required this.moddle,
    required this.bpmnRules,
    required this.bpmnUpdater,
  });

  final BpmnFactory bpmnFactory;
  final BpmnModdle moddle;
  final BpmnRules bpmnRules;
  final BpmnUpdater bpmnUpdater;

  BpmnReplace? bpmnReplace;

  BpmnElementFactory get bpmnElementFactory =>
      elementFactory as BpmnElementFactory;

  @override
  Map<String, CommandHandler> getHandlers() {
    final handlers = super.getHandlers();
    handlers['element.updateModdleProperties'] = UpdateModdlePropertiesHandler(
      elementRegistry,
    );
    handlers['element.updateProperties'] = UpdatePropertiesHandler(
      elementRegistry: elementRegistry,
      moddle: moddle,
      modeling: this,
    );
    handlers['canvas.updateRoot'] = UpdateCanvasRootHandler(canvas);
    handlers['lane.add'] = AddLaneHandler(
      modeling: this,
      elementFactory: bpmnElementFactory,
    );
    handlers['lane.resize'] = ResizeLaneHandler(this);
    handlers['lane.split'] = SplitLaneHandler(
      modeling: this,
      elementFactory: bpmnElementFactory,
    );
    handlers['lane.updateRefs'] = UpdateFlowNodeRefsHandler();
    handlers['group.updateRefs'] = UpdateCategoryValueRefsHandler(
      bpmnFactory: bpmnFactory,
      elementRegistry: elementRegistry,
      moddle: moddle,
    );
    handlers['id.updateClaim'] = IdClaimHandler(moddle);
    handlers['element.setColor'] = SetColorHandler(commandStack);
    handlers['element.updateLabel'] = UpdateLabelHandler(
      modeling: this,
      elementFactory: bpmnElementFactory,
    );
    handlers['element.updateSemanticParent'] = UpdateSemanticParentHandler(
      bpmnUpdater,
    );
    return handlers;
  }

  /// Updates an element's text label and/or bounds (`element.updateLabel`).
  void updateLabel(
    DiagramElement element,
    String? newLabel, {
    DiagramRect? newBounds,
    Map<String, Object?>? hints,
  }) {
    commandStack.execute('element.updateLabel', <String, Object?>{
      'element': element,
      'newLabel': newLabel,
      'newBounds': ?newBounds,
      'hints': hints ?? const <String, Object?>{},
    });
  }

  /// Connects [source] and [target] using [bpmnRules.canConnect] when [type]
  /// is omitted or `'connection'` (as called by `AppendShapeHandler`).
  @override
  DiagramConnection connect(
    DiagramElement source,
    DiagramElement target, {
    String type = 'connection',
    String? associationDirection,
    Object? businessObject,
    Object? di,
    DiagramContainer? parent,
    List<DiagramPoint>? waypoints,
    Map<String, Object?>? hints,
  }) {
    var resolvedType = type;
    var resolvedAssocDirection = associationDirection;

    if ((resolvedType.isEmpty || resolvedType == 'connection') &&
        businessObject == null) {
      final ruleResult = bpmnRules.canConnect(source, target);
      if (ruleResult == null) {
        throw StateError(
          'Cannot connect ${bpmnElementToString(source)} '
          'to ${bpmnElementToString(target)}',
        );
      }
      resolvedType = ruleResult.type;
      resolvedAssocDirection ??= ruleResult.associationDirection;
    }

    final connection = bpmnElementFactory.createBpmnConnection(
      type: businessObject == null ? resolvedType : null,
      businessObject: businessObject is ModdleElement ? businessObject : null,
      di: di is ModdleElement ? di : null,
      waypoints: waypoints,
      associationDirection: resolvedAssocDirection,
    );

    return createConnection(
      source,
      target,
      connection,
      parent ?? source.parent,
      hints: hints,
    );
  }

  /// Connects [source] and [target] if allowed by [bpmnRules.canConnect], or
  /// returns `null` if invalid.
  DiagramConnection? tryConnect(
    DiagramElement source,
    DiagramElement target, {
    Map<String, Object?>? hints,
  }) {
    final ruleResult = bpmnRules.canConnect(source, target);
    if (ruleResult == null) return null;
    return connect(
      source,
      target,
      type: ruleResult.type,
      associationDirection: ruleResult.associationDirection,
      hints: hints,
    );
  }

  /// Updates arbitrary properties on a nested [ModdleElement]
  /// (`element.updateModdleProperties`).
  void updateModdleProperties(
    DiagramElement? element,
    ModdleElement moddleElement,
    Map<String, Object?> properties,
  ) {
    commandStack.execute('element.updateModdleProperties', <String, Object?>{
      'element': element,
      'moddleElement': moddleElement,
      'properties': properties,
    });
  }

  /// Updates properties on [element]'s business object (and/or `'di'` map).
  void updateProperties(
    DiagramElement element,
    Map<String, Object?> properties,
  ) {
    commandStack.execute('element.updateProperties', <String, Object?>{
      'element': element,
      'properties': properties,
    });
  }

  /// Resizes [laneShape] cleanly (`lane.resize`).
  void resizeLane(
    DiagramShape laneShape,
    DiagramRect newBounds, {
    bool balanced = true,
  }) {
    commandStack.execute('lane.resize', <String, Object?>{
      'shape': laneShape,
      'newBounds': newBounds,
      'balanced': balanced,
    });
  }

  /// Adds a lane above/below (or left/right) of [targetLaneShape] (`lane.add`).
  DiagramShape addLane(DiagramShape targetLaneShape, String location) {
    final context = <String, Object?>{
      'shape': targetLaneShape,
      'location': location,
    };
    commandStack.execute('lane.add', context);
    return context['newLane']! as DiagramShape;
  }

  /// Splits [targetLane] into [count] child lanes (`lane.split`).
  void splitLane(DiagramShape targetLane, int count) {
    commandStack.execute('lane.split', <String, Object?>{
      'shape': targetLane,
      'count': count,
    });
  }

  /// Updates semantic `flowNodeRef` / `lanes` mappings (`lane.updateRefs`).
  void updateLaneRefs(
    List<DiagramShape> flowNodeShapes,
    List<DiagramShape> laneShapes,
  ) {
    commandStack.execute('lane.updateRefs', <String, Object?>{
      'flowNodeShapes': flowNodeShapes,
      'laneShapes': laneShapes,
    });
  }

  /// Synchronizes `bpmn:FlowElement#categoryValueRef` with enclosing
  /// `bpmn:Group` shapes (`group.updateRefs`).
  void updateCategoryValueRefs(
    List<DiagramElement> affectedFlowElements,
    List<({DiagramShape groupShape, ModdleElement? categoryValue})>
    affectedGroupEntries,
  ) {
    commandStack.execute('group.updateRefs', <String, Object?>{
      'affectedFlowElements': affectedFlowElements,
      'affectedGroupEntries': affectedGroupEntries,
    });
  }

  /// Converts a `bpmn:Process` diagram root into a `bpmn:Collaboration`
  /// (`canvas.updateRoot`).
  DiagramRoot makeCollaboration() {
    final collaborationRoot = bpmnElementFactory.createRoot(
      type: 'bpmn:Collaboration',
    );
    commandStack.execute('canvas.updateRoot', <String, Object?>{
      'newRoot': collaborationRoot,
    });
    return collaborationRoot;
  }

  /// Converts a `bpmn:Collaboration` diagram root into a `bpmn:Process`
  /// (`canvas.updateRoot`).
  DiagramRoot makeProcess() {
    final processRoot = bpmnElementFactory.createRoot(type: 'bpmn:Process');
    commandStack.execute('canvas.updateRoot', <String, Object?>{
      'newRoot': processRoot,
    });
    return processRoot;
  }

  /// Claims [id] for [element] in the command history (`id.updateClaim`).
  void claimId(String? id, ModdleElement element) {
    commandStack.execute('id.updateClaim', <String, Object?>{
      'id': id,
      'element': element,
      'claiming': true,
    });
  }

  /// Unclaims [id] for [element] in the command history (`id.updateClaim`).
  void unclaimId(String? id, ModdleElement element) {
    commandStack.execute('id.updateClaim', <String, Object?>{
      'id': id,
      'element': element,
      'claiming': false,
    });
  }

  /// Applies fill and/or stroke colors (`element.setColor`).
  void setColor(
    List<DiagramElement> elements, {
    String? fill,
    String? stroke,
    bool hasFill = false,
    bool hasStroke = false,
  }) {
    if (elements.isEmpty) return;
    final colors = <String, String?>{
      if (fill != null || hasFill) 'fill': fill,
      if (stroke != null || hasStroke) 'stroke': stroke,
    };
    if (colors.isEmpty) return;
    commandStack.execute('element.setColor', <String, Object?>{
      'elements': elements,
      'colors': colors,
    });
  }

  /// Clears both fill and stroke colors from [elements].
  void resetColor(List<DiagramElement> elements) {
    if (elements.isEmpty) return;
    commandStack.execute('element.setColor', <String, Object?>{
      'elements': elements,
      'colors': const <String, String?>{'fill': null, 'stroke': null},
    });
  }

  /// Morphs [element] using [BpmnReplace].
  DiagramShape replaceElement(
    DiagramShape element,
    BpmnReplaceTarget target, {
    Map<String, Object?>? hints,
  }) {
    final replaceService = bpmnReplace;
    if (replaceService == null) {
      throw StateError('BpmnReplace is not attached to BpmnModeling');
    }
    return replaceService.replaceElement(element, target, hints: hints);
  }

  // ---- Convenience typed creators ----

  /// Creates a BPMN Task (or subtype like `'bpmn:UserTask'`) at [position].
  DiagramShape createTask({
    String type = 'bpmn:Task',
    String? name,
    required DiagramPoint position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(type: type);
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    return createShape(shape, position, target, hints: hints);
  }

  /// Creates a BPMN Event (e.g. `'bpmn:StartEvent'`, `'bpmn:EndEvent'`) at [position].
  DiagramShape createEvent({
    String type = 'bpmn:StartEvent',
    String? eventDefinitionType,
    String? name,
    required DiagramPoint position,
    DiagramContainer? target,
    DiagramShape? host,
    bool? cancelActivity,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(
      type: type,
      eventDefinitionType: eventDefinitionType,
      cancelActivity: cancelActivity,
    );
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    return createShape(shape, position, target, host: host, hints: hints);
  }

  /// Creates a BPMN Gateway at [position].
  DiagramShape createGateway({
    String type = 'bpmn:ExclusiveGateway',
    String? name,
    required DiagramPoint position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(type: type);
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    return createShape(shape, position, target, hints: hints);
  }

  /// Creates a BPMN SubProcess (expanded by default) at [position].
  DiagramShape createSubProcess({
    String type = 'bpmn:SubProcess',
    bool isExpanded = true,
    bool triggeredByEvent = false,
    String? name,
    required DiagramPoint position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(
      type: type,
      isExpanded: isExpanded,
      triggeredByEvent: triggeredByEvent ? true : null,
    );
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    return createShape(shape, position, target, hints: hints);
  }

  /// Creates a BPMN Participant (Pool) at [position].
  DiagramShape createParticipant({
    bool isExpanded = true,
    bool isHorizontal = true,
    String? name,
    required DiagramPoint position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final processRef = isExpanded
        ? bpmnFactory.create<ModdleElement>('bpmn:Process')
        : null;
    final shape = bpmnElementFactory.createBpmnShape(
      type: 'bpmn:Participant',
      isExpanded: isExpanded,
      isHorizontal: isHorizontal,
      processRef: processRef,
    );
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    return createShape(shape, position, target, hints: hints);
  }

  /// Appends a BPMN Task connected from [source] at [position] (or auto-placed).
  DiagramShape appendTask(
    DiagramShape source, {
    String type = 'bpmn:Task',
    String? name,
    DiagramPoint? position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(type: type);
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    final resolvedPos =
        position ??
        DiagramPoint(
          (source.bounds.right + shape.width / 2 + 50).roundToDouble(),
          source.mid.y.roundToDouble(),
        );
    return appendShape(
      source,
      shape,
      resolvedPos,
      target: target,
      hints: hints,
    );
  }

  /// Appends a BPMN Event connected from [source] at [position].
  DiagramShape appendEvent(
    DiagramShape source, {
    String type = 'bpmn:EndEvent',
    String? eventDefinitionType,
    String? name,
    DiagramPoint? position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(
      type: type,
      eventDefinitionType: eventDefinitionType,
    );
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    final resolvedPos =
        position ??
        DiagramPoint(
          (source.bounds.right + shape.width / 2 + 50).roundToDouble(),
          source.mid.y.roundToDouble(),
        );
    return appendShape(
      source,
      shape,
      resolvedPos,
      target: target,
      hints: hints,
    );
  }

  /// Appends a BPMN Gateway connected from [source] at [position].
  DiagramShape appendGateway(
    DiagramShape source, {
    String type = 'bpmn:ExclusiveGateway',
    String? name,
    DiagramPoint? position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(type: type);
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    final resolvedPos =
        position ??
        DiagramPoint(
          (source.bounds.right + shape.width / 2 + 50).roundToDouble(),
          source.mid.y.roundToDouble(),
        );
    return appendShape(
      source,
      shape,
      resolvedPos,
      target: target,
      hints: hints,
    );
  }

  /// Ensures directional helpers (e.g. `isDirectionHorizontal`) remain satisfied.
  bool isShapeHorizontal(DiagramElement element) => isHorizontal(element);

  // ---- Choreography & Conversation Modeling (OMG BPMN 2.0.2) ----

  /// Ensures a ChoreographyActivity shape has at least 2 BPMN Participants
  /// and corresponding top/bottom `bpmndi:BPMNShape` participant band shapes.
  void ensureChoreographyBands(
    DiagramShape activity, {
    List<String> participantNames = const <String>[
      'Participant A',
      'Participant B',
    ],
  }) {
    final bo = getBusinessObject(activity);
    final activityDi = getDi(activity);
    if (bo == null || activityDi == null || !isChoreographyActivity(bo)) return;

    final existingBands = getChoreographyBandDis(activity);
    if (existingBands.isNotEmpty) return;

    final rootBo = getBusinessObject(canvas.rootElement);
    final ModdleElement? collab =
        (rootBo != null && rootBo.instanceOf('bpmn:Collaboration'))
        ? rootBo
        : null;
    final plane = activityDi.moddleParent;
    if (plane == null) return;

    commandStack.runTransaction(() {
      final currentParticipants =
          (bo.get('participantRef') as List<Object?>? ?? const [])
              .whereType<ModdleElement>()
              .toList();

      final participants = List<ModdleElement>.of(currentParticipants);
      final collabParticipants = List<Object?>.of(
        collab?.get('participants') as List<Object?>? ?? const [],
      );

      for (var i = participants.length; i < 2; i++) {
        final name = i < participantNames.length
            ? participantNames[i]
            : 'Participant ${i + 1}';
        final p = bpmnFactory.create<ModdleElement>(
          'bpmn:Participant',
          <String, Object?>{'name': name},
        );
        if (collab != null) {
          p.moddleParent = collab;
          collabParticipants.add(p);
        }
        participants.add(p);
      }

      if (collab != null &&
          collabParticipants.length !=
              (collab.get('participants') as List<Object?>? ?? const [])
                  .length) {
        updateModdleProperties(activity, collab, <String, Object?>{
          'participants': collabParticipants,
        });
      }

      final initiating =
          (bo.get('initiatingParticipantRef') as ModdleElement?) ??
          participants.first;
      updateModdleProperties(activity, bo, <String, Object?>{
        'participantRef': List<Object?>.of(participants),
        'initiatingParticipantRef': initiating,
      });

      final newBands = <ModdleElement>[];
      for (var i = 0; i < participants.length; i++) {
        final p = participants[i];
        final isInit = identical(p, initiating);
        final kind = i == 0
            ? (isInit ? 'top_initiating' : 'top_non_initiating')
            : (i == participants.length - 1
                  ? (isInit ? 'bottom_initiating' : 'bottom_non_initiating')
                  : (isInit ? 'middle_initiating' : 'middle_non_initiating'));
        final bandDi = bpmnFactory.create<ModdleElement>(
          'bpmndi:BPMNShape',
          <String, Object?>{
            'bpmnElement': p,
            'isHorizontal': true,
            'isMessageVisible': isInit,
            'participantBandKind': kind,
            'choreographyActivityShape': activityDi,
            'bounds': bpmnFactory.createDiBounds(
              DiagramRect(
                activity.x,
                activity.y,
                activity.width,
                choreographyBandHeight,
              ),
            ),
          },
        )..moddleParent = plane;
        newBands.add(bandDi);
      }

      layoutChoreographyBandDis(
        activity.bounds,
        newBands,
        bpmnFactory.createDiBounds,
      );

      final planeElements = List<Object?>.of(
        plane.get('planeElement') as List<Object?>? ?? const [],
      )..addAll(newBands);
      updateModdleProperties(activity, plane, <String, Object?>{
        'planeElement': planeElements,
      });
    });
  }

  /// Creates a `bpmn:ChoreographyTask`, `bpmn:SubChoreography`, or
  /// `bpmn:CallChoreography` complete with participant bands in one transaction.
  DiagramShape createChoreographyActivity({
    String type = 'bpmn:ChoreographyTask',
    String? name,
    required DiagramPoint position,
    List<String> participantNames = const <String>[
      'Participant A',
      'Participant B',
    ],
    bool isExpanded = false,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    return commandStack.runTransaction(() {
      final shape = bpmnElementFactory.createBpmnShape(
        type: type,
        isExpanded: type == 'bpmn:SubChoreography' ? isExpanded : null,
      );
      if (name != null && shape.businessObject is ModdleElement) {
        (shape.businessObject! as ModdleElement).set('name', name);
      }
      final created = createShape(shape, position, target, hints: hints);
      ensureChoreographyBands(created, participantNames: participantNames);
      return created;
    });
  }

  /// Appends a new Participant band onto [activity] (undoable).
  ModdleElement addChoreographyParticipant(
    DiagramShape activity, {
    required String name,
    bool atTop = false,
  }) {
    return commandStack.runTransaction(() {
      ensureChoreographyBands(activity);
      final bo = getBusinessObject(activity)!;
      final activityDi = getDi(activity)!;
      final plane = activityDi.moddleParent!;
      final rootBo = getBusinessObject(canvas.rootElement);
      final collab = (rootBo != null && rootBo.instanceOf('bpmn:Collaboration'))
          ? rootBo
          : null;

      final p = bpmnFactory.create<ModdleElement>(
        'bpmn:Participant',
        <String, Object?>{'name': name},
      );
      if (collab != null) {
        p.moddleParent = collab;
        updateModdleProperties(activity, collab, <String, Object?>{
          'participants': <Object?>[
            ...(collab.get('participants') as List<Object?>? ?? const []),
            p,
          ],
        });
      }

      final refs = List<ModdleElement>.of(
        (bo.get('participantRef') as List<Object?>? ?? const [])
            .whereType<ModdleElement>(),
      );
      if (atTop) {
        refs.insert(0, p);
      } else {
        refs.add(p);
      }
      updateModdleProperties(activity, bo, <String, Object?>{
        'participantRef': List<Object?>.of(refs),
      });

      final newBand = bpmnFactory.create<ModdleElement>(
        'bpmndi:BPMNShape',
        <String, Object?>{
          'bpmnElement': p,
          'isHorizontal': true,
          'isMessageVisible': false,
          'participantBandKind': atTop
              ? 'top_non_initiating'
              : 'bottom_non_initiating',
          'choreographyActivityShape': activityDi,
          'bounds': bpmnFactory.createDiBounds(
            DiagramRect(
              activity.x,
              activity.y,
              activity.width,
              choreographyBandHeight,
            ),
          ),
        },
      )..moddleParent = plane;

      final orderedBands = List<ModdleElement>.of(
        getChoreographyBandDis(activity),
      );
      if (atTop) {
        orderedBands.insert(0, newBand);
      } else {
        orderedBands.add(newBand);
      }
      reassignBandKinds(bo, orderedBands);
      layoutChoreographyBandDis(
        activity.bounds,
        orderedBands,
        bpmnFactory.createDiBounds,
      );

      updateModdleProperties(activity, plane, <String, Object?>{
        'planeElement': <Object?>[
          ...(plane.get('planeElement') as List<Object?>? ?? const []),
          newBand,
        ],
      });
      return p;
    });
  }

  /// Removes [participant] from [activity] (guards BPMN 2.0 min-2 invariant).
  void removeChoreographyParticipant(
    DiagramShape activity,
    ModdleElement participant,
  ) {
    final bo = getBusinessObject(activity);
    if (bo == null) return;
    final refs = (bo.get('participantRef') as List<Object?>? ?? const [])
        .whereType<ModdleElement>()
        .toList();
    if (refs.length <= 2) {
      throw StateError(
        'Choreography activities require at least 2 participating roles.',
      );
    }
    commandStack.runTransaction(() {
      final remaining = refs
          .where(
            (p) =>
                !identical(p, participant) &&
                p.get('id') != participant.get('id'),
          )
          .toList();
      final curInit = bo.get('initiatingParticipantRef') as ModdleElement?;
      final nextInit =
          (curInit == null ||
              identical(curInit, participant) ||
              curInit.get('id') == participant.get('id'))
          ? remaining.first
          : curInit;
      updateModdleProperties(activity, bo, <String, Object?>{
        'participantRef': List<Object?>.of(remaining),
        'initiatingParticipantRef': nextInit,
      });

      final bands = getChoreographyBandDis(activity);
      final activityDi = getDi(activity);
      final plane = activityDi?.moddleParent;
      if (plane != null) {
        final toRemove = bands.where((b) {
          final el = b.get('bpmnElement') as ModdleElement?;
          return identical(el, participant) ||
              el?.get('id') == participant.get('id');
        }).toList();
        final keptBands = bands.where((b) => !toRemove.contains(b)).toList();
        reassignBandKinds(bo, keptBands);
        layoutChoreographyBandDis(
          activity.bounds,
          keptBands,
          bpmnFactory.createDiBounds,
        );

        final nextPlane = List<Object?>.of(
          plane.get('planeElement') as List<Object?>? ?? const [],
        )..removeWhere(toRemove.contains);
        updateModdleProperties(activity, plane, <String, Object?>{
          'planeElement': nextPlane,
        });
      }
    });
  }

  /// Sets [participant] as the initiating participant of [activity] and updates
  /// band DI `participantBandKind`s atomically.
  void setChoreographyInitiatingParticipant(
    DiagramShape activity,
    ModdleElement participant,
  ) {
    final bo = getBusinessObject(activity);
    if (bo == null) return;
    commandStack.runTransaction(() {
      updateModdleProperties(activity, bo, <String, Object?>{
        'initiatingParticipantRef': participant,
      });
      final bands = getChoreographyBandDis(activity);
      for (final b in bands) {
        final el = b.get('bpmnElement') as ModdleElement?;
        final isTarget =
            identical(el, participant) ||
            el?.get('id') == participant.get('id');
        final oldKind =
            b.get('participantBandKind') as String? ?? 'top_non_initiating';
        final pos = oldKind.split('_').first;
        updateModdleProperties(activity, b, <String, Object?>{
          'participantBandKind':
              '${pos}_${isTarget ? 'initiating' : 'non_initiating'}',
        });
      }
    });
  }

  /// Toggles message envelope visibility on [participant]'s band for [activity].
  void setChoreographyParticipantMessageVisible(
    DiagramShape activity,
    ModdleElement participant,
    bool visible,
  ) {
    final bands = getChoreographyBandDis(activity);
    for (final b in bands) {
      final el = b.get('bpmnElement') as ModdleElement?;
      if (identical(el, participant) ||
          el?.get('id') == participant.get('id')) {
        updateModdleProperties(activity, b, <String, Object?>{
          'isMessageVisible': visible,
        });
      }
    }
  }

  /// Toggles BPMN 2.0 `participantMultiplicity` (`|||`) on [participant].
  void setChoreographyParticipantMultiInstance(
    DiagramShape activity,
    ModdleElement participant,
    bool multiInstance,
  ) {
    commandStack.runTransaction(() {
      if (multiInstance) {
        final mult = bpmnFactory.create<ModdleElement>(
          'bpmn:ParticipantMultiplicity',
          <String, Object?>{'minimum': 1, 'maximum': 2},
        )..moddleParent = participant;
        updateModdleProperties(activity, participant, <String, Object?>{
          'participantMultiplicity': mult,
        });
      } else {
        updateModdleProperties(activity, participant, const <String, Object?>{
          'participantMultiplicity': null,
        });
      }
      final bands = getChoreographyBandDis(activity);
      if (bands.isNotEmpty) {
        layoutChoreographyBandDis(
          activity.bounds,
          bands,
          bpmnFactory.createDiBounds,
        );
      }
    });
  }

  /// Updates `loopType` (`'None'`, `'Standard'`, `'MultiInstanceSequential'`,
  /// `'MultiInstanceParallel'`) on a ChoreographyActivity.
  void setChoreographyLoopType(DiagramShape activity, String loopType) {
    updateProperties(activity, <String, Object?>{
      'loopType': loopType == 'None' ? null : loopType,
    });
  }

  /// Creates a `bpmn:Conversation`, `bpmn:SubConversation`, or
  /// `bpmn:CallConversation` at [position].
  DiagramShape createConversationNode({
    String type = 'bpmn:Conversation',
    String? name,
    required DiagramPoint position,
    DiagramContainer? target,
    Map<String, Object?>? hints,
  }) {
    final shape = bpmnElementFactory.createBpmnShape(type: type);
    if (name != null && shape.businessObject is ModdleElement) {
      (shape.businessObject! as ModdleElement).set('name', name);
    }
    return createShape(shape, position, target, hints: hints);
  }
}
