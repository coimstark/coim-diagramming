import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_collab/coim_flowchart_collab.dart';
import 'package:coim_flowchart_modeler/coim_flowchart_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live Flowchart editors sync granular ops, move, resize, keep remote undo stack clean, and support undoLocal', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const {
          'tok-a': CollabAuthPrincipal(
            userId: 'alice',
            displayName: 'Alice',
            defaultRole: CollabRole.owner,
          ),
          'tok-b': CollabAuthPrincipal(
            userId: 'bob',
            displayName: 'Bob',
            defaultRole: CollabRole.editor,
          ),
        },
      ),
      validators: const {'flowchart': FlowchartCollabServerValidator()},
    );
    await server.start(port: 0);
    final mA = HeadlessFlowchartModeler()..createBlankFlowchart();
    final mB = HeadlessFlowchartModeler()..createBlankFlowchart();
    final aA = FlowchartCollabAdapter(
      modeler: mA,
      documentId: 'fc_1',
      clientId: 'c_a',
      userId: 'alice',
    );
    final aB = FlowchartCollabAdapter(
      modeler: mB,
      documentId: 'fc_1',
      clientId: 'c_b',
      userId: 'bob',
    );
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(
      documentId: 'fc_1',
      domain: 'flowchart',
      clientId: 'c_a',
      userId: 'alice',
      displayName: 'Alice',
      transport: tA,
      adapter: aA,
    );
    final sB = CollabSessionController(
      documentId: 'fc_1',
      domain: 'flowchart',
      clientId: 'c_b',
      userId: 'bob',
      displayName: 'Bob',
      transport: tB,
      adapter: aB,
    );
    await sA.connect();
    await sB.connect();

    // Create swimlane, two nodes, and an edge on A.
    mA.flowchartModeling.createSwimlane(id: 'lane1', name: 'Main');
    mA.flowchartModeling.createNode(
      id: 'n1',
      label: 'Start',
      kind: FlowchartNodeKind.terminator,
      x: 100,
      y: 100,
    );
    mA.flowchartModeling.createNode(
      id: 'n2',
      label: 'End',
      kind: FlowchartNodeKind.terminator,
      x: 300,
      y: 100,
    );
    mA.flowchartModeling.connect('n1', 'n2', id: 'e1', label: 'go');
    await Future<void>.delayed(const Duration(milliseconds: 160));

    expect(mB.document!.nodeById('n1')?.label, 'Start');
    expect(mB.document!.nodeById('n2')?.label, 'End');
    expect(mB.document!.edgeById('e1')?.label, 'go');
    // Remote ops MUST NOT pollute B's local commandStack.
    expect(mB.canUndo, isFalse);

    // Move n1 via shape.move and resize lane1 via shape.resize on A.
    final n1ShapeA = mA.elementRegistry.get('n1')! as DiagramShape;
    mA.diagram.modeling.moveShape(n1ShapeA, const DiagramPoint(40, 25));
    final laneShapeA = mA.elementRegistry.get('lane1')! as DiagramShape;
    mA.diagram.modeling.resizeShape(laneShapeA, const DiagramRect(40, 40, 920, 260));
    await Future<void>.delayed(const Duration(milliseconds: 160));

    expect(mB.document!.nodeById('n1')?.x, 140);
    expect(mB.document!.nodeById('n1')?.y, 125);
    expect(mB.document!.swimlaneById('lane1')?.width, 920);
    expect(mB.document!.swimlaneById('lane1')?.height, 260);
    expect(mB.canUndo, isFalse);

    // Bulk elements.move must dedupe shape.move so n1/n2 move exactly once.
    final n1ShapeA2 = mA.elementRegistry.get('n1')! as DiagramShape;
    final n2ShapeA2 = mA.elementRegistry.get('n2')! as DiagramShape;
    mA.diagram.modeling.moveElements(
      <DiagramElement>[n1ShapeA2, n2ShapeA2],
      const DiagramPoint(10, 15),
    );
    await Future<void>.delayed(const Duration(milliseconds: 160));
    expect(mB.document!.nodeById('n1')?.x, 150);
    expect(mB.document!.nodeById('n1')?.y, 140);
    expect(mB.document!.nodeById('n2')?.x, 310);
    expect(mB.document!.nodeById('n2')?.y, 115);

    // B edits n2 label concurrently, then A calls undoLocal() to undo bulk move only.
    mB.flowchartModeling.updateNode('n2', label: 'Finish');
    await Future<void>.delayed(const Duration(milliseconds: 160));
    expect(mA.document!.nodeById('n2')?.label, 'Finish');

    final undoRes = await sA.undoLocal();
    expect(undoRes.canUndo, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 160));

    expect(mA.document!.nodeById('n1')?.x, 140);
    expect(mB.document!.nodeById('n1')?.x, 140);
    // B's concurrent label edit is preserved!
    expect(mA.document!.nodeById('n2')?.label, 'Finish');
    expect(mB.document!.nodeById('n2')?.label, 'Finish');

    sA.dispose();
    sB.dispose();
    aA.dispose();
    aB.dispose();
    await tA.dispose();
    await tB.dispose();
    mA.dispose();
    mB.dispose();
    await server.stop();
  });

  test('adapter emits granular mutations, real parentMap, and validates operations', () {
    final catalog = FlowchartNodeCatalog(const [
      FlowchartCustomNodeDefinition(
        typeKey: 'gate',
        displayName: 'Gate',
        maxOutgoing: 1,
      ),
    ]);
    final m = HeadlessFlowchartModeler(catalog: catalog)..createBlankFlowchart();
    addTearDown(m.dispose);
    final adapter = FlowchartCollabAdapter(
      modeler: m,
      documentId: 'fc_1',
      clientId: 'c1',
      userId: 'u1',
    );
    addTearDown(adapter.dispose);

    final emitted = <CollabOperation>[];
    adapter.onLocalOperation = emitted.add;

    m.flowchartModeling.createSwimlane(id: 'l1', name: 'Lane 1');
    m.flowchartModeling.createGroup(id: 'g1', name: 'Group 1');
    m.flowchartModeling.createNode(
      id: 'n1',
      label: 'Gate',
      kind: FlowchartNodeKind.custom,
      customTypeKey: 'gate',
      swimlaneId: 'l1',
      groupId: 'g1',
    );
    m.flowchartModeling.createNode(
      id: 'n2',
      label: 'Next',
      kind: FlowchartNodeKind.process,
      swimlaneId: 'l1',
    );
    m.flowchartModeling.connect('n1', 'n2', id: 'e1');

    expect(emitted[0].mutations.single, isA<CreateElementMutation>());
    expect(emitted[1].mutations.single, isA<CreateElementMutation>());
    expect(emitted[2].mutations.single, isA<CreateElementMutation>());
    expect(emitted[4].mutations.single, isA<CreateConnectionMutation>());
    expect(emitted[4].inverseMutations!.single, isA<DeleteElementMutation>());

    final parents = adapter.parentMap();
    expect(parents['n1'], 'g1');
    expect(parents['n2'], 'l1');
    expect(parents['l1'], 'fc_1');

    // Validation catches self-loops, missing nodes, duplicate IDs, and maxOutgoing.
    final badOp = CollabOperation(
      opId: 'bad',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'fc_1',
      baseRevision: 0,
      timestampUtc: DateTime.now().toUtc(),
      mutations: const <CollabMutation>[
        CreateElementMutation(
          elementId: 'n1',
          elementType: 'fc:process',
          parentId: 'fc_1',
          x: 0,
          y: 0,
          width: 100,
          height: 60,
        ),
        CreateConnectionMutation(
          connectionId: 'e_self',
          connectionType: 'fc:Edge',
          sourceId: 'n2',
          targetId: 'n2',
          parentId: 'fc_1',
        ),
        CreateConnectionMutation(
          connectionId: 'e_max',
          connectionType: 'fc:Edge',
          sourceId: 'n1',
          targetId: 'n2',
          parentId: 'fc_1',
        ),
      ],
    );
    final res = adapter.validateOperation(badOp);
    expect(res.isValid, isFalse);
    expect(res.structuralErrors, isNotEmpty);
    expect(res.domainErrors.length, 2);

    // Server validator enforces duplicate ID, self-loop, missing node, and maxOutgoing.
    final srvValidator = FlowchartCollabServerValidator(catalog: catalog);
    final snap = CollabSnapshot(
      documentId: 'fc_1',
      domain: 'flowchart',
      revision: 0,
      serializedDocument: adapter.exportSnapshot(),
      format: 'flowchart-json',
      createdAtUtc: DateTime.now().toUtc(),
    );
    final srvRes = srvValidator.validateOperation(
      operation: badOp,
      latestSnapshot: snap,
      committedOps: const <CollabOperation>[],
    );
    expect(srvRes.isValid, isFalse);
    expect(srvRes.structuralErrors, isNotEmpty);
    expect(srvRes.domainErrors.length, 2);
  });
}
