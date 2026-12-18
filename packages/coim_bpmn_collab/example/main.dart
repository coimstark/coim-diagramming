import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';

void main() {
  final modeler = HeadlessBpmnModeler()..createDiagram();
  final adapter = BpmnCollabAdapter(
    modeler: modeler,
    documentId: 'demo',
    clientId: 'c1',
    userId: 'u1',
  );
  // ignore: avoid_print
  print('BPMN snapshot length: ${adapter.exportSnapshot().length}');
  adapter.dispose();
  modeler.dispose();
}
