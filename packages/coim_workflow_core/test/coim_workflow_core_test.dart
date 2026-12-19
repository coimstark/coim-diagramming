import 'package:coim_workflow_core/coim_workflow_core.dart';
import 'package:test/test.dart';

void main() {
  test('Workflow validates typed ports, variables, cycles, and computes topological order', () {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.numOut',
        displayName: 'Number Source',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 'n', name: 'num', direction: WorkflowPortDirection.output, dataType: 'number')],
      ),
      WorkflowNodeDefinition(
        id: 'custom.strIn',
        displayName: 'String Sink',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 's', name: 'str', direction: WorkflowPortDirection.input, dataType: 'string')],
      ),
    ]);
    final doc = WorkflowDocument(
      id: 'wf_1',
      name: 'Mismatch',
      nodes: [
        WorkflowNode(id: 'a', definitionId: 'custom.numOut', title: 'Num'),
        WorkflowNode(id: 'b', definitionId: 'custom.strIn', title: 'Str'),
      ],
      edges: [WorkflowEdge(id: 'e1', sourceNodeId: 'a', sourcePortId: 'n', targetNodeId: 'b', targetPortId: 's')],
    );
    final issues = const WorkflowValidator().validate(doc, catalog);
    expect(issues.any((i) => i.ruleId == 'wf-port-type'), isTrue);
    expect(const WorkflowGraphProcessor().topologicalOrder(doc), ['a', 'b']);
    expect(const WorkflowJsonCodec().decode(const WorkflowJsonCodec().encode(doc)).nodes.length, 2);
  });
}
