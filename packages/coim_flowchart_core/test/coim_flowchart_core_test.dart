import 'package:coim_flowchart_core/coim_flowchart_core.dart';
import 'package:test/test.dart';

void main() {
  test('Flowchart JSON, Mermaid round-trip, DOT, SVG, and validator work accurately', () {
    final doc = FlowchartDocument(
      id: 'fc_1',
      name: 'Checkout',
      nodes: <FlowchartNode>[
        FlowchartNode(id: 'start', label: 'Start', kind: FlowchartNodeKind.terminator),
        FlowchartNode(id: 'ok', label: 'Paid?', kind: FlowchartNodeKind.decision),
        FlowchartNode(id: 'ship', label: 'Ship Order', kind: FlowchartNodeKind.process),
      ],
      edges: <FlowchartEdge>[
        FlowchartEdge(id: 'e1', sourceId: 'start', targetId: 'ok'),
        FlowchartEdge(id: 'e2', sourceId: 'ok', targetId: 'ship', label: 'Yes'),
      ],
    );
    expect(const FlowchartValidator().validate(doc).any((i) => i.ruleId == 'fc-decision-branches'), isTrue);
    final mermaid = const FlowchartMermaidCodec().encode(doc);
    expect(mermaid, contains('ok{"Paid?"}'));
    final decoded = const FlowchartMermaidCodec().decode(mermaid);
    expect(decoded.nodes.length, 3);
    expect(decoded.edges.length, 2);
    expect(const FlowchartDotExporter().export(doc), contains('digraph'));
    expect(const FlowchartSvgExporter().export(doc), contains('<svg'));
    expect(const FlowchartJsonCodec().decode(const FlowchartJsonCodec().encode(doc)).nodes.length, 3);
  });
}
