import 'package:coim_flowchart_modeler/coim_flowchart_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('FlowchartModeling enforces custom node constraints and undo/redo', () {
    final catalog = FlowchartNodeCatalog(const [
      FlowchartCustomNodeDefinition(typeKey: 'gate', displayName: 'Single Out Gate', maxOutgoing: 1),
    ]);
    final m = HeadlessFlowchartModeler(catalog: catalog)..createBlankFlowchart();
    final g = m.flowchartModeling.createNode(label: 'Gate', kind: FlowchartNodeKind.custom, customTypeKey: 'gate');
    final b1 = m.flowchartModeling.createNode(label: 'B1', kind: FlowchartNodeKind.process);
    final b2 = m.flowchartModeling.createNode(label: 'B2', kind: FlowchartNodeKind.process);
    expect(m.flowchartModeling.connect(g.id, b1.id), isNotNull);
    expect(m.flowchartModeling.connect(g.id, b2.id), isNull);
    m.flowchartModeling.setDirection(FlowchartDirection.leftRight);
    m.undo();
    expect(m.document!.direction, FlowchartDirection.topDown);
    m.dispose();
  });
}
