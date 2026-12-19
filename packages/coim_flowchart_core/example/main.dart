import 'package:coim_flowchart_core/coim_flowchart_core.dart';

void main() {
  final doc = FlowchartDocument(
    id: 'fc_1',
    name: 'Login',
    nodes: <FlowchartNode>[
      FlowchartNode(id: 'n1', label: 'Start', kind: FlowchartNodeKind.terminator),
      FlowchartNode(id: 'n2', label: 'Valid?', kind: FlowchartNodeKind.decision, x: 260),
    ],
    edges: <FlowchartEdge>[FlowchartEdge(id: 'e1', sourceId: 'n1', targetId: 'n2')],
  );
  print(const FlowchartMermaidCodec().encode(doc));
}
