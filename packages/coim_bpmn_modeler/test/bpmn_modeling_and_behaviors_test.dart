import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

final class _RecordingExtensionModule implements DiagramModule {
  int initCount = 0;

  @override
  void register(DiagramServices services) {
    services.registerNamed('customMarker', 'active');
  }

  @override
  void initialize(DiagramServices services) {
    initCount++;
  }
}

void main() {
  group('BpmnModeling, behaviors & undo/redo', () {
    late HeadlessBpmnModeler modeler;

    setUp(() {
      modeler = HeadlessBpmnModeler();
      modeler.createDiagram();
    });

    tearDown(() => modeler.dispose());

    test('create, append, label update, property rename, color, and full undo/redo', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final reviewTask = modeler.modeling.appendTask(
        start,
        name: 'Review Document',
      );
      final gateway = modeler.modeling.appendGateway(
        reviewTask,
        name: 'Approved?',
      );
      final approveTask = modeler.modeling.appendTask(
        gateway,
        type: 'bpmn:UserTask',
        name: 'Publish',
      );
      final end = modeler.modeling.appendEvent(approveTask, name: 'Done');

      expect(start.outgoing, hasLength(1));
      final flow = start.outgoing.first;
      expect(isBpmn(flow, 'bpmn:SequenceFlow'), isTrue);
      expect(
        getBusinessObject(flow)!.get('sourceRef'),
        equals(getBusinessObject(start)),
      );
      expect(
        getBusinessObject(flow)!.get('targetRef'),
        equals(getBusinessObject(reviewTask)),
      );

      // External label created on gateway & end event
      expect(gateway.label, isNotNull);
      expect(getLabel(gateway), equals('Approved?'));
      expect(end.label, isNotNull);

      // Update gateway default flow & rename ID
      final outFlow = gateway.outgoing.first;
      modeler.modeling.updateProperties(gateway, <String, Object?>{
        'default': outFlow,
      });
      expect(
        getBusinessObject(gateway)!.get('default'),
        equals(getBusinessObject(outFlow)),
      );

      modeler.modeling.updateProperties(reviewTask, <String, Object?>{
        'id': 'Task_Review',
      });
      expect(modeler.elementRegistry.get('Task_Review'), same(reviewTask));

      // Clear external label removes DiagramLabel shape
      modeler.modeling.updateLabel(gateway, '');
      expect(gateway.label, isNull);

      // Colors (fill & stroke on shape, border-only on connection)
      modeler.modeling.setColor(
        <DiagramElement>[reviewTask, flow],
        fill: '#bbdefb',
        stroke: 'navy',
      );
      expect(getFillColor(reviewTask), equals('#bbdefb'));
      expect(getStrokeColor(reviewTask), equals('#000080'));
      expect(getFillColor(flow), isNull);
      expect(getStrokeColor(flow), equals('#000080'));

      // Undo color -> restore defaults
      modeler.undo();
      expect(getFillColor(reviewTask), isNull);
      expect(getStrokeColor(reviewTask), isNull);

      // Undo label clear -> restores gateway label
      modeler.undo();
      expect(gateway.label, isNotNull);
      expect(getLabel(gateway), equals('Approved?'));

      // Undo ID rename -> restores original ID
      final renamedId = reviewTask.id;
      modeler.undo();
      expect(renamedId, equals('Task_Review'));
      expect(modeler.elementRegistry.get('Task_Review'), isNull);

      // Redo everything cleanly
      while (modeler.canRedo) {
        modeler.redo();
      }
      expect(modeler.elementRegistry.get('Task_Review'), same(reviewTask));
      expect(getFillColor(reviewTask), equals('#bbdefb'));
    });

    test(
      'Process <-> Collaboration morphing when creating/deleting Participant',
      () {
        final start =
            modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
        final task = modeler.modeling.appendTask(start, name: 'Work');

        expect(isBpmn(modeler.canvas.rootElement, 'bpmn:Process'), isTrue);

        final pool = modeler.modeling.createParticipant(
          name: 'Team A',
          position: const DiagramPoint(300, 150),
        );

        expect(
          isBpmn(modeler.canvas.rootElement, 'bpmn:Collaboration'),
          isTrue,
        );
        expect(task.parent, same(pool));
        expect(start.parent, same(pool));
        expect(getBusinessObject(pool)!.get('processRef'), isNotNull);

        // Undo removes participant and restores Process root
        modeler.undo();
        expect(isBpmn(modeler.canvas.rootElement, 'bpmn:Process'), isTrue);
        expect(task.parent, same(modeler.canvas.rootElement));

        // Redo restores Collaboration + Participant
        modeler.redo();
        expect(
          isBpmn(modeler.canvas.rootElement, 'bpmn:Collaboration'),
          isTrue,
        );

        // Deleting the last Participant explicitly converts Collaboration -> Process
        final currentPool = modeler.elementRegistry
            .getAll()
            .whereType<DiagramShape>()
            .firstWhere((e) => isBpmn(e, 'bpmn:Participant'));
        modeler.modeling.removeShape(currentPool);
        expect(isBpmn(modeler.canvas.rootElement, 'bpmn:Process'), isTrue);
      },
    );

    test('Lane add, split, resize, delete and flowNodeRef synchronization', () {
      final pool = modeler.modeling.createParticipant(
        name: 'Org',
        position: const DiagramPoint(400, 250),
      );
      final bottomLane = modeler.modeling.addLane(pool, 'bottom');
      final lanes = getChildLanes(pool);
      expect(lanes, hasLength(2));

      final task = modeler.modeling.createTask(
        name: 'Inside Top',
        position: DiagramPoint(lanes.first.mid.x, lanes.first.mid.y),
        target: lanes.first,
      );

      final taskLanes = (getBusinessObject(task)!.get('lanes') as List<Object?>)
          .cast<ModdleElement>();
      expect(taskLanes, contains(getBusinessObject(lanes.first)));

      // Move task into bottom lane -> flowNodeRef switches to bottom lane
      final deltaY = bottomLane.mid.y - task.mid.y;
      modeler.modeling.moveElements(
        <DiagramElement>[task],
        DiagramPoint(0, deltaY),
        newParent: bottomLane,
      );
      final updatedLanes = (getBusinessObject(
        task,
      )!.get('lanes') as List<Object?>).cast<ModdleElement>();
      expect(updatedLanes, contains(getBusinessObject(bottomLane)));
      expect(updatedLanes, isNot(contains(getBusinessObject(lanes.first))));

      // Split bottom lane into 2 sub-lanes
      modeler.modeling.splitLane(bottomLane, 2);
      expect(getChildLanes(bottomLane), hasLength(2));

      // Delete first sub-lane -> remaining sub-lane compensates bounds
      final subLanes = getChildLanes(bottomLane);
      final secondSub = subLanes[1];
      final oldHeight = secondSub.height;
      modeler.modeling.removeShape(subLanes[0]);
      expect(secondSub.height, greaterThan(oldHeight));
    });

    test('DropOnFlowBehavior inserts Task onto SequenceFlow', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final end = modeler.modeling.appendEvent(
        start,
        position: const DiagramPoint(450, 120),
      );
      final flow = start.outgoing.first;
      expect(flow.target, same(end));

      final midPos = DiagramPoint(
        (flow.waypoints.first.x + flow.waypoints.last.x) / 2,
        (flow.waypoints.first.y + flow.waypoints.last.y) / 2,
      );
      final midTask = modeler.modeling.createTask(
        name: 'Inserted',
        position: DiagramPoint(midPos.x, midPos.y + 120),
      );
      modeler.modeling.moveElements(
        <DiagramElement>[midTask],
        const DiagramPoint(0, -120),
        newParent: modeler.canvas.rootElement,
      );

      expect(flow.target, same(midTask));
      expect(midTask.outgoing, hasLength(1));
      expect(midTask.outgoing.first.target, same(end));
    });

    test('BpmnReplace morphs Task -> Expanded SubProcess (auto StartEvent) & toggles collapse', () {
      final start =
          modeler.elementRegistry.get('StartEvent_1')! as DiagramShape;
      final task = modeler.modeling.appendTask(start, name: 'Do Work');

      final sub = modeler.modeling.replaceElement(
        task,
        const BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
      );

      expect(isBpmn(sub, 'bpmn:SubProcess'), isTrue);
      expect(isExpanded(sub), isTrue);
      expect(sub.collapsed, isFalse);
      // SubProcessStartEventBehavior automatically adds a StartEvent inside
      final innerStart = sub.children
          .whereType<DiagramShape>()
          .where((c) => isBpmn(c, 'bpmn:StartEvent'))
          .toList();
      expect(innerStart, hasLength(1));

      // Collapse and expand toggle (SubProcessPlaneBehavior moves children to drilldown plane)
      modeler.modeling.toggleCollapse(sub);
      expect(sub.collapsed, isTrue);
      expect(isExpanded(sub), isFalse);
      expect(modeler.diagrams, hasLength(2));
      final planeRoot =
          modeler.elementRegistry.get('${sub.id}_plane') as DiagramRoot?;
      expect(planeRoot, isNotNull);
      expect(innerStart.first.parent, same(planeRoot));
      expect(innerStart.first.hidden, isFalse);

      modeler.modeling.toggleCollapse(sub);
      expect(sub.collapsed, isFalse);
      expect(isExpanded(sub), isTrue);
      expect(modeler.diagrams, hasLength(1));
      expect(innerStart.first.parent, same(sub));
      expect(innerStart.first.hidden, isFalse);
    });

    test('AttachEventBehavior, DetachEventBehavior, CreateDataObjectBehavior, CompensateBoundary', () {
      final task = modeler.modeling.createTask(
        name: 'Host',
        position: const DiagramPoint(300, 200),
      );
      final timer = modeler.modeling.createEvent(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
        position: const DiagramPoint(500, 200),
      );

      // Move onto host edge with newHost -> attaches as BoundaryEvent
      modeler.modeling.moveElements(
        <DiagramElement>[timer],
        DiagramPoint(
          task.bounds.right - timer.mid.x,
          task.bounds.bottom - timer.mid.y,
        ),
        newParent: modeler.canvas.rootElement,
        newHost: task,
      );

      final attached = task.attachers.single;
      expect(isBpmn(attached, 'bpmn:BoundaryEvent'), isTrue);
      expect(hasEventDefinition(attached, 'bpmn:TimerEventDefinition'), isTrue);

      // Detach onto canvas -> morphs back to IntermediateCatchEvent
      modeler.modeling.moveElements(
        <DiagramElement>[attached],
        const DiagramPoint(150, 150),
        newParent: modeler.canvas.rootElement,
      );
      expect(task.attachers, isEmpty);
      final detached = modeler.elementRegistry
          .getAll()
          .whereType<DiagramShape>()
          .firstWhere(
            (e) =>
                !e.isLabel && e.id == attached.id ||
                (!e.isLabel && isBpmn(e, 'bpmn:IntermediateCatchEvent')),
          );
      expect(isBpmn(detached, 'bpmn:IntermediateCatchEvent'), isTrue);

      // CreateDataObjectBehavior auto-populates dataObjectRef
      final dataObjRef = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:DataObjectReference',
      );
      modeler.modeling.createShape(
        dataObjRef,
        const DiagramPoint(200, 350),
        modeler.canvas.rootElement,
      );
      expect(getBusinessObject(dataObjRef)!.get('dataObjectRef'), isNotNull);

      // CompensateBoundaryEventBehavior toggles isForCompensation on target
      final compBoundary = modeler.modeling.createEvent(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:CompensateEventDefinition',
        position: DiagramPoint(task.bounds.left, task.bounds.bottom),
        host: task,
      );
      final compTarget = modeler.modeling.createTask(
        position: const DiagramPoint(180, 260),
      );
      final compAssoc = modeler.modeling.connect(compBoundary, compTarget);
      expect(getBusinessObject(compTarget)!.get('isForCompensation'), isTrue);
      modeler.modeling.removeConnection(compAssoc);
      expect(getBusinessObject(compTarget)!.get('isForCompensation'), isFalse);
    });

    test('supports custom DiagramModule extension registration', () {
      final ext = _RecordingExtensionModule();
      final customModeler = HeadlessBpmnModeler(modules: <DiagramModule>[ext]);
      addTearDown(customModeler.dispose);

      expect(ext.initCount, equals(1));
      expect(
        customModeler.services.tryGetByName<String>('customMarker'),
        equals('active'),
      );
    });
  });
}
