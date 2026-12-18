import 'dart:io';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

class _RuleExpressionEvaluator implements BpmnExpressionEvaluator {
  _RuleExpressionEvaluator(this.resultsByExpression);

  final Map<String, bool> resultsByExpression;

  @override
  bool? evaluateCondition({
    required DiagramElement gatewayElement,
    required DiagramConnection flowElement,
    required String conditionExpression,
    required TokenScope scope,
  }) => resultsByExpression[conditionExpression.trim()];
}

void main() {
  group('BpmnTokenSimulator', () {
    test(
      'linear flow completes and respects pauseAtTasks + signal + reset',
      () async {
        const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="Start_1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:task id="Task_1" name="Manual Step">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
    </bpmn:task>
    <bpmn:endEvent id="End_1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="Start_1" targetRef="Task_1" />
    <bpmn:sequenceFlow id="F2" sourceRef="Task_1" targetRef="End_1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Process_1">
      <bpmndi:BPMNShape id="Start_1_di" bpmnElement="Start_1"><dc:Bounds x="100" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_1_di" bpmnElement="Task_1"><dc:Bounds x="200" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_1_di" bpmnElement="End_1"><dc:Bounds x="360" y="100" width="36" height="36" /></bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

        final modeler = HeadlessBpmnModeler();
        await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);

        final sim = BpmnTokenSimulator(modeler, pauseAtTasks: true);
        final snapshots = <BpmnSimulationSnapshot>[];
        sim.addListener(snapshots.add);

        sim.triggerStart(modeler.elementRegistry.get('Start_1')!);
        sim.runUntilIdle();

        expect(sim.snapshot.activeElementIds, contains('Task_1'));
        expect(sim.snapshot.isRunning, isTrue);

        sim.pause();
        expect(sim.snapshot.isPaused, isTrue);
        sim.resume();
        expect(sim.snapshot.isPaused, isFalse);

        expect(sim.signal(modeler.elementRegistry.get('Task_1')!), isTrue);
        sim.runUntilIdle();

        expect(sim.snapshot.activeElementIds, isEmpty);
        expect(
          sim.snapshot.completedElementIds,
          containsAll(<String>['Start_1', 'Task_1', 'End_1']),
        );
        expect(sim.snapshot.isRunning, isFalse);
        expect(snapshots, isNotEmpty);

        sim.reset();
        expect(sim.snapshot.stepCount, 0);
        expect(sim.snapshot.completedElementIds, isEmpty);
        expect(sim.snapshot.trace, isEmpty);
      },
    );

    test('exclusive gateway respects setGatewayChoice and parallel join waits for all branches', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F_Start</bpmn:outgoing></bpmn:startEvent>
    <bpmn:parallelGateway id="PG_Fork"><bpmn:incoming>F_Start</bpmn:incoming><bpmn:outgoing>F_B1</bpmn:outgoing><bpmn:outgoing>F_B2</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:userTask id="T_B1" name="Branch 1"><bpmn:incoming>F_B1</bpmn:incoming><bpmn:outgoing>F_J1</bpmn:outgoing></bpmn:userTask>
    <bpmn:userTask id="T_B2" name="Branch 2"><bpmn:incoming>F_B2</bpmn:incoming><bpmn:outgoing>F_J2</bpmn:outgoing></bpmn:userTask>
    <bpmn:parallelGateway id="PG_Join"><bpmn:incoming>F_J1</bpmn:incoming><bpmn:incoming>F_J2</bpmn:incoming><bpmn:outgoing>F_ToXor</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:exclusiveGateway id="XOR_1" default="F_Low"><bpmn:incoming>F_ToXor</bpmn:incoming><bpmn:outgoing>F_High</bpmn:outgoing><bpmn:outgoing>F_Low</bpmn:outgoing></bpmn:exclusiveGateway>
    <bpmn:endEvent id="End_High"><bpmn:incoming>F_High</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="End_Low"><bpmn:incoming>F_Low</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F_Start" sourceRef="S1" targetRef="PG_Fork" />
    <bpmn:sequenceFlow id="F_B1" sourceRef="PG_Fork" targetRef="T_B1" />
    <bpmn:sequenceFlow id="F_B2" sourceRef="PG_Fork" targetRef="T_B2" />
    <bpmn:sequenceFlow id="F_J1" sourceRef="T_B1" targetRef="PG_Join" />
    <bpmn:sequenceFlow id="F_J2" sourceRef="T_B2" targetRef="PG_Join" />
    <bpmn:sequenceFlow id="F_ToXor" sourceRef="PG_Join" targetRef="XOR_1" />
    <bpmn:sequenceFlow id="F_High" sourceRef="XOR_1" targetRef="End_High" />
    <bpmn:sequenceFlow id="F_Low" sourceRef="XOR_1" targetRef="End_Low" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1"><bpmndi:BPMNPlane id="P1" bpmnElement="Process_1" /></bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);

      final sim = BpmnTokenSimulator(modeler, pauseAtTasks: true);
      sim.setGatewayChoice('XOR_1', 'F_High');
      sim.triggerStart(modeler.elementRegistry.get('S1')!);
      sim.runUntilIdle();

      expect(
        sim.snapshot.activeElementIds,
        containsAll(<String>['T_B1', 'T_B2']),
      );

      // Signal only first branch -> join must wait
      sim.signal(modeler.elementRegistry.get('T_B1')!);
      sim.runUntilIdle();
      expect(sim.snapshot.completedElementIds, isNot(contains('End_High')));
      expect(sim.snapshot.activeElementIds, contains('T_B2'));

      // Signal second branch -> join fires and XOR routes to End_High
      sim.signal(modeler.elementRegistry.get('T_B2')!);
      sim.runUntilIdle();
      expect(sim.snapshot.completedElementIds, contains('End_High'));
      expect(sim.snapshot.completedElementIds, isNot(contains('End_Low')));
    });

    test('event-based gateway activates selected catch branch and cancels siblings', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:eventBasedGateway id="EBG_1">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
      <bpmn:outgoing>F3</bpmn:outgoing>
    </bpmn:eventBasedGateway>
    <bpmn:intermediateCatchEvent id="Catch_Msg">
      <bpmn:incoming>F2</bpmn:incoming>
      <bpmn:outgoing>F4</bpmn:outgoing>
      <bpmn:messageEventDefinition id="M1" />
    </bpmn:intermediateCatchEvent>
    <bpmn:intermediateCatchEvent id="Catch_Timer">
      <bpmn:incoming>F3</bpmn:incoming>
      <bpmn:outgoing>F5</bpmn:outgoing>
      <bpmn:timerEventDefinition id="T1" />
    </bpmn:intermediateCatchEvent>
    <bpmn:endEvent id="E_Msg"><bpmn:incoming>F4</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_Timer"><bpmn:incoming>F5</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="EBG_1" />
    <bpmn:sequenceFlow id="F2" sourceRef="EBG_1" targetRef="Catch_Msg" />
    <bpmn:sequenceFlow id="F3" sourceRef="EBG_1" targetRef="Catch_Timer" />
    <bpmn:sequenceFlow id="F4" sourceRef="Catch_Msg" targetRef="E_Msg" />
    <bpmn:sequenceFlow id="F5" sourceRef="Catch_Timer" targetRef="E_Timer" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1"><bpmndi:BPMNPlane id="P1" bpmnElement="Process_1" /></bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);

      final sim = BpmnTokenSimulator(modeler);
      sim.triggerStart(modeler.elementRegistry.get('S1')!);
      sim.runUntilIdle();

      expect(sim.snapshot.activeElementIds, contains('EBG_1'));

      expect(sim.signal(modeler.elementRegistry.get('Catch_Timer')!), isTrue);
      sim.runUntilIdle();

      expect(sim.snapshot.completedElementIds, contains('E_Timer'));
      expect(sim.snapshot.completedElementIds, isNot(contains('E_Msg')));
      expect(sim.signal(modeler.elementRegistry.get('Catch_Msg')!), isFalse);
    });

    test(
      'boundary interrupting & non-interrupting events behave faithfully',
      () async {
        const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:userTask id="Task_Host" name="Wait">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:boundaryEvent id="Boundary_NonInt" cancelActivity="false" attachedToRef="Task_Host">
      <bpmn:outgoing>F_NI</bpmn:outgoing>
      <bpmn:timerEventDefinition id="Timer_NI" />
    </bpmn:boundaryEvent>
    <bpmn:boundaryEvent id="Boundary_Int" cancelActivity="true" attachedToRef="Task_Host">
      <bpmn:outgoing>F_I</bpmn:outgoing>
      <bpmn:errorEventDefinition id="Err_I" />
    </bpmn:boundaryEvent>
    <bpmn:endEvent id="E_Normal"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_NI"><bpmn:incoming>F_NI</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_I"><bpmn:incoming>F_I</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="Task_Host" />
    <bpmn:sequenceFlow id="F2" sourceRef="Task_Host" targetRef="E_Normal" />
    <bpmn:sequenceFlow id="F_NI" sourceRef="Boundary_NonInt" targetRef="E_NI" />
    <bpmn:sequenceFlow id="F_I" sourceRef="Boundary_Int" targetRef="E_I" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Process_1">
      <bpmndi:BPMNShape id="Task_Host_di" bpmnElement="Task_Host"><dc:Bounds x="200" y="100" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Boundary_NonInt_di" bpmnElement="Boundary_NonInt"><dc:Bounds x="210" y="162" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Boundary_Int_di" bpmnElement="Boundary_Int"><dc:Bounds x="260" y="162" width="36" height="36" /></bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

        final modeler = HeadlessBpmnModeler();
        await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);

        final sim = BpmnTokenSimulator(modeler, pauseAtTasks: true);
        sim.triggerStart(modeler.elementRegistry.get('S1')!);
        sim.runUntilIdle();
        expect(sim.snapshot.activeElementIds, contains('Task_Host'));

        // Fire non-interrupting boundary: host stays active AND E_NI finishes
        expect(
          sim.signal(modeler.elementRegistry.get('Boundary_NonInt')!),
          isTrue,
        );
        sim.runUntilIdle();
        expect(sim.snapshot.activeElementIds, contains('Task_Host'));
        expect(sim.snapshot.completedElementIds, contains('E_NI'));

        // Fire interrupting boundary: host is interrupted AND E_I finishes
        expect(
          sim.signal(modeler.elementRegistry.get('Boundary_Int')!),
          isTrue,
        );
        sim.runUntilIdle();
        expect(sim.snapshot.activeElementIds, isEmpty);
        expect(sim.snapshot.completedElementIds, contains('E_I'));
        expect(sim.snapshot.completedElementIds, isNot(contains('E_Normal')));
      },
    );

    test('nested subprocess, link events, terminate end, and cross-pool message flow', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_1">
    <bpmn:participant id="Pool_A" name="Sender" processRef="Proc_A" />
    <bpmn:participant id="Pool_B" name="Receiver" processRef="Proc_B" />
    <bpmn:messageFlow id="MsgFlow_1" sourceRef="Send_1" targetRef="MsgStart_B" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_A" isExecutable="true">
    <bpmn:startEvent id="Start_A"><bpmn:outgoing>FA1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:subProcess id="Sub_A" name="Nested">
      <bpmn:incoming>FA1</bpmn:incoming>
      <bpmn:outgoing>FA2</bpmn:outgoing>
      <bpmn:startEvent id="SubStart"><bpmn:outgoing>SF1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:intermediateThrowEvent id="LinkThrow"><bpmn:incoming>SF1</bpmn:incoming><bpmn:linkEventDefinition id="LT1" name="Hop" /></bpmn:intermediateThrowEvent>
      <bpmn:intermediateCatchEvent id="LinkCatch"><bpmn:outgoing>SF2</bpmn:outgoing><bpmn:linkEventDefinition id="LC1" name="Hop" /></bpmn:intermediateCatchEvent>
      <bpmn:endEvent id="SubEnd"><bpmn:incoming>SF2</bpmn:incoming></bpmn:endEvent>
      <bpmn:sequenceFlow id="SF1" sourceRef="SubStart" targetRef="LinkThrow" />
      <bpmn:sequenceFlow id="SF2" sourceRef="LinkCatch" targetRef="SubEnd" />
    </bpmn:subProcess>
    <bpmn:sendTask id="Send_1" name="Notify">
      <bpmn:incoming>FA2</bpmn:incoming>
      <bpmn:outgoing>FA3</bpmn:outgoing>
    </bpmn:sendTask>
    <bpmn:endEvent id="End_A"><bpmn:incoming>FA3</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="FA1" sourceRef="Start_A" targetRef="Sub_A" />
    <bpmn:sequenceFlow id="FA2" sourceRef="Sub_A" targetRef="Send_1" />
    <bpmn:sequenceFlow id="FA3" sourceRef="Send_1" targetRef="End_A" />
  </bpmn:process>
  <bpmn:process id="Proc_B" isExecutable="true">
    <bpmn:startEvent id="MsgStart_B">
      <bpmn:outgoing>FB1</bpmn:outgoing>
      <bpmn:messageEventDefinition id="MD_B" />
    </bpmn:startEvent>
    <bpmn:parallelGateway id="PG_B"><bpmn:incoming>FB1</bpmn:incoming><bpmn:outgoing>FB2</bpmn:outgoing><bpmn:outgoing>FB3</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:userTask id="Wait_B" name="Blocked"><bpmn:incoming>FB2</bpmn:incoming><bpmn:outgoing>FB4</bpmn:outgoing></bpmn:userTask>
    <bpmn:endEvent id="End_B_Wait"><bpmn:incoming>FB4</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="End_B_Term"><bpmn:incoming>FB3</bpmn:incoming><bpmn:terminateEventDefinition id="Term_B" /></bpmn:endEvent>
    <bpmn:sequenceFlow id="FB1" sourceRef="MsgStart_B" targetRef="PG_B" />
    <bpmn:sequenceFlow id="FB2" sourceRef="PG_B" targetRef="Wait_B" />
    <bpmn:sequenceFlow id="FB3" sourceRef="PG_B" targetRef="End_B_Term" />
    <bpmn:sequenceFlow id="FB4" sourceRef="Wait_B" targetRef="End_B_Wait" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="Collab_1">
      <bpmndi:BPMNShape id="Pool_A_di" bpmnElement="Pool_A" isHorizontal="true"><dc:Bounds x="40" y="40" width="600" height="220" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Pool_B_di" bpmnElement="Pool_B" isHorizontal="true"><dc:Bounds x="40" y="300" width="600" height="200" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Sub_A_di" bpmnElement="Sub_A" isExpanded="true"><dc:Bounds x="160" y="80" width="220" height="120" /></bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);

      final sim = BpmnTokenSimulator(modeler);
      sim.triggerStart(modeler.elementRegistry.get('Start_A')!);
      sim.runUntilIdle();

      expect(
        sim.snapshot.completedElementIds,
        containsAll(<String>[
          'Start_A',
          'SubStart',
          'LinkThrow',
          'LinkCatch',
          'SubEnd',
          'Sub_A',
          'Send_1',
          'End_A',
          'MsgStart_B',
          'End_B_Term',
        ]),
      );
      expect(sim.snapshot.activeElementIds, isEmpty);
      expect(sim.snapshot.isRunning, isFalse);
    });

    test('ParallelGateway join requires distinct incoming SequenceFlows and isolates concurrent instances', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="D_Par" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_Par" isExecutable="true">
    <bpmn:startEvent id="S_Start"><bpmn:outgoing>F_S</bpmn:outgoing></bpmn:startEvent>
    <bpmn:userTask id="Task_Hold" name="Hold">
      <bpmn:incoming>F_S</bpmn:incoming>
      <bpmn:outgoing>F_Bot</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:boundaryEvent id="Timer_NI" cancelActivity="false" attachedToRef="Task_Hold">
      <bpmn:outgoing>F_Top</bpmn:outgoing>
      <bpmn:timerEventDefinition id="TD_1" />
    </bpmn:boundaryEvent>
    <bpmn:parallelGateway id="PG_Join">
      <bpmn:incoming>F_Top</bpmn:incoming>
      <bpmn:incoming>F_Bot</bpmn:incoming>
      <bpmn:outgoing>F_Out</bpmn:outgoing>
    </bpmn:parallelGateway>
    <bpmn:endEvent id="E_Done"><bpmn:incoming>F_Out</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F_S" sourceRef="S_Start" targetRef="Task_Hold" />
    <bpmn:sequenceFlow id="F_Top" sourceRef="Timer_NI" targetRef="PG_Join" />
    <bpmn:sequenceFlow id="F_Bot" sourceRef="Task_Hold" targetRef="PG_Join" />
    <bpmn:sequenceFlow id="F_Out" sourceRef="PG_Join" targetRef="E_Done" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="P_Par">
      <bpmndi:BPMNShape id="Task_Hold_di" bpmnElement="Task_Hold"><dc:Bounds x="180" y="80" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Timer_NI_di" bpmnElement="Timer_NI"><dc:Bounds x="210" y="142" width="36" height="36" /></bpmndi:BPMNShape>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);
      final sim = BpmnTokenSimulator(modeler, pauseAtTasks: true);

      // Firing Timer_NI twice on the SAME flow F_Top inside one instance must NOT fire PG_Join!
      sim.triggerStart(modeler.elementRegistry.get('S_Start')!);
      sim.runUntilIdle();
      expect(sim.signal(modeler.elementRegistry.get('Timer_NI')!), isTrue);
      sim.runUntilIdle();
      expect(sim.signal(modeler.elementRegistry.get('Timer_NI')!), isTrue);
      sim.runUntilIdle();
      expect(sim.snapshot.completedElementIds, isNot(contains('E_Done')));
      expect(sim.snapshot.tokenCountsByElement['PG_Join'], 2);

      // Signaling Task_Hold releases F_Bot -> joins 1st F_Top token to E_Done cleanly; 2nd F_Top token awaits another F_Bot.
      expect(sim.signal(modeler.elementRegistry.get('Task_Hold')!), isTrue);
      sim.runUntilIdle();
      expect(sim.snapshot.completedElementIds, contains('E_Done'));
      expect(sim.snapshot.tokenCountsByElement['PG_Join'], 1);
      expect(sim.snapshot.isDeadlocked, isTrue);
      expect(sim.snapshot.diagnostics.any((d) => d.code == 'DEADLOCK'), isTrue);

      // Starting a 2nd independent concurrent instance must NOT cross-join with instance 1.
      final secondInst = sim.triggerStart(
        modeler.elementRegistry.get('S_Start')!,
      );
      sim.runUntilIdle();
      expect(sim.snapshot.activeInstanceCount, 2);
      expect(secondInst.colorIndex, greaterThan(0));
      final holdSubForSecond = sim
          .findSubscriptions(element: modeler.elementRegistry.get('Task_Hold'))
          .last;
      sim.triggerSubscription(holdSubForSecond);
      sim.runUntilIdle();
      // 2nd instance now also waits on PG_Join (F_Bot) without consuming 1st instance's F_Top!
      expect(sim.snapshot.tokenCountsByElement['PG_Join'], 2);
    });

    test('InclusiveGateway wakes reactively when sibling branch ends without joining', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  id="D_Inc" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_Inc" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:inclusiveGateway id="Inc_Split">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>FA</bpmn:outgoing>
      <bpmn:outgoing>FB</bpmn:outgoing>
    </bpmn:inclusiveGateway>
    <bpmn:inclusiveGateway id="Inc_Join">
      <bpmn:incoming>FA_Done</bpmn:incoming>
      <bpmn:incoming>FB_Done</bpmn:incoming>
      <bpmn:outgoing>F_End</bpmn:outgoing>
    </bpmn:inclusiveGateway>
    <bpmn:task id="Task_Fast" name="Fast">
      <bpmn:incoming>FA</bpmn:incoming>
      <bpmn:outgoing>FA_Done</bpmn:outgoing>
    </bpmn:task>
    <bpmn:userTask id="Task_Divert" name="Divert">
      <bpmn:incoming>FB</bpmn:incoming>
      <bpmn:outgoing>FB_End</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:endEvent id="E_Early"><bpmn:incoming>FB_End</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_Join"><bpmn:incoming>F_End</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="Inc_Split" />
    <bpmn:sequenceFlow id="FA" sourceRef="Inc_Split" targetRef="Task_Fast" />
    <bpmn:sequenceFlow id="FB" sourceRef="Inc_Split" targetRef="Task_Divert" />
    <bpmn:sequenceFlow id="FA_Done" sourceRef="Task_Fast" targetRef="Inc_Join" />
    <bpmn:sequenceFlow id="FB_Done" sourceRef="Task_Divert" targetRef="Inc_Join" />
    <bpmn:sequenceFlow id="FB_End" sourceRef="Task_Divert" targetRef="E_Early" />
    <bpmn:sequenceFlow id="F_End" sourceRef="Inc_Join" targetRef="E_Join" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1"><bpmndi:BPMNPlane id="P1" bpmnElement="P_Inc" /></bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);
      final sim = BpmnTokenSimulator(modeler, pauseAtTasks: true)
        ..setInclusiveGatewayChoices('Inc_Split', <String>['FA', 'FB']);

      sim.triggerStart(modeler.elementRegistry.get('S1')!);
      sim.runUntilIdle();
      // Signal fast branch first so it reaches Inc_Join while Task_Divert is still active.
      expect(sim.signal(modeler.elementRegistry.get('Task_Fast')!), isTrue);
      sim.runUntilIdle();
      expect(
        sim.snapshot.activeElementIds,
        containsAll(<String>['Inc_Join', 'Task_Divert']),
      );
      expect(sim.snapshot.completedElementIds, isNot(contains('E_Join')));

      // Now Task_Divert exits to E_Early -> Inc_Join wakes reactively and completes!
      expect(sim.signal(modeler.elementRegistry.get('Task_Divert')!), isTrue);
      sim.runUntilIdle();
      expect(
        sim.snapshot.completedElementIds,
        containsAll(<String>['E_Early', 'E_Join']),
      );
      expect(sim.snapshot.isRunning, isFalse);
    });

    test('Transaction cancel, Compensation, MultiInstance, collapsed SubProcess, step(ignorePause), & diagnostics', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  id="D_Tx" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_Tx" isExecutable="true">
    <bpmn:startEvent id="S_Start"><bpmn:outgoing>F_Start</bpmn:outgoing></bpmn:startEvent>
    <bpmn:transaction id="Tx_1">
      <bpmn:incoming>F_Start</bpmn:incoming>
      <bpmn:outgoing>F_Normal</bpmn:outgoing>
      <bpmn:startEvent id="Tx_Start"><bpmn:outgoing>FT1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:task id="Book_Flight" name="Book">
        <bpmn:incoming>FT1</bpmn:incoming>
        <bpmn:outgoing>FT2</bpmn:outgoing>
      </bpmn:task>
      <bpmn:boundaryEvent id="Comp_B" attachedToRef="Book_Flight">
        <bpmn:compensateEventDefinition id="CD_1" />
      </bpmn:boundaryEvent>
      <bpmn:task id="Undo_Flight" name="Cancel Flight" isForCompensation="true" />
      <bpmn:association id="Assoc_Comp" sourceRef="Comp_B" targetRef="Undo_Flight" />
      <bpmn:endEvent id="Tx_CancelEnd">
        <bpmn:incoming>FT2</bpmn:incoming>
        <bpmn:cancelEventDefinition id="Cancel_End" />
      </bpmn:endEvent>
      <bpmn:sequenceFlow id="FT1" sourceRef="Tx_Start" targetRef="Book_Flight" />
      <bpmn:sequenceFlow id="FT2" sourceRef="Book_Flight" targetRef="Tx_CancelEnd" />
    </bpmn:transaction>
    <bpmn:boundaryEvent id="Tx_CancelBoundary" attachedToRef="Tx_1">
      <bpmn:outgoing>F_CompDone</bpmn:outgoing>
      <bpmn:cancelEventDefinition id="Cancel_B" />
    </bpmn:boundaryEvent>
    <bpmn:task id="MI_Task" name="Notify All">
      <bpmn:incoming>F_CompDone</bpmn:incoming>
      <bpmn:outgoing>F_CG</bpmn:outgoing>
      <bpmn:multiInstanceLoopCharacteristics isSequential="true" />
    </bpmn:task>
    <bpmn:complexGateway id="CG_1">
      <bpmn:incoming>F_CG</bpmn:incoming>
      <bpmn:outgoing>F_End</bpmn:outgoing>
    </bpmn:complexGateway>
    <bpmn:endEvent id="End_Normal"><bpmn:incoming>F_Normal</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="End_Canceled"><bpmn:incoming>F_End</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F_Start" sourceRef="S_Start" targetRef="Tx_1" />
    <bpmn:sequenceFlow id="F_Normal" sourceRef="Tx_1" targetRef="End_Normal" />
    <bpmn:sequenceFlow id="F_CompDone" sourceRef="Tx_CancelBoundary" targetRef="MI_Task" />
    <bpmn:sequenceFlow id="F_CG" sourceRef="MI_Task" targetRef="CG_1" />
    <bpmn:sequenceFlow id="F_End" sourceRef="CG_1" targetRef="End_Canceled" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1"><bpmndi:BPMNPlane id="P1" bpmnElement="P_Tx" /></bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);
      final sim = BpmnTokenSimulator(modeler, defaultMultiInstanceCount: 2);

      sim.pause();
      sim.triggerStart(modeler.elementRegistry.get('S_Start')!);
      expect(sim.step(), isFalse);
      expect(sim.step(ignorePause: true), isTrue);
      sim.resume();
      sim.runUntilIdle();

      expect(
        sim.snapshot.completedElementIds,
        containsAll(<String>[
          'Book_Flight',
          'Undo_Flight',
          'Tx_CancelBoundary',
          'MI_Task',
          'CG_1',
          'End_Canceled',
        ]),
      );
      expect(sim.snapshot.completedElementIds, isNot(contains('End_Normal')));
      expect(
        sim.snapshot.trace
            .where((t) => t.detail != null && t.detail!.startsWith('mi#'))
            .length,
        2,
      );
      expect(
        sim.snapshot.diagnostics.any(
          (d) => d.code == 'UNSUPPORTED_SEMANTICS' && d.elementId == 'CG_1',
        ),
        isTrue,
      );
    });

    test(
      'simulates upstream bpmn-js-token-simulation fixtures cleanly',
      () async {
        final fixturesDir = Directory(
          '.upstream/bpmn-js-token-simulation/test/spec',
        );
        if (!fixturesDir.existsSync()) return;

        for (final name in const <String>[
          'simple.bpmn',
          'sub-process.bpmn',
          'links.bpmn',
          'message-flows.bpmn',
          'collapsed-sub-process.bpmn',
        ]) {
          final f = File('${fixturesDir.path}/$name');
          if (!f.existsSync()) continue;
          final modeler = HeadlessBpmnModeler();
          await modeler.importXml(f.readAsStringSync());
          final starts = modeler.elementRegistry
              .getAll()
              .where((e) => !e.isLabel && isBpmn(e, 'bpmn:StartEvent'))
              .where(
                (e) =>
                    e.parent is DiagramContainer &&
                    !isEventSubProcess(e.parent),
              )
              .where(
                (e) =>
                    e.parent is DiagramRoot ||
                    isBpmn(e.parent, 'bpmn:Participant'),
              )
              .toList();
          expect(starts, isNotEmpty, reason: 'No root StartEvent in $name');
          final sim = BpmnTokenSimulator(modeler, pauseAtCatchEvents: false);
          sim.triggerStart(starts.first);
          final steps = sim.runUntilIdle(maxSteps: 1000);
          expect(steps, greaterThan(0), reason: 'No steps executed for $name');
          expect(sim.snapshot.completedElementIds, isNotEmpty);
          modeler.dispose();
        }
      },
    );

    test(
      'ScopeStates state machine matches upstream transitions and errors',
      () {
        final completed = ScopeStates.activated.start().complete().destroy();
        expect(completed.hasTrait(ScopeTraits.destroyed), isTrue);
        expect(completed.hasTrait(ScopeTraits.completed), isTrue);

        final failed = ScopeStates.activated.start().fail().destroy();
        expect(failed.hasTrait(ScopeTraits.destroyed), isTrue);
        expect(failed.hasTrait(ScopeTraits.failed), isTrue);

        final compCompleted = ScopeStates.activated
            .start()
            .compensable()
            .complete()
            .destroy();
        expect(compCompleted.hasTrait(ScopeTraits.destroyed), isFalse);
        expect(compCompleted.hasTrait(ScopeTraits.ended), isTrue);

        final compCanceled = compCompleted.cancel().destroy();
        expect(compCanceled.hasTrait(ScopeTraits.destroyed), isTrue);
        expect(compCanceled.hasTrait(ScopeTraits.failed), isTrue);

        expect(
          () => ScopeStates.running.start(),
          throwsA(
            isA<IllegalScopeTransitionError>().having(
              (e) => e.message,
              'message',
              contains('illegal transition: running -> start'),
            ),
          ),
        );
      },
    );

    test('BpmnExpressionEvaluator routes conditional XOR & Inclusive flows and respects manual override', () async {
      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  id="D_Expr" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_Expr" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:exclusiveGateway id="XOR_1" default="FX_Def">
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>FX_Vip</bpmn:outgoing>
      <bpmn:outgoing>FX_Def</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:inclusiveGateway id="OR_1" default="FO_Def">
      <bpmn:incoming>FX_Vip</bpmn:incoming>
      <bpmn:outgoing>FO_A</bpmn:outgoing>
      <bpmn:outgoing>FO_B</bpmn:outgoing>
      <bpmn:outgoing>FO_Def</bpmn:outgoing>
    </bpmn:inclusiveGateway>
    <bpmn:endEvent id="E_Def"><bpmn:incoming>FX_Def</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_A"><bpmn:incoming>FO_A</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_B"><bpmn:incoming>FO_B</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="E_ODef"><bpmn:incoming>FO_Def</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="XOR_1" />
    <bpmn:sequenceFlow id="FX_Vip" sourceRef="XOR_1" targetRef="OR_1">
      <bpmn:conditionExpression>=isVip</bpmn:conditionExpression>
    </bpmn:sequenceFlow>
    <bpmn:sequenceFlow id="FX_Def" sourceRef="XOR_1" targetRef="E_Def" />
    <bpmn:sequenceFlow id="FO_A" sourceRef="OR_1" targetRef="E_A">
      <bpmn:conditionExpression>=notifyEmail</bpmn:conditionExpression>
    </bpmn:sequenceFlow>
    <bpmn:sequenceFlow id="FO_B" sourceRef="OR_1" targetRef="E_B">
      <bpmn:conditionExpression>=notifySms</bpmn:conditionExpression>
    </bpmn:sequenceFlow>
    <bpmn:sequenceFlow id="FO_Def" sourceRef="OR_1" targetRef="E_ODef" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1"><bpmndi:BPMNPlane id="P1" bpmnElement="P_Expr" /></bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
      final modeler = HeadlessBpmnModeler();
      await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);

      final sim = BpmnTokenSimulator(
        modeler,
        strictGatewayConfig: true,
        expressionEvaluator: _RuleExpressionEvaluator(const <String, bool>{
          '=isVip': true,
          '=notifyEmail': true,
          '=notifySms': false,
        }),
      );
      sim.triggerStart(modeler.elementRegistry.get('S1')!);
      sim.runUntilIdle();
      expect(sim.snapshot.completedElementIds, contains('E_A'));
      expect(sim.snapshot.completedElementIds, isNot(contains('E_B')));
      expect(sim.snapshot.completedElementIds, isNot(contains('E_Def')));

      // Manual gateway override takes precedence over expressionEvaluator.
      sim.reset();
      sim.setGatewayChoice('XOR_1', 'FX_Def');
      sim.triggerStart(modeler.elementRegistry.get('S1')!);
      sim.runUntilIdle();
      expect(sim.snapshot.completedElementIds, contains('E_Def'));
      expect(sim.snapshot.completedElementIds, isNot(contains('OR_1')));
    });

    test(
      'deterministic action history, replayTo, and JSON round-trip replay',
      () async {
        const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  id="D_Hist" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_Hist" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:task id="T1"><bpmn:incoming>F1</bpmn:incoming><bpmn:outgoing>F2</bpmn:outgoing></bpmn:task>
    <bpmn:task id="T2"><bpmn:incoming>F2</bpmn:incoming><bpmn:outgoing>F3</bpmn:outgoing></bpmn:task>
    <bpmn:endEvent id="E1"><bpmn:incoming>F3</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T1" />
    <bpmn:sequenceFlow id="F2" sourceRef="T1" targetRef="T2" />
    <bpmn:sequenceFlow id="F3" sourceRef="T2" targetRef="E1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1"><bpmndi:BPMNPlane id="P1" bpmnElement="P_Hist" /></bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
        final modeler = HeadlessBpmnModeler();
        await modeler.importXml(const BpmnAutoLayout().layoutXml(xml).xml);
        final sim = BpmnTokenSimulator(modeler, pauseAtTasks: true);

        sim.triggerStart(modeler.elementRegistry.get('S1')!); // action 1
        sim.runUntilIdle();
        sim.signal(modeler.elementRegistry.get('T1')!); // action 2
        sim.runUntilIdle();
        sim.signal(modeler.elementRegistry.get('T2')!); // action 3
        sim.runUntilIdle();

        expect(sim.history.length, 3);
        expect(sim.snapshot.completedElementIds, contains('E1'));

        final exported = sim.exportHistoryJson();

        // Rewind to action 1 (waiting at T1)
        sim.replayTo(1);
        expect(sim.snapshot.activeElementIds, contains('T1'));
        expect(sim.snapshot.completedElementIds, contains('S1'));
        expect(sim.snapshot.completedElementIds, isNot(contains('E1')));

        // Replay full exported JSON
        sim.reset();
        sim.replayFromJson(exported);
        expect(
          sim.snapshot.completedElementIds,
          containsAll(<String>['T1', 'T2', 'E1']),
        );
        expect(sim.snapshot.activeElementIds, isEmpty);
      },
    );
  });
}
