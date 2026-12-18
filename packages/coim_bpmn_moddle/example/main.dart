import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';

const String _xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:custom="https://example.com/custom"
  id="Defs_1" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_1" isExecutable="true">
    <bpmn:startEvent id="Start_1" name="Start" custom:priority="high" />
    <bpmn:task id="Task_1" name="Review" />
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_1" targetRef="Task_1" />
  </bpmn:process>
</bpmn:definitions>
''';

/// Use Case 1: Pure Dart BPMN XML parsing, querying, mutation & lossless round-trip.
void main() {
  final moddle = BpmnModdle();
  final result = moddle.fromXmlSync(_xml);
  final defs = result.rootElement as BpmnDefinitions;
  final proc = defs.rootElements.whereType<BpmnProcess>().first;

  final task = result.elementsById['Task_1']!;
  task.set('name', 'Review & Approve');

  final exported = moddle.toXmlSync(defs, format: true).xml;
  // ignore: avoid_print
  print(
    'bpmn_moddle: process=${proc.id}, warnings=${result.warnings.length}, '
    'preservesCustom=${exported.contains('custom:priority="high"')}',
  );
}
