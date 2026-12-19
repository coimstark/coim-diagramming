import 'package:coim_workflow_core/coim_workflow_core.dart';

void main() {
  final doc = WorkflowDocument(
    id: 'wf_1',
    name: 'Order Sync',
    nodes: [
      WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Webhook', x: 40, y: 120),
      WorkflowNode(id: 'n2', definitionId: 'action.http', title: 'Call API', x: 300, y: 120),
    ],
    edges: [
      WorkflowEdge(id: 'e1', sourceNodeId: 'n1', sourcePortId: 'out', targetNodeId: 'n2', targetPortId: 'in'),
    ],
  );
  print(const WorkflowGraphProcessor().topologicalOrder(doc));
}
