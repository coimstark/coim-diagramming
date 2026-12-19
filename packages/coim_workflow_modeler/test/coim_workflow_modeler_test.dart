import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('WorkflowModeling enforces port direction/type and undo/redo', () {
    final m = HeadlessWorkflowModeler()..createBlankWorkflow(name: 'Sync');
    final t = m.workflowModeling.createNodeFromCatalog('trigger.webhook')!;
    final h = m.workflowModeling.createNodeFromCatalog('action.http')!;
    expect(m.workflowModeling.connect(t.id, 'out', h.id, 'in'), isNotNull);
    expect(m.workflowModeling.connect(h.id, 'in', t.id, 'out'), isNull);
    m.undo();
    expect(m.document!.edges, isEmpty);
    m.dispose();
  });
}
