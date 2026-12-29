import 'package:coim_diagram_core/workflow_collab.dart';
import 'package:coim_diagram_core/workflow_editing.dart';

void main() {
  final m = HeadlessWorkflowModeler()..createBlankWorkflow();
  final a = WorkflowCollabAdapter(modeler: m, documentId: 'wf_1', clientId: 'c1', userId: 'alice');
  print(a.exportSnapshot().length);
  a.dispose();
  m.dispose();
}
