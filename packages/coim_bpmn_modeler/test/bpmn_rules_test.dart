import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

void main() {
  group('BpmnRules', () {
    late HeadlessBpmnModeler modeler;

    setUp(() {
      modeler = HeadlessBpmnModeler();
      modeler.createDiagram();
    });

    tearDown(() => modeler.dispose());

    test('SequenceFlow rules match BPMN scoping and node restrictions', () {
      final root = modeler.canvas.rootElement!;
      final start = modeler.elementRegistry.get('StartEvent_1')!;
      final task1 = modeler.modeling.createTask(
        name: 'A',
        position: const DiagramPoint(300, 120),
      );
      final task2 = modeler.modeling.createTask(
        name: 'B',
        position: const DiagramPoint(500, 120),
      );
      final end = modeler.modeling.createEvent(
        type: 'bpmn:EndEvent',
        position: const DiagramPoint(700, 120),
      );

      expect(
        modeler.bpmnRules.canConnect(start, task1)?.type,
        equals('bpmn:SequenceFlow'),
      );
      expect(
        modeler.bpmnRules.canConnect(task1, task2)?.type,
        equals('bpmn:SequenceFlow'),
      );
      expect(
        modeler.bpmnRules.canConnect(task1, end)?.type,
        equals('bpmn:SequenceFlow'),
      );

      // Cannot target StartEvent or originate from EndEvent
      expect(modeler.bpmnRules.canConnect(task1, start), isNull);
      expect(modeler.bpmnRules.canConnect(end, task1), isNull);

      // SubProcess boundary isolates scope
      final sub = modeler.modeling.createSubProcess(
        position: const DiagramPoint(400, 350),
        target: root,
      );
      final subTask = modeler.modeling.createTask(
        position: const DiagramPoint(400, 350),
        target: sub,
      );
      expect(modeler.bpmnRules.canConnect(task1, subTask), isNull);
      expect(
        modeler.bpmnRules
            .canConnect(subTask, task1, targetParentOverride: sub)
            ?.type,
        equals('bpmn:SequenceFlow'),
      );
    });

    test('EventBasedGateway only connects to ReceiveTask or message/timer/conditional/signal catch', () {
      final ebg = modeler.modeling.createGateway(
        type: 'bpmn:EventBasedGateway',
        position: const DiagramPoint(250, 200),
      );
      final task = modeler.modeling.createTask(
        position: const DiagramPoint(400, 120),
      );
      final receiveTask = modeler.modeling.createTask(
        type: 'bpmn:ReceiveTask',
        position: const DiagramPoint(400, 220),
      );
      final timerCatch = modeler.modeling.createEvent(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
        position: const DiagramPoint(400, 320),
      );
      final linkCatch = modeler.modeling.createEvent(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:LinkEventDefinition',
        position: const DiagramPoint(400, 420),
      );

      expect(modeler.bpmnRules.canConnect(ebg, task), isNull);
      expect(
        modeler.bpmnRules.canConnect(ebg, receiveTask)?.type,
        equals('bpmn:SequenceFlow'),
      );
      expect(
        modeler.bpmnRules.canConnect(ebg, timerCatch)?.type,
        equals('bpmn:SequenceFlow'),
      );
      expect(modeler.bpmnRules.canConnect(ebg, linkCatch), isNull);
    });

    test('MessageFlow, DataAssociation, TextAnnotation Association, and Compensation Association rules', () {
      final poolA = modeler.modeling.createParticipant(
        position: const DiagramPoint(300, 150),
      );
      final poolB = modeler.modeling.createParticipant(
        position: const DiagramPoint(300, 450),
      );
      final taskA = modeler.modeling.createTask(
        position: const DiagramPoint(250, 150),
        target: poolA,
      );
      final taskB = modeler.modeling.createTask(
        position: const DiagramPoint(250, 450),
        target: poolB,
      );
      final dataObj = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:DataObjectReference',
      );
      modeler.modeling.createShape(
        dataObj,
        const DiagramPoint(400, 150),
        poolA,
      );
      final annotation = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:TextAnnotation',
      );
      modeler.modeling.createShape(
        annotation,
        const DiagramPoint(450, 220),
        poolA,
      );

      // Cross-pool allows MessageFlow; intra-pool uses SequenceFlow
      expect(
        modeler.bpmnRules.canConnect(taskA, taskB)?.type,
        equals('bpmn:MessageFlow'),
      );
      expect(
        modeler.bpmnRules.canConnect(dataObj, taskA)?.type,
        equals('bpmn:DataInputAssociation'),
      );
      expect(
        modeler.bpmnRules.canConnect(taskA, dataObj)?.type,
        equals('bpmn:DataOutputAssociation'),
      );
      final assoc = modeler.bpmnRules.canConnect(taskA, annotation);
      expect(assoc?.type, equals('bpmn:Association'));
      expect(assoc?.associationDirection, equals('None'));

      // Compensation boundary event -> target Activity (not its own host)
      final compBoundary = modeler.modeling.createEvent(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:CompensateEventDefinition',
        position: DiagramPoint(taskA.bounds.right, taskA.bounds.bottom),
        target: poolA,
        host: taskA,
      );
      final compTarget = modeler.modeling.createTask(
        position: const DiagramPoint(360, 200),
        target: poolA,
      );
      expect(modeler.bpmnRules.canConnect(compBoundary, taskA), isNull);
      final compAssoc = modeler.bpmnRules.canConnect(compBoundary, compTarget);
      expect(compAssoc?.type, equals('bpmn:Association'));
      expect(compAssoc?.associationDirection, equals('One'));
    });

    test('canAttach, canResize, canDrop, canCopy, and canAutoResize', () {
      final task = modeler.modeling.createTask(
        position: const DiagramPoint(300, 200),
      );
      final timerEvent = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
      );
      final errorBoundary = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:ErrorEventDefinition',
      );

      // Edge point attaches; interior center does not
      expect(
        modeler.bpmnRules.canAttach(
          timerEvent,
          task,
          null,
          DiagramPoint(task.bounds.right, task.bounds.bottom),
        ),
        equals('attach'),
      );
      expect(
        modeler.bpmnRules.canAttach(timerEvent, task, null, task.mid),
        isNull,
      );

      // Task not resizable; SubProcess >= 100x80 resizable; TextAnnotation e/w only
      expect(modeler.bpmnRules.canResize(task), isFalse);
      final sub = modeler.modeling.createSubProcess(
        position: const DiagramPoint(500, 300),
      );
      expect(
        modeler.bpmnRules.canResize(sub, const DiagramRect(0, 0, 120, 100)),
        isTrue,
      );
      expect(
        modeler.bpmnRules.canResize(sub, const DiagramRect(0, 0, 50, 50)),
        isFalse,
      );

      final annotation = modeler.elementFactory.createBpmnShape(
        type: 'bpmn:TextAnnotation',
      );
      expect(modeler.bpmnRules.canResize(annotation, null, 'e'), isTrue);
      expect(modeler.bpmnRules.canResize(annotation, null, 'n'), isFalse);

      // Error boundary event cannot be dropped directly onto Process
      expect(
        modeler.bpmnRules.canDrop(errorBoundary, modeler.canvas.rootElement),
        isFalse,
      );

      // Lane copy requires parent Participant
      final pool = modeler.modeling.createParticipant(
        position: const DiagramPoint(400, 200),
      );
      final lane = modeler.modeling.addLane(pool, 'bottom');
      expect(modeler.bpmnRules.canCopy(<DiagramElement>[lane], lane), isFalse);
      expect(
        modeler.bpmnRules.canCopy(<DiagramElement>[pool, lane], lane),
        isTrue,
      );

      // AutoResize only for Participant/Lane/SubProcess and not containing Lanes/Labels
      expect(
        modeler.bpmnRules.canAutoResize(<DiagramElement>[task], pool),
        isTrue,
      );
      expect(
        modeler.bpmnRules.canAutoResize(<DiagramElement>[lane], pool),
        isFalse,
      );
      expect(
        modeler.bpmnRules.canAutoResize(<DiagramElement>[
          task,
        ], modeler.canvas.rootElement),
        isFalse,
      );
    });
  });
}
