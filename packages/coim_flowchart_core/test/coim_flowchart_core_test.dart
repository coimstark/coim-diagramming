import 'package:coim_diagram_scene/coim_diagram_scene.dart';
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

  test('FlowchartSceneBuilder preserves surviving selected element IDs across rebuild', () {
    final scene = DiagramScene();
    addTearDown(scene.dispose);
    final doc = FlowchartDocument(
      id: 'fc_sel',
      nodes: <FlowchartNode>[
        FlowchartNode(id: 'n1', label: 'One', kind: FlowchartNodeKind.process),
        FlowchartNode(id: 'n2', label: 'Two', kind: FlowchartNodeKind.process),
      ],
    );
    const FlowchartSceneBuilder().build(doc, scene);
    scene.selection.select(<DiagramElement>[
      scene.elementRegistry.get('n1')!,
      scene.elementRegistry.get('n2')!,
    ]);
    doc.nodes.removeWhere((n) => n.id == 'n2');
    const FlowchartSceneBuilder().build(doc, scene);
    expect(scene.selection.selectedElements.map((e) => e.id).toList(), <String>['n1']);
  });

  test('FlowchartSceneBuilder computes LR orthogonal and curved bezier routing', () {
    final scene = DiagramScene();
    addTearDown(scene.dispose);
    final doc = FlowchartDocument(
      id: 'fc_route',
      direction: FlowchartDirection.leftRight,
      nodes: <FlowchartNode>[
        FlowchartNode(id: 'a', label: 'A', kind: FlowchartNodeKind.process, x: 40, y: 100, width: 120, height: 60),
        FlowchartNode(id: 'b', label: 'B', kind: FlowchartNodeKind.process, x: 260, y: 180, width: 120, height: 60),
      ],
      edges: <FlowchartEdge>[
        FlowchartEdge(id: 'e_ortho', sourceId: 'a', targetId: 'b', routing: FlowchartRoutingStyle.orthogonal),
        FlowchartEdge(id: 'e_curve', sourceId: 'a', targetId: 'b', routing: FlowchartRoutingStyle.curved, label: 'Curved'),
      ],
    );
    const FlowchartSceneBuilder().build(doc, scene);

    final ortho = scene.elementRegistry.get('e_ortho')! as DiagramConnection;
    expect(ortho.waypoints.length, 4);
    expect(ortho.waypoints.first, const DiagramPoint(160, 130));
    expect(ortho.waypoints[1], const DiagramPoint(210, 130));
    expect(ortho.waypoints[2], const DiagramPoint(210, 210));
    expect(ortho.waypoints.last, const DiagramPoint(260, 210));

    final curved = scene.elementRegistry.get('e_curve')! as DiagramConnection;
    expect(curved.metadata['routing'], 'curved');
    final cp1 = curved.metadata['curveCp1']! as Map<String, double>;
    final cp2 = curved.metadata['curveCp2']! as Map<String, double>;
    expect(cp1['x']!, greaterThan(160));
    expect(cp2['x']!, lessThan(260));
    expect(curved.waypoints.first, const DiagramPoint(160, 130));
    expect(curved.waypoints.last, const DiagramPoint(260, 210));
  });

  test('FlowchartMermaidCodec decodes inline defs, chained edges, dotted/thick arrows, subgraphs, and auto-layout', () {
    const src = '''
flowchart LR
  subgraph auth ["Auth Flow"]
    A["Start"] --> B{"Valid?"} --> C(["Done"])
    B -. retry .-> A
    C ==> D[("Store")]
  end
''';
    final doc = const FlowchartMermaidCodec().decode(src);
    expect(doc.direction, FlowchartDirection.leftRight);
    expect(doc.groups.length, 1);
    expect(doc.groups.first.id, 'auth');
    expect(doc.groups.first.name, 'Auth Flow');
    expect(doc.nodes.length, 4);
    expect(doc.nodeById('A')?.label, 'Start');
    expect(doc.nodeById('B')?.kind, FlowchartNodeKind.decision);
    expect(doc.nodeById('C')?.kind, FlowchartNodeKind.terminator);
    expect(doc.nodeById('D')?.kind, FlowchartNodeKind.database);
    expect(doc.nodes.every((n) => n.groupId == 'auth'), isTrue);

    expect(doc.edges.length, 4);
    expect(doc.edges.any((e) => e.lineStyle == FlowchartEdgeStyle.dotted && e.label == 'retry'), isTrue);
    expect(doc.edges.any((e) => e.lineStyle == FlowchartEdgeStyle.thick), isTrue);

    // Deterministic layered layout in LR mode: A.x < B.x < C.x < D.x
    final ax = doc.nodeById('A')!.x;
    final bx = doc.nodeById('B')!.x;
    final cx = doc.nodeById('C')!.x;
    final dx = doc.nodeById('D')!.x;
    expect(ax, lessThan(bx));
    expect(bx, lessThan(cx));
    expect(cx, lessThan(dx));

    // Group encloses its members
    final g = doc.groups.first;
    expect(g.x, lessThan(ax));
    expect(g.x + g.width, greaterThan(dx + doc.nodeById('D')!.width));
  });

  test('DOT exporter emits cluster subgraphs and SVG exporter renders shapes, curved edges, lanes, groups, and custom colors', () {
    final catalog = FlowchartNodeCatalog(const [
      FlowchartCustomNodeDefinition(
        typeKey: 'api',
        displayName: 'API Call',
        defaultFillHex: '#E0F2FE',
        defaultStrokeHex: '#0284C7',
      ),
    ]);
    final doc = FlowchartDocument(
      id: 'fc_exp',
      name: 'Order "Flow"',
      swimlanes: <FlowchartSwimlane>[
        FlowchartSwimlane(id: 'lane_1', name: 'Backend', x: 10, y: 10, width: 520, height: 300),
      ],
      groups: <FlowchartGroup>[
        FlowchartGroup(id: 'grp_1', name: 'Payment', x: 30, y: 40, width: 460, height: 220),
      ],
      nodes: <FlowchartNode>[
        FlowchartNode(id: 'n1', label: 'A & B', kind: FlowchartNodeKind.custom, customTypeKey: 'api', laneId: 'lane_1', groupId: 'grp_1', x: 60, y: 80),
        FlowchartNode(id: 'n2', label: 'Save', kind: FlowchartNodeKind.database, laneId: 'lane_1', groupId: 'grp_1', fillHex: '#FEE2E2', strokeHex: '#DC2626', x: 280, y: 80),
      ],
      edges: <FlowchartEdge>[
        FlowchartEdge(id: 'e1', sourceId: 'n1', targetId: 'n2', label: 'OK', routing: FlowchartRoutingStyle.curved, lineStyle: FlowchartEdgeStyle.dotted),
      ],
    );

    final dot = const FlowchartDotExporter().export(doc);
    expect(dot, contains('subgraph cluster_lane_1'));
    expect(dot, contains('subgraph cluster_grp_1'));
    expect(dot, contains('style=dotted'));
    expect(dot, contains(r'Order \"Flow\"'));

    final svg = const FlowchartSvgExporter().export(doc, catalog: catalog);
    expect(svg, contains('<marker id="fc-arrow"'));
    expect(svg, contains('A &amp; B'));
    expect(svg, contains('#E0F2FE'));
    expect(svg, contains('#0284C7'));
    expect(svg, contains('#FEE2E2'));
    expect(svg, contains('#DC2626'));
    expect(svg, contains('C '));
    expect(svg, contains('stroke-dasharray="5,4"'));
    expect(svg, contains('Backend'));
    expect(svg, contains('Payment'));
  });
}
