import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

const String _semanticXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  id="Defs_Headless" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Headless" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Order Received"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:userTask id="Task_1" name="Verify Order"><bpmn:incoming>F1</bpmn:incoming><bpmn:outgoing>F2</bpmn:outgoing></bpmn:userTask>
    <bpmn:endEvent id="End_1" name="Done"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="Start_1" targetRef="Task_1" />
    <bpmn:sequenceFlow id="F2" sourceRef="Task_1" targetRef="End_1" />
  </bpmn:process>
</bpmn:definitions>
''';

/// Use Case 2: Pure Dart headless BPMN modeling, auto-layout, lint, diff, sim & SVG export.
void main() {
  final laidOut = const BpmnAutoLayout().layoutXml(_semanticXml);
  final modeler = HeadlessBpmnModeler()..importXmlSync(laidOut.xml);

  final task = modeler.elementRegistry.get('Task_1')! as DiagramShape;
  final audit = modeler.elementFactory.createBpmnShape(
    type: 'bpmn:ServiceTask',
  );
  modeler.modeling.updateProperties(audit, const <String, Object?>{
    'name': 'Audit',
  });
  modeler.autoPlace.append(task, audit);
  modeler.undo();
  modeler.redo();

  final lint = BpmnLinter().lint(modeler.definitions!);
  final svg = const BpmnSvgExporter().export(modeler);
  final sim = BpmnTokenSimulator(modeler);
  sim.triggerStart(modeler.elementRegistry.get('Start_1')!);
  sim.runUntilIdle();

  final baseline =
      BpmnModdle().fromXmlSync(laidOut.xml).rootElement as BpmnDefinitions;
  final diff = const BpmnDiffer().diff(baseline, modeler.definitions!);

  // ignore: avoid_print
  print(
    'bpmn_modeler: lintIssues=${lint.issues.length}, svgBytes=${svg.length}, '
    'diffAdded=${diff.added.length}, simCompleted=${sim.snapshot.completedElementIds.length}',
  );
  modeler.dispose();
}
