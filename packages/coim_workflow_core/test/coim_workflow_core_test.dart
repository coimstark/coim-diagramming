import 'package:coim_diagram_scene/coim_diagram_scene.dart';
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

  test('WorkflowPortGeometry agrees with WorkflowSceneBuilder and supports hitTestPort', () {
    final catalog = WorkflowNodeCatalog();
    final src = WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Start', x: 50, y: 100);
    final tgt = WorkflowNode(id: 'n2', definitionId: 'flow.condition', title: 'Branch', x: 320, y: 140);
    final doc = WorkflowDocument(
      id: 'wf_geo',
      nodes: [src, tgt],
      edges: [
        WorkflowEdge(id: 'e1', sourceNodeId: 'n1', sourcePortId: 'out', targetNodeId: 'n2', targetPortId: 'in'),
      ],
    );
    final scene = DiagramScene();
    addTearDown(scene.dispose);
    const WorkflowSceneBuilder().build(doc, catalog, scene);

    final outCenter = WorkflowPortGeometry.portCenter(src, catalog.get(src.definitionId), 'out')!;
    final inCenter = WorkflowPortGeometry.portCenter(tgt, catalog.get(tgt.definitionId), 'in')!;
    final conn = scene.elementRegistry.get('e1')! as DiagramConnection;
    expect(conn.waypoints.first, outCenter);
    expect(conn.waypoints.last, inCenter);

    final hitOut = WorkflowPortGeometry.hitTestPort(doc, catalog, 'n1', outCenter.x - 3, outCenter.y + 4, hitRadius: 12);
    expect(hitOut?.portId, 'out');
    expect(hitOut?.nodeId, 'n1');
    expect(WorkflowPortGeometry.hitTestPort(doc, catalog, 'n1', 100, 140, hitRadius: 10), isNull);

    final falseCenter = WorkflowPortGeometry.portCenter(tgt, catalog.get(tgt.definitionId), 'false')!;
    final hitAny = WorkflowPortGeometry.hitTestAnyPort(doc, catalog, falseCenter.x + 2, falseCenter.y - 2, hitRadius: 10);
    expect(hitAny?.nodeId, 'n2');
    expect(hitAny?.portId, 'false');
  });

  test('WorkflowSceneBuilder preserves surviving selected element IDs across rebuilds', () {
    final catalog = WorkflowNodeCatalog();
    final doc = WorkflowDocument(
      id: 'wf_sel',
      nodes: [
        WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Start'),
        WorkflowNode(id: 'n2', definitionId: 'action.http', title: 'Call'),
      ],
    );
    final scene = DiagramScene();
    addTearDown(scene.dispose);
    const WorkflowSceneBuilder().build(doc, catalog, scene);
    scene.selection.select(scene.elementRegistry.get('n1')!);

    doc.nodeById('n1')!.title = 'Start Updated';
    const WorkflowSceneBuilder().build(doc, catalog, scene);
    expect(scene.selection.selectedElements.map((e) => e.id).toList(), ['n1']);

    doc.nodes.removeWhere((n) => n.id == 'n1');
    const WorkflowSceneBuilder().build(doc, catalog, scene);
    expect(scene.selection.selectedElements, isEmpty);
  });

  test('WorkflowSvgExporter renders groups, headers, ports, bezier edges, arrowheads, and labels', () {
    final catalog = WorkflowNodeCatalog();
    final doc = WorkflowDocument(
      id: 'wf_svg',
      groups: [WorkflowGroup(id: 'g1', name: 'Pipeline <1>', x: 20, y: 20, width: 520, height: 220)],
      nodes: [
        WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Hook & Start', x: 40, y: 60),
        WorkflowNode(id: 'n2', definitionId: 'action.http', title: 'Fetch', x: 320, y: 60),
      ],
      edges: [
        WorkflowEdge(
          id: 'e1',
          sourceNodeId: 'n1',
          sourcePortId: 'out',
          targetNodeId: 'n2',
          targetPortId: 'in',
          label: 'on event',
        ),
      ],
    );
    final svg = const WorkflowSvgExporter().export(doc, catalog: catalog, dark: true);
    expect(svg, contains('marker id="wf-arrow"'));
    expect(svg, contains('marker-end="url(#wf-arrow)"'));
    expect(svg, contains('Pipeline &lt;1&gt;'));
    expect(svg, contains('Hook &amp; Start'));
    expect(svg, contains('<circle '));
    expect(svg, contains(' C '));
    expect(svg, contains('on event'));
    expect(svg, contains('#059669')); // json port color
    expect(svg, contains('viewBox='));
  });

  test('WorkflowGraphProcessor checks allowLoops and isolates unrelated loop nodes', () {
    final catalog = WorkflowNodeCatalog();
    final doc = WorkflowDocument(
      id: 'wf_loop',
      nodes: [
        WorkflowNode(id: 'a', definitionId: 'action.http', title: 'A'),
        WorkflowNode(id: 'b', definitionId: 'action.http', title: 'B'),
        WorkflowNode(id: 'l', definitionId: 'flow.loop', title: 'Unrelated Loop'),
      ],
      edges: [
        WorkflowEdge(id: 'e1', sourceNodeId: 'a', sourcePortId: 'out', targetNodeId: 'b', targetPortId: 'in'),
        WorkflowEdge(id: 'e2', sourceNodeId: 'b', sourcePortId: 'out', targetNodeId: 'a', targetPortId: 'in'),
        WorkflowEdge(id: 'e3', sourceNodeId: 'b', sourcePortId: 'out', targetNodeId: 'l', targetPortId: 'in'),
      ],
    );
    expect(const WorkflowGraphProcessor().hasDisallowedCycle(doc, catalog), isTrue);

    doc.allowLoops = true;
    expect(const WorkflowGraphProcessor().hasDisallowedCycle(doc, catalog), isFalse);
    expect(
      const WorkflowJsonCodec().decode(const WorkflowJsonCodec().encode(doc)).allowLoops,
      isTrue,
    );
  });

  test('WorkflowValidator reports duplicate connections on single-cardinality ports', () {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.singleIn',
        displayName: 'Single Input',
        category: 'Custom',
        ports: [
          WorkflowPortDefinition(id: 'in', name: 'one', direction: WorkflowPortDirection.input, multiple: false),
        ],
      ),
    ]);
    final doc = WorkflowDocument(
      id: 'wf_mult',
      nodes: [
        WorkflowNode(id: 's1', definitionId: 'trigger.webhook', title: 'S1'),
        WorkflowNode(id: 's2', definitionId: 'trigger.webhook', title: 'S2'),
        WorkflowNode(id: 't1', definitionId: 'custom.singleIn', title: 'T1'),
      ],
      edges: [
        WorkflowEdge(id: 'e1', sourceNodeId: 's1', sourcePortId: 'out', targetNodeId: 't1', targetPortId: 'in'),
        WorkflowEdge(id: 'e2', sourceNodeId: 's2', sourcePortId: 'out', targetNodeId: 't1', targetPortId: 'in'),
      ],
    );
    final issues = const WorkflowValidator().validate(doc, catalog);
    expect(issues.any((i) => i.ruleId == 'wf-port-multiplicity'), isTrue);
  });
}
