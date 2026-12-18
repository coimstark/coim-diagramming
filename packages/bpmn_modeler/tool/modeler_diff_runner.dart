import 'dart:convert';
import 'dart:io';

import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:diagram_core/diagram_core.dart';

void _inc(Map<String, int> map, String key) {
  map[key] = (map[key] ?? 0) + 1;
}

Map<String, int> _sortMap(Map<String, int> map) {
  final keys = map.keys.toList()..sort();
  return <String, int>{for (final k in keys) k: map[k]!};
}

List<Object?> _sortTuples(List<Object?> items) {
  final copy = List<Object?>.of(items);
  copy.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  return copy;
}

void _collectLanes(
  ModdleElement? laneSet,
  List<Map<String, Object?>> lanesOut,
  List<Object?> refsOut,
) {
  if (laneSet == null) return;
  final lanes = laneSet.get('lanes') as List<Object?>? ?? const [];
  for (final item in lanes) {
    if (item is! ModdleElement) continue;
    final refs = item.get('flowNodeRef') as List<Object?>? ?? const [];
    lanesOut.add(<String, Object?>{'flowNodeRefCount': refs.length});
    refsOut.add(
      _sortTuples(
        refs
            .whereType<ModdleElement>()
            .map((fn) {
              final n = fn.get('name') as String?;
              return <Object?>[fn.moddleType, (n == null || n.isEmpty) ? null : n];
            })
            .toList(),
      ),
    );
    _collectLanes(item.get('childLaneSet') as ModdleElement?, lanesOut, refsOut);
  }
}

void _collectContainerStats(
  ModdleElement container,
  ({
    int flowElementCategoryRefCount,
    int placeholderAssocRefs,
    int placeholderProperties,
  }) Function() getter,
  void Function(int catDelta, int assocDelta, int propDelta) addStats,
) {
  final fes = container.get('flowElements') as List<Object?>? ?? const [];
  for (final fe in fes) {
    if (fe is! ModdleElement) continue;
    if (fe.moddleDescriptor.propertiesByName.containsKey('categoryValueRef')) {
      final refs = fe.get('categoryValueRef') as List<Object?>?;
      if (refs != null && refs.isNotEmpty) {
        addStats(refs.length, 0, 0);
      }
    }
    if (fe.moddleDescriptor.propertiesByName.containsKey('properties')) {
      final props = fe.get('properties') as List<Object?>? ?? const [];
      for (final p in props) {
        if (p is ModdleElement && p.get('name') == '__targetRef_placeholder') {
          addStats(0, 0, 1);
        }
      }
    }
    if (fe.moddleDescriptor.propertiesByName
        .containsKey('dataInputAssociations')) {
      final assocs =
          fe.get('dataInputAssociations') as List<Object?>? ?? const [];
      for (final assoc in assocs) {
        if (assoc is ModdleElement) {
          final targetRef = assoc.get('targetRef');
          if (targetRef is ModdleElement &&
              targetRef.get('name') == '__targetRef_placeholder') {
            addStats(0, 1, 0);
          }
        }
      }
    }
    if (fe.instanceOf('bpmn:SubProcess')) {
      _collectContainerStats(fe, getter, addStats);
    }
  }
}

Map<String, Object?> _snapshotModeler(HeadlessBpmnModeler modeler) {
  final root = modeler.canvas.rootElement!;
  final defs = modeler.definitions!;
  final all = modeler.elementRegistry.getAll();

  final shapeCounts = <String, int>{};
  final connectionCounts = <String, int>{};
  var labelCount = 0;
  final connections = <Object?>[];
  final attachedBoundaries = <Object?>[];
  var defaultFlowsCount = 0;
  final coloredElements = <Object?>[];
  final elementInventory = <Object?>[];
  var extensionAttrCount = 0;
  var extensionElementCount = 0;
  var documentationCount = 0;
  final loopCharacteristicsTypes = <Object?>[];

  for (final el in all) {
    if (identical(el, root)) continue;
    if (el is DiagramRoot) continue;
    if (el.isLabel) {
      labelCount++;
      continue;
    }
    final bo = getBusinessObject(el);
    final di = getDi(el);
    if (el is DiagramConnection) {
      _inc(connectionCounts, el.type);
      connections.add(<Object?>[
        el.source?.type,
        el.type,
        el.target?.type,
      ]);
    } else if (el is DiagramShape) {
      _inc(shapeCounts, el.type);
      if (el.host != null) {
        final defsList = bo?.get('eventDefinitions') as List<Object?>? ?? const [];
        final firstDef = defsList.isNotEmpty && defsList.first is ModdleElement
            ? (defsList.first! as ModdleElement).moddleType
            : null;
        attachedBoundaries.add(<Object?>[el.host!.type, firstDef]);
      }
      if (bo?.get('default') != null) {
        defaultFlowsCount++;
      }
    }

    if (bo != null) {
      for (final k in bo.extensionAttrs.keys) {
        if (!k.startsWith('xmlns')) extensionAttrCount++;
      }
      final extEl = bo.get('extensionElements') as ModdleElement?;
      if (extEl != null) {
        final vals = extEl.get('values') as List<Object?>? ?? const [];
        extensionElementCount += vals.length;
      }
      final docs = bo.get('documentation') as List<Object?>?;
      if (docs != null) {
        documentationCount += docs.length;
      }
      final loop = bo.get('loopCharacteristics');
      if (loop is ModdleElement) {
        loopCharacteristicsTypes.add(<Object?>[el.type, loop.moddleType]);
      }

      bool? exp;
      if (bo.instanceOf('bpmn:SubProcess')) {
        exp = di?.get('isExpanded') == true;
      } else if (bo.instanceOf('bpmn:Participant')) {
        exp = bo.get('processRef') != null;
      }
      final bool? cancelAct = bo.instanceOf('bpmn:BoundaryEvent')
          ? bo.get('cancelActivity') != false
          : null;
      final bool? isInterr = bo.instanceOf('bpmn:StartEvent')
          ? bo.get('isInterrupting') != false
          : null;
      final bool? trigByEv = bo.instanceOf('bpmn:SubProcess')
          ? bo.get('triggeredByEvent') == true
          : null;
      final bool? forComp = bo.instanceOf('bpmn:Activity')
          ? bo.get('isForCompensation') == true
          : null;
      final bool? isHoriz =
          bo.instanceOf('bpmn:Participant') || bo.instanceOf('bpmn:Lane')
              ? di?.get('isHorizontal') != false
              : null;
      final evDefs = bo.get('eventDefinitions') as List<Object?>? ?? const [];
      final evDef = evDefs.isNotEmpty && evDefs.first is ModdleElement
          ? (evDefs.first! as ModdleElement).moddleType
          : null;
      final rawName = bo.get('name') as String?;

      elementInventory.add(<Object?>[
        el.type,
        (rawName == null || rawName.isEmpty) ? null : rawName,
        el.parent is DiagramElement ? (el.parent! as DiagramElement).type : null,
        exp,
        cancelAct,
        isInterr,
        trigByEv,
        forComp,
        isHoriz,
        evDef,
        el.incoming.length,
        el.outgoing.length,
      ]);
    }

    if (di != null) {
      final fill =
          (di.get('color:background-color') ?? di.get('bioc:fill')) as String?;
      final stroke =
          (di.get('color:border-color') ?? di.get('bioc:stroke')) as String?;
      if (fill != null || stroke != null) {
        coloredElements.add(<String, Object?>{
          'type': el.type,
          'fill': fill,
          'stroke': stroke,
        });
      }
    }
  }

  final flowElements = <Object?>[];
  final participants = <Object?>[];
  final lanes = <Map<String, Object?>>[];
  final laneFlowNodeRefs = <Object?>[];
  final rootElementTypes = <String, int>{};
  var flowElementCategoryRefCount = 0;
  var placeholderAssocRefs = 0;
  var placeholderProperties = 0;
  var categoryCount = 0;
  var categoryValueCount = 0;

  for (final re in defs.rootElements) {
    _inc(rootElementTypes, re.moddleType);
    if (re.instanceOf('bpmn:Process')) {
      _collectContainerStats(
        re,
        () => (
          flowElementCategoryRefCount: flowElementCategoryRefCount,
          placeholderAssocRefs: placeholderAssocRefs,
          placeholderProperties: placeholderProperties,
        ),
        (c, a, p) {
          flowElementCategoryRefCount += c;
          placeholderAssocRefs += a;
          placeholderProperties += p;
        },
      );
      final fes = re.get('flowElements') as List<Object?>? ?? const [];
      for (final fe in fes) {
        if (fe is ModdleElement) {
          final name = fe.get('name') as String?;
          flowElements.add(<Object?>[
            fe.moddleType,
            (name == null || name.isEmpty) ? null : name,
          ]);
        }
      }
      final laneSets = re.get('laneSets') as List<Object?>? ?? const [];
      for (final ls in laneSets) {
        if (ls is ModdleElement) _collectLanes(ls, lanes, laneFlowNodeRefs);
      }
    } else if (re.instanceOf('bpmn:Collaboration')) {
      final ps = re.get('participants') as List<Object?>? ?? const [];
      for (final p in ps) {
        if (p is ModdleElement) {
          final name = p.get('name') as String?;
          participants.add(<String, Object?>{
            'name': (name == null || name.isEmpty) ? null : name,
            'hasProcessRef': p.get('processRef') != null,
          });
        }
      }
      final mfs = re.get('messageFlows') as List<Object?>? ?? const [];
      for (final mf in mfs) {
        if (mf is ModdleElement) {
          final name = mf.get('name') as String?;
          flowElements.add(<Object?>[
            mf.moddleType,
            (name == null || name.isEmpty) ? null : name,
          ]);
        }
      }
    } else if (re.instanceOf('bpmn:Category')) {
      categoryCount++;
      final cvs = re.get('categoryValue') as List<Object?>? ?? const [];
      categoryValueCount += cvs.length;
    }
  }

  var diShapeCount = 0;
  var diEdgeCount = 0;
  final planeRootTypes = <String?>[];
  for (final d in defs.diagrams) {
    final plane = d.plane;
    planeRootTypes.add(plane?.bpmnElement?.moddleType);
    if (plane != null) {
      final seenDi = <String>{};
      for (final pe in plane.planeElement) {
        final refEl = pe.get('bpmnElement');
        final refId = (refEl is ModdleElement ? refEl.get('id') as String? : null) ??
            pe.id ??
            '';
        final diKey = '${pe.moddleType}:$refId';
        if (!seenDi.add(diKey)) {
          throw StateError(
            'Duplicate DI planeElement $diKey in plane ${plane.id}',
          );
        }
        if (pe.instanceOf('bpmndi:BPMNShape')) diShapeCount++;
        if (pe.instanceOf('bpmndi:BPMNEdge')) diEdgeCount++;
      }
    }
  }
  planeRootTypes.sort((a, b) => (a ?? '').compareTo(b ?? ''));

  return <String, Object?>{
    'rootType': root.type,
    'diagramCount': defs.diagrams.length,
    'planeRootTypes': planeRootTypes,
    'shapeCounts': _sortMap(shapeCounts),
    'connectionCounts': _sortMap(connectionCounts),
    'labelCount': labelCount,
    'flowElements': _sortTuples(flowElements),
    'elementInventory': _sortTuples(elementInventory),
    'participants': _sortTuples(participants),
    'lanes': _sortTuples(lanes),
    'laneFlowNodeRefs': _sortTuples(laneFlowNodeRefs),
    'dataInputPlaceholders': <String, int>{
      'associationRefs': placeholderAssocRefs,
      'activityProperties': placeholderProperties,
    },
    'categoryCount': categoryCount,
    'categoryValueCount': categoryValueCount,
    'flowElementCategoryRefCount': flowElementCategoryRefCount,
    'extensionAttrCount': extensionAttrCount,
    'extensionElementCount': extensionElementCount,
    'documentationCount': documentationCount,
    'loopCharacteristicsTypes': _sortTuples(loopCharacteristicsTypes),
    'rootElementTypes': _sortMap(rootElementTypes),
    'connections': _sortTuples(connections),
    'attachedBoundaries': _sortTuples(attachedBoundaries),
    'defaultFlowsCount': defaultFlowsCount,
    'coloredElements': _sortTuples(coloredElements),
    'diShapeCount': diShapeCount,
    'diEdgeCount': diEdgeCount,
  };
}

// ---- Scenarios 1-22 ----

Map<String, Object?> _runScenario1() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();

  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task = m.modeling.appendTask(
    start,
    position: const DiagramPoint(320, 120),
    name: 'Review',
  );
  final gw = m.modeling.appendGateway(
    task,
    position: const DiagramPoint(470, 120),
    name: 'OK?',
  );
  m.modeling.appendEvent(
    gw,
    position: const DiagramPoint(600, 120),
    name: 'Done',
  );
  m.modeling.updateProperties(gw, <String, Object?>{'default': gw.outgoing.first});

  final beforeUndo = _snapshotModeler(m);
  m.undo();
  final afterUndoDefault = _snapshotModeler(m);
  m.redo();
  final afterRedoDefault = _snapshotModeler(m);
  m.saveXmlSync(format: true);
  m.dispose();

  return <String, Object?>{
    'beforeUndo': beforeUndo,
    'afterUndoDefault': afterUndoDefault,
    'afterRedoDefault': afterRedoDefault,
  };
}

Map<String, Object?> _runScenario2() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();

  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  var task = m.modeling.appendTask(
    start,
    position: const DiagramPoint(320, 120),
    name: 'Handle',
  );
  final doc = m.bpmnFactory.create(
    'bpmn:Documentation',
    <String, Object?>{'text': 'Handle order'},
  );
  final loop = m.bpmnFactory.create(
    'bpmn:StandardLoopCharacteristics',
    <String, Object?>{'testBefore': true},
  );
  m.modeling.updateProperties(task, <String, Object?>{
    'documentation': <Object>[doc],
    'loopCharacteristics': loop,
  });
  m.modeling.appendEvent(
    task,
    position: const DiagramPoint(470, 120),
  );

  task = m.modeling.replaceElement(
    task,
    const BpmnReplaceTarget(type: 'bpmn:UserTask'),
  );
  task = m.modeling.replaceElement(
    task,
    const BpmnReplaceTarget(type: 'bpmn:ServiceTask'),
  );

  final snapshot = _snapshotModeler(m);
  m.dispose();
  return snapshot;
}

Map<String, Object?> _runScenario3() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();

  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  m.modeling.appendTask(start, position: const DiagramPoint(320, 120));

  final pool = m.modeling.createParticipant(
    name: 'Team A',
    position: const DiagramPoint(350, 150),
  );
  final bottomLane = m.modeling.addLane(pool, 'bottom');
  m.modeling.splitLane(bottomLane, 2);

  final withLanes = _snapshotModeler(m);

  m.modeling.removeShape(pool);
  final afterPoolDeleted = _snapshotModeler(m);
  m.dispose();

  return <String, Object?>{
    'withLanes': withLanes,
    'afterPoolDeleted': afterPoolDeleted,
  };
}

Map<String, Object?> _runScenario4() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();

  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final work = m.modeling.appendTask(
    start,
    position: const DiagramPoint(320, 120),
    name: 'Work',
  );
  final fallback = m.modeling.createTask(
    position: const DiagramPoint(480, 260),
    name: 'Fallback',
    target: start.parent,
  );

  final boundary = m.modeling.createEvent(
    type: 'bpmn:BoundaryEvent',
    eventDefinitionType: 'bpmn:TimerEventDefinition',
    position: DiagramPoint(work.bounds.right, work.bounds.bottom),
    target: work.parent,
    host: work,
  );
  final boundaryConn = m.modeling.connect(boundary, fallback);
  final extraTask = m.modeling.createTask(
    position: const DiagramPoint(640, 260),
    target: start.parent,
  );
  m.modeling.reconnectEnd(
    boundaryConn,
    extraTask,
    dockingOrWaypoints: <DiagramPoint>[
      DiagramPoint(extraTask.x, extraTask.y + extraTask.height / 2),
    ],
  );
  final attachedSnapshot = _snapshotModeler(m);

  m.modeling.removeShape(boundary);
  final afterDelete = _snapshotModeler(m);

  m.undo();
  final afterUndo = _snapshotModeler(m);
  m.dispose();

  return <String, Object?>{
    'attachedSnapshot': attachedSnapshot,
    'afterDelete': afterDelete,
    'afterUndo': afterUndo,
  };
}

Map<String, Object?> _runScenario5(String repoRoot) {
  final m = HeadlessBpmnModeler();
  final xml = File('$repoRoot/.upstream/bpmn-js/test/fixtures/bpmn/simple.bpmn')
      .readAsStringSync();
  m.importXmlSync(xml);

  final sub = m.elementRegistry.get('SubProcess_1')! as DiagramShape;
  m.modeling.updateProperties(sub, <String, Object?>{
    'name': 'Updated Sub',
    'di': <String, Object?>{
      'color:background-color': '#bbdefb',
      'color:border-color': '#000080',
    },
  });
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  m.modeling.moveElements(<DiagramElement>[start], const DiagramPoint(20, 10));
  m.saveXmlSync(format: true);

  final snapshot = _snapshotModeler(m);
  m.dispose();
  return snapshot;
}

Map<String, Object?> _runScenario6() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final rules = m.bpmnRules;
  final root = m.canvas.rootElement!;
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task1 = m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:Task'),
    const DiagramPoint(260, 120),
    root,
  );
  m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:Task'),
    const DiagramPoint(420, 120),
    root,
  );
  final end = m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:EndEvent'),
    const DiagramPoint(560, 120),
    root,
  );
  final ebg = m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:EventBasedGateway'),
    const DiagramPoint(260, 260),
    root,
  );
  final recv = m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:ReceiveTask'),
    const DiagramPoint(420, 260),
    root,
  );
  final timerCatch = m.modeling.createShape(
    m.elementFactory.createBpmnShape(
      type: 'bpmn:IntermediateCatchEvent',
      eventDefinitionType: 'bpmn:TimerEventDefinition',
    ),
    const DiagramPoint(420, 340),
    root,
  );
  final linkCatch = m.modeling.createShape(
    m.elementFactory.createBpmnShape(
      type: 'bpmn:IntermediateCatchEvent',
      eventDefinitionType: 'bpmn:LinkEventDefinition',
    ),
    const DiagramPoint(540, 340),
    root,
  );
  final sub = m.modeling.createSubProcess(
    position: const DiagramPoint(420, 500),
    target: root,
  );
  final subTask = m.modeling.createTask(
    position: const DiagramPoint(420, 500),
    target: sub,
  );
  final dataObj = m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:DataObjectReference'),
    const DiagramPoint(160, 260),
    root,
  );
  final ann = m.modeling.createShape(
    m.elementFactory.createBpmnShape(type: 'bpmn:TextAnnotation'),
    const DiagramPoint(260, 40),
    root,
  );
  final errorB = m.elementFactory.createBpmnShape(
    type: 'bpmn:BoundaryEvent',
    eventDefinitionType: 'bpmn:ErrorEventDefinition',
  );
  final timerB = m.elementFactory.createBpmnShape(
    type: 'bpmn:BoundaryEvent',
    eventDefinitionType: 'bpmn:TimerEventDefinition',
    cancelActivity: false,
  );

  String? conn(DiagramElement a, DiagramElement b) => rules.canConnect(a, b)?.type;

  final out = <String, Object?>{
    'startToTask': conn(start, task1),
    'taskToStart': conn(task1, start),
    'endToTask': conn(end, task1),
    'taskToEnd': conn(task1, end),
    'taskToSubTaskCrossScope': conn(task1, subTask),
    'ebgToTask': conn(ebg, task1),
    'ebgToRecv': conn(ebg, recv),
    'ebgToTimer': conn(ebg, timerCatch),
    'ebgToLink': conn(ebg, linkCatch),
    'dataToTask': conn(dataObj, task1),
    'taskToData': conn(task1, dataObj),
    'taskToAnn': conn(task1, ann),
    'annToData': conn(ann, dataObj),
    'attachErrorAtEdge': rules.canAttach(
      errorB,
      task1,
      null,
      DiagramPoint(task1.bounds.right, task1.bounds.bottom),
    ) ?? false,
    'attachErrorAtCenter': rules.canAttach(
      errorB,
      task1,
      null,
      task1.mid,
    ) ?? false,
    'dropErrorOnProcess': rules.canDrop(errorB, root),
    'dropTimerNonCancelingOnProcess': rules.canDrop(timerB, root),
    'resizeTask': rules.canResize(task1),
    'resizeSubValid': rules.canResize(
      sub,
      DiagramRect(sub.x, sub.y, 140, 120),
    ),
    'resizeSubTooSmall': rules.canResize(
      sub,
      DiagramRect(sub.x, sub.y, 60, 50),
    ),
    'resizeAnnEast': rules.canResize(ann, null, 'e'),
    'resizeAnnNorth': rules.canResize(ann, null, 'n'),
    'autoResizeSubProcess': rules.canAutoResize(<DiagramElement>[task1], sub),
    'autoResizeRoot': rules.canAutoResize(<DiagramElement>[task1], root),
  };
  m.dispose();
  return out;
}

Map<String, Object?> _runScenario7() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  m.modeling.appendEvent(start, position: const DiagramPoint(450, 120));
  final flow = start.outgoing.first;
  final midX = (flow.waypoints.first.x + flow.waypoints.last.x) / 2;
  final midY = (flow.waypoints.first.y + flow.waypoints.last.y) / 2;
  final midTask = m.modeling.createTask(
    position: DiagramPoint(midX, midY + 120),
    target: start.parent,
  );
  m.modeling.moveElements(
    <DiagramElement>[midTask],
    const DiagramPoint(0, -120),
    newParent: start.parent,
  );
  final afterDrop = _snapshotModeler(m);
  m.undo();
  final afterUndo = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{'afterDrop': afterDrop, 'afterUndo': afterUndo};
}

Map<String, Object?> _runScenario8() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final root = m.canvas.rootElement!;
  final task = m.modeling.createTask(
    position: const DiagramPoint(300, 200),
    target: root,
  );
  final timer = m.modeling.createEvent(
    type: 'bpmn:IntermediateCatchEvent',
    eventDefinitionType: 'bpmn:TimerEventDefinition',
    position: const DiagramPoint(500, 200),
    target: root,
  );
  m.modeling.moveElements(
    <DiagramElement>[timer],
    DiagramPoint(
      task.bounds.right - timer.mid.x,
      task.bounds.bottom - timer.mid.y,
    ),
    newParent: root,
    newHost: task,
  );
  final attached = task.attachers.first;
  final afterAttach = _snapshotModeler(m);
  m.modeling.moveElements(
    <DiagramElement>[attached],
    const DiagramPoint(140, 140),
    newParent: root,
  );
  final afterDetach = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'afterAttach': afterAttach,
    'afterDetach': afterDetach,
  };
}

Map<String, Object?> _runScenario9() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final t1 = m.modeling.appendTask(
    start,
    position: const DiagramPoint(300, 120),
    name: 'Middle',
  );
  m.modeling.appendEvent(
    t1,
    position: const DiagramPoint(460, 120),
    name: 'Finish',
  );
  m.modeling.removeShape(t1);
  final afterRemove = _snapshotModeler(m);
  m.undo();
  final afterUndo = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'afterRemove': afterRemove,
    'afterUndo': afterUndo,
  };
}

Map<String, Object?> _runScenario10() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final pool = m.modeling.createParticipant(
    position: const DiagramPoint(400, 200),
  );
  final lane2 = m.modeling.addLane(pool, 'bottom');
  m.modeling.splitLane(lane2, 2);
  final lane1 = getChildLanes(pool).firstWhere((c) => c.y < lane2.y);

  final t = m.modeling.createTask(
    name: 'TopTask',
    position: DiagramPoint(lane1.mid.x, lane1.mid.y),
    target: lane1,
  );
  final inFirstLane = _snapshotModeler(m);

  m.modeling.moveElements(
    <DiagramElement>[t],
    DiagramPoint(0, lane2.y + 30 - t.y),
    newParent: pool,
  );
  final inSecondLane = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'inFirstLane': inFirstLane,
    'inSecondLane': inSecondLane,
  };
}

Map<String, Object?> _runScenario11() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final pool = m.modeling.createParticipant(
    position: const DiagramPoint(400, 200),
  );
  final bottom = m.modeling.addLane(pool, 'bottom');
  m.modeling.resizeLane(
    bottom,
    DiagramRect(bottom.x, bottom.y - 30, bottom.width, bottom.height + 30),
    balanced: true,
  );
  final balanced = _snapshotModeler(m);

  m.modeling.resizeLane(
    bottom,
    DiagramRect(bottom.x, bottom.y, bottom.width, bottom.height + 40),
    balanced: false,
  );
  final spaced = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{'balanced': balanced, 'spaced': spaced};
}

Map<String, Object?> _runScenario12() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final t = m.modeling.appendTask(start, position: const DiagramPoint(320, 120));
  final sub = m.modeling.replaceElement(
    t,
    const BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
  );
  final expandedSnap = _snapshotModeler(m);

  m.modeling.toggleCollapse(sub);
  final collapsedSnap = _snapshotModeler(m);

  m.switchToPlane(sub.id);
  final planeActiveRootType = m.activePlane!.type;
  final subPlane = m.activePlane!;
  final subStart = subPlane.children
      .whereType<DiagramShape>()
      .firstWhere((c) => c.type == 'bpmn:StartEvent');
  m.modeling.appendTask(
    subStart,
    position: DiagramPoint(subStart.x + 120, subStart.y + 18),
  );
  final afterEditInPlane = _snapshotModeler(m);

  m.drillUp();
  m.modeling.toggleCollapse(sub);
  final reExpandedSnap = _snapshotModeler(m);
  m.dispose();

  return <String, Object?>{
    'expandedSnap': expandedSnap,
    'collapsedSnap': collapsedSnap,
    'planeActiveRootType': planeActiveRootType,
    'afterEditInPlane': afterEditInPlane,
    'reExpandedSnap': reExpandedSnap,
  };
}

Map<String, Object?> _runScenario13() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final sub = m.modeling.createSubProcess(
    isExpanded: true,
    position: const DiagramPoint(400, 200),
    target: start.parent,
  );
  m.modeling.createTask(
    name: 'Inner',
    position: const DiagramPoint(400, 200),
    target: sub,
  );
  m.modeling.createEvent(
    type: 'bpmn:EndEvent',
    position: const DiagramPoint(680, 200),
    target: start.parent,
  );
  m.modeling.connect(start, sub);
  m.modeling.toggleCollapse(sub);
  final snap = _snapshotModeler(m);
  m.dispose();
  return snap;
}

Map<String, Object?> _runScenario14() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final p1 = m.modeling.createParticipant(
    name: 'Sender',
    position: const DiagramPoint(400, 150),
  );
  final p2 = m.modeling.createParticipant(
    name: 'Receiver',
    position: const DiagramPoint(400, 450),
  );
  final t1 = m.modeling.createTask(
    position: const DiagramPoint(350, 150),
    target: p1,
  );
  final t2 = m.modeling.createTask(
    position: const DiagramPoint(350, 450),
    target: p2,
  );
  m.modeling.connect(t1, t2);
  final beforeCollapse = _snapshotModeler(m);

  m.modeling.replaceElement(
    p2,
    const BpmnReplaceTarget(type: 'bpmn:Participant', isExpanded: false),
  );
  final afterCollapse = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'beforeCollapse': beforeCollapse,
    'afterCollapse': afterCollapse,
  };
}

Map<String, Object?> _runScenario15() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final ebg = m.modeling.appendGateway(
    start,
    type: 'bpmn:EventBasedGateway',
    position: const DiagramPoint(280, 120),
  );
  final recv = m.modeling.createTask(
    type: 'bpmn:ReceiveTask',
    position: const DiagramPoint(440, 120),
    target: start.parent,
  );
  m.modeling.createEvent(
    type: 'bpmn:BoundaryEvent',
    eventDefinitionType: 'bpmn:TimerEventDefinition',
    position: DiagramPoint(recv.bounds.right, recv.bounds.bottom),
    target: recv.parent,
    host: recv,
  );
  m.modeling.connect(ebg, recv);
  final snap = _snapshotModeler(m);
  m.dispose();
  return snap;
}

Map<String, Object?> _runScenario16() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task = m.modeling.appendTask(
    start,
    position: const DiagramPoint(340, 120),
    name: 'Process Order',
  );
  final dataObj = m.elementFactory.createBpmnShape(
    type: 'bpmn:DataObjectReference',
  );
  m.modeling.createShape(
    dataObj,
    const DiagramPoint(340, 260),
    start.parent,
  );
  m.modeling.updateLabel(dataObj, 'OrderForm');
  final inAssoc = m.modeling.connect(dataObj, task);
  final withDataIn = _snapshotModeler(m);

  final saved = m.saveXmlSync(format: true);
  final m2 = HeadlessBpmnModeler()..importXmlSync(saved.xml);
  final reimportedSnap = _snapshotModeler(m2);
  m2.dispose();

  m.modeling.removeConnection(inAssoc);
  final afterDelete = _snapshotModeler(m);
  m.undo();
  final afterUndo = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'withDataIn': withDataIn,
    'reimportedSnap': reimportedSnap,
    'afterDelete': afterDelete,
    'afterUndo': afterUndo,
  };
}

Map<String, Object?> _runScenario17() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  m.modeling.createParticipant(position: const DiagramPoint(400, 150));
  final ds = m.elementFactory.createBpmnShape(
    type: 'bpmn:DataStoreReference',
  );
  m.modeling.createShape(
    ds,
    const DiagramPoint(750, 150),
    m.canvas.rootElement,
  );
  m.modeling.updateLabel(ds, 'MainDB');
  final snap = _snapshotModeler(m);
  m.dispose();
  return snap;
}

Map<String, Object?> _runScenario18() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task = m.modeling.appendTask(
    start,
    position: const DiagramPoint(300, 120),
  );
  final compB = m.modeling.createEvent(
    type: 'bpmn:BoundaryEvent',
    eventDefinitionType: 'bpmn:CompensateEventDefinition',
    position: DiagramPoint(task.x + 20, task.bounds.bottom),
    target: task.parent,
    host: task,
  );
  final undo1 = m.modeling.createTask(
    name: 'Rollback1',
    position: const DiagramPoint(300, 260),
    target: start.parent,
  );
  final undo2 = m.modeling.createTask(
    name: 'Rollback2',
    position: const DiagramPoint(460, 260),
    target: start.parent,
  );
  final assoc = m.modeling.connect(compB, undo1);
  final linkedFirst = _snapshotModeler(m);
  m.modeling.reconnectEnd(
    assoc,
    undo2,
    dockingOrWaypoints: <DiagramPoint>[DiagramPoint(undo2.mid.x, undo2.y)],
  );
  final afterReconnect = _snapshotModeler(m);
  m.modeling.removeConnection(assoc);
  final afterDelete = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'linkedFirst': linkedFirst,
    'afterReconnect': afterReconnect,
    'afterDelete': afterDelete,
  };
}

Map<String, Object?> _runScenario19() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final task = m.modeling.appendTask(
    start,
    position: const DiagramPoint(320, 120),
    name: 'GroupedTask',
  );
  final group = m.elementFactory.createBpmnShape(type: 'bpmn:Group');
  m.modeling.createShape(group, task.mid, start.parent);
  m.modeling.updateLabel(group, 'AuditScope');
  final withGroup = _snapshotModeler(m);
  m.modeling.removeShape(group);
  final afterRemove = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'withGroup': withGroup,
    'afterRemove': afterRemove,
  };
}

Map<String, Object?> _runScenario20() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  var start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  start = m.modeling.replaceElement(
    start,
    const BpmnReplaceTarget(
      type: 'bpmn:StartEvent',
      eventDefinitionType: 'bpmn:MessageEventDefinition',
    ),
  );
  var gw = m.modeling.createGateway(
    position: const DiagramPoint(300, 120),
    target: start.parent,
  );
  gw = m.modeling.replaceElement(
    gw,
    const BpmnReplaceTarget(type: 'bpmn:ParallelGateway'),
  );
  gw = m.modeling.replaceElement(
    gw,
    const BpmnReplaceTarget(type: 'bpmn:InclusiveGateway'),
  );
  gw = m.modeling.replaceElement(
    gw,
    const BpmnReplaceTarget(type: 'bpmn:EventBasedGateway'),
  );

  var task = m.modeling.createTask(
    position: const DiagramPoint(460, 120),
    target: start.parent,
  );
  task = m.modeling.replaceElement(
    task,
    const BpmnReplaceTarget(type: 'bpmn:SendTask'),
  );
  task = m.modeling.replaceElement(
    task,
    const BpmnReplaceTarget(type: 'bpmn:BusinessRuleTask'),
  );
  task = m.modeling.replaceElement(
    task,
    const BpmnReplaceTarget(type: 'bpmn:CallActivity'),
  );
  task = m.modeling.replaceElement(
    task,
    const BpmnReplaceTarget(type: 'bpmn:AdHocSubProcess', isExpanded: true),
  );

  var end = m.modeling.createEvent(
    type: 'bpmn:EndEvent',
    position: const DiagramPoint(700, 120),
    target: start.parent,
  );
  end = m.modeling.replaceElement(
    end,
    const BpmnReplaceTarget(
      type: 'bpmn:EndEvent',
      eventDefinitionType: 'bpmn:TerminateEventDefinition',
    ),
  );

  final snap = _snapshotModeler(m);
  m.dispose();
  return snap;
}

Map<String, Object?> _runScenario21() {
  final m = HeadlessBpmnModeler();
  m.createDiagram();
  final start = m.elementRegistry.get('StartEvent_1')! as DiagramShape;
  final t = m.modeling.appendTask(
    start,
    position: const DiagramPoint(300, 120),
    name: 'CopyMe',
  );
  final gw = m.modeling.appendGateway(
    t,
    position: const DiagramPoint(450, 120),
    name: 'Branch',
  );
  final end = m.modeling.appendEvent(
    gw,
    position: const DiagramPoint(600, 120),
  );
  m.modeling.updateProperties(gw, <String, Object?>{'default': gw.outgoing.first.businessObject});

  m.copyPaste.copy(<DiagramElement>[t, gw, end]);
  m.copyPaste.paste(
    parent: start.parent!,
    position: const DiagramPoint(380, 340),
  );
  final afterPaste = _snapshotModeler(m);
  m.undo();
  final afterUndo = _snapshotModeler(m);
  m.dispose();
  return <String, Object?>{
    'afterPaste': afterPaste,
    'afterUndo': afterUndo,
  };
}

double Function() _makePrng(int seed) {
  var state = seed & 0xFFFFFFFF;
  return () {
    state = (state * 1664525 + 1013904223) & 0xFFFFFFFF;
    return state / 4294967296.0;
  };
}

Map<String, Object?> _runScenario22() {
  const seeds = <int>[101, 202, 303];
  final traces = <String, Object?>{};

  for (final seed in seeds) {
    final rand = _makePrng(seed);
    final m = HeadlessBpmnModeler();
    m.createDiagram();

    DiagramContainer root() => m.elementRegistry.get('Process_1')! as DiagramContainer;
    final shapes = <DiagramShape>[
      m.elementRegistry.get('StartEvent_1')! as DiagramShape,
    ];

    for (var step = 0; step < 12; step++) {
      final choice = (rand() * 4).floor();
      final anchor = shapes[(rand() * shapes.length).floor()];
      if (choice == 0 && anchor.type != 'bpmn:EndEvent') {
        const types = <String>[
          'bpmn:Task',
          'bpmn:UserTask',
          'bpmn:ServiceTask',
          'bpmn:ExclusiveGateway',
        ];
        final targetType = types[(rand() * types.length).floor()];
        final newShape = m.elementFactory.createBpmnShape(type: targetType);
        final created = m.modeling.appendShape(
          anchor,
          newShape,
          DiagramPoint(240 + step * 90.0, 120 + (step % 3) * 80.0),
        );
        m.modeling.updateLabel(created, 'Step_${seed}_$step');
        shapes.add(created);
      } else if (choice == 1) {
        m.modeling.updateLabel(anchor, 'Renamed_$step');
      } else if (choice == 2 && anchor.type == 'bpmn:Task') {
        final rep = m.modeling.replaceElement(
          anchor,
          const BpmnReplaceTarget(type: 'bpmn:ScriptTask'),
        );
        final idx = shapes.indexOf(anchor);
        if (idx != -1) shapes[idx] = rep;
      } else {
        final created = m.modeling.createTask(
          position: DiagramPoint(220 + step * 80.0, 340.0),
          target: root(),
        );
        m.modeling.updateLabel(created, 'Free_${seed}_$step');
        shapes.add(created);
      }
    }

    final endSnap = _snapshotModeler(m);
    m.undo();
    m.undo();
    final afterUndo2 = _snapshotModeler(m);
    m.redo();
    m.redo();
    final afterRedo2 = _snapshotModeler(m);

    final saved = m.saveXmlSync(format: true);
    final reimp = HeadlessBpmnModeler()..importXmlSync(saved.xml);
    final reimported = _snapshotModeler(reimp);
    reimp.dispose();
    m.dispose();

    traces['seed_$seed'] = <String, Object?>{
      'endSnap': endSnap,
      'afterUndo2': afterUndo2,
      'afterRedo2': afterRedo2,
      'reimported': reimported,
    };
  }

  return traces;
}

void main(List<String> args) {
  final repoRoot = args.isNotEmpty ? args.first : Directory.current.path;
  final results = <String, Object?>{
    'append_label_undo_redo': _runScenario1(),
    'replace_morph_preserve': _runScenario2(),
    'collaboration_lanes_lifecycle': _runScenario3(),
    'boundary_attach_and_reconnect': _runScenario4(),
    'import_complex_mutate_save': _runScenario5(repoRoot),
    'rules_rejection_matrix': _runScenario6(),
    'drop_on_flow_insert_and_undo': _runScenario7(),
    'attach_and_detach_intermediate_events': _runScenario8(),
    'remove_element_flow_stitching': _runScenario9(),
    'lane_flow_node_refs_and_nested_lanes': _runScenario10(),
    'lane_resize_balanced_and_space': _runScenario11(),
    'subprocess_collapse_expand_drilldown': _runScenario12(),
    'subprocess_collapse_connection_reconnect': _runScenario13(),
    'participant_collapse_message_flow_reconnect': _runScenario14(),
    'event_based_gateway_and_receive_task': _runScenario15(),
    'data_object_and_data_input_output_associations': _runScenario16(),
    'data_store_collaboration_reparenting': _runScenario17(),
    'compensation_boundary_lifecycle': _runScenario18(),
    'group_category_value_refs': _runScenario19(),
    'replace_morph_all_categories': _runScenario20(),
    'copy_paste_connected_subgraph': _runScenario21(),
    'seeded_randomized_command_sequences': _runScenario22(),
  };
  stdout.write(const JsonEncoder.withIndent('  ').convert(results));
}
