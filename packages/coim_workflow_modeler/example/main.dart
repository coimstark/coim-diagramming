import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';

void main() {
  final m = HeadlessWorkflowModeler()..createBlankWorkflow(name: 'Pipeline');
  final t = m.workflowModeling.createNodeFromCatalog('trigger.webhook');
  final h = m.workflowModeling.createNodeFromCatalog('action.http');
  if (t != null && h != null) {
    m.workflowModeling.connect(t.id, 'out', h.id, 'in');
  }
  print(m.validate().length);
  m.dispose();
}
