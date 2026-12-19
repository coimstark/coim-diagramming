import 'package:coim_diagram_scene/coim_diagram_scene.dart';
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

  test('FlowchartModeling updates nodes, edges, swimlanes, groups, default routing, and cleans references on delete', () {
    final m = HeadlessFlowchartModeler()..createBlankFlowchart();
    addTearDown(m.dispose);

    final lane = m.flowchartModeling.createSwimlane(name: 'Ops');
    final group = m.flowchartModeling.createGroup(name: 'Phase 1');
    final a = m.flowchartModeling.createNode(label: 'A', kind: FlowchartNodeKind.process);
    final b = m.flowchartModeling.createNode(label: 'B', kind: FlowchartNodeKind.process);

    m.flowchartModeling.updateNode(
      a.id,
      label: 'Alpha',
      kind: FlowchartNodeKind.decision,
      fillHex: '#DBEAFE',
      strokeHex: '#2563EB',
      swimlaneId: lane.id,
      groupId: group.id,
    );
    final updatedA = m.document!.nodeById(a.id)!;
    expect(updatedA.label, 'Alpha');
    expect(updatedA.kind, FlowchartNodeKind.decision);
    expect(updatedA.fillHex, '#DBEAFE');
    expect(updatedA.strokeHex, '#2563EB');
    expect(updatedA.laneId, lane.id);
    expect(updatedA.groupId, group.id);

    m.flowchartModeling.updateSwimlane(lane.id, name: 'Engineering', width: 900, height: 260);
    expect(m.document!.swimlaneById(lane.id)!.name, 'Engineering');
    expect(m.document!.swimlaneById(lane.id)!.width, 900);

    m.flowchartModeling.updateGroup(group.id, name: 'Core', width: 400, height: 280);
    expect(m.document!.groupById(group.id)!.name, 'Core');
    expect(m.document!.groupById(group.id)!.height, 280);

    m.flowchartModeling.setDefaultRoutingStyle(FlowchartRoutingStyle.curved);
    final edge = m.flowchartModeling.connect(a.id, b.id, label: 'Next')!;
    expect(edge.routing, FlowchartRoutingStyle.curved);

    m.flowchartModeling.updateEdge(edge.id, label: 'Yes', routingStyle: FlowchartRoutingStyle.straight);
    expect(m.document!.edgeById(edge.id)!.label, 'Yes');
    expect(m.document!.edgeById(edge.id)!.routing, FlowchartRoutingStyle.straight);

    m.flowchartModeling.deleteElement(lane.id);
    expect(m.document!.nodeById(a.id)!.laneId, isNull);
    m.flowchartModeling.deleteElement(group.id);
    expect(m.document!.nodeById(a.id)!.groupId, isNull);
  });

  test('moving and resizing swimlanes and groups syncs bounds to model', () {
    final m = HeadlessFlowchartModeler()..createBlankFlowchart();
    addTearDown(m.dispose);

    final lane = m.flowchartModeling.createSwimlane(name: 'Lane');
    final group = m.flowchartModeling.createGroup(name: 'Group');
    final laneShape = m.elementRegistry.get(lane.id)! as DiagramShape;
    final groupShape = m.elementRegistry.get(group.id)! as DiagramShape;

    m.diagram.modeling.moveShape(laneShape, const DiagramPoint(30, 20));
    expect(m.document!.swimlaneById(lane.id)!.x, 70);
    expect(m.document!.swimlaneById(lane.id)!.y, 60);

    m.diagram.modeling.resizeShape(laneShape, const DiagramRect(70, 60, 880, 240));
    expect(m.document!.swimlaneById(lane.id)!.width, 880);
    expect(m.document!.swimlaneById(lane.id)!.height, 240);

    m.diagram.modeling.resizeShape(groupShape, const DiagramRect(90, 90, 360, 250));
    expect(m.document!.groupById(group.id)!.x, 90);
    expect(m.document!.groupById(group.id)!.y, 90);
    expect(m.document!.groupById(group.id)!.width, 360);
    expect(m.document!.groupById(group.id)!.height, 250);

    m.undo();
    expect(m.document!.groupById(group.id)!.width, 280);
    expect(m.document!.groupById(group.id)!.height, 200);
  });
}
