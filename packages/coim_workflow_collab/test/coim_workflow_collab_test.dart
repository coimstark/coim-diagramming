import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_collab/coim_workflow_collab.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live Workflow editors sync nodes, properties, move, and resize over WebSocket', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(tokens: const {
        'tok-a': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
        'tok-b': CollabAuthPrincipal(userId: 'bob', displayName: 'Bob', defaultRole: CollabRole.editor),
      }),
      validators: const {'workflow': WorkflowCollabServerValidator()},
    );
    await server.start(port: 0);
    final mA = HeadlessWorkflowModeler()..createBlankWorkflow();
    final mB = HeadlessWorkflowModeler()..createBlankWorkflow();
    final aA = WorkflowCollabAdapter(modeler: mA, documentId: 'wf_1', clientId: 'c_a', userId: 'alice');
    final aB = WorkflowCollabAdapter(modeler: mB, documentId: 'wf_1', clientId: 'c_b', userId: 'bob');
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(documentId: 'wf_1', domain: 'workflow', clientId: 'c_a', userId: 'alice', displayName: 'Alice', transport: tA, adapter: aA);
    final sB = CollabSessionController(documentId: 'wf_1', domain: 'workflow', clientId: 'c_b', userId: 'bob', displayName: 'Bob', transport: tB, adapter: aB);
    await sA.connect();
    await sB.connect();

    final g = mA.workflowModeling.createGroup(id: 'g_1', name: 'Ingress', x: 20, y: 20, width: 320, height: 200);
    final n = mA.workflowModeling.createNodeFromCatalog('action.http', id: 'n_http', x: 40, y: 60)!;
    mA.workflowModeling.assignNodeToGroup(n.id, g.id);
    mA.workflowModeling.setProperty(n.id, 'url', 'https://api.coim.uk/orders');

    final nShape = mA.elementRegistry.get('n_http')! as DiagramShape;
    mA.diagram.modeling.moveElements([nShape], const DiagramPoint(50, 30));

    final gShape = mA.elementRegistry.get('g_1')! as DiagramShape;
    mA.diagram.modeling.resizeShape(gShape, const DiagramRect(20, 20, 480, 280));

    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect(mB.document!.nodeById('n_http')?.properties['url'], 'https://api.coim.uk/orders');
    expect(mB.document!.nodeById('n_http')?.x, 90);
    expect(mB.document!.nodeById('n_http')?.y, 90);
    expect(mB.document!.nodeById('n_http')?.groupId, 'g_1');
    expect(mB.document!.groupById('g_1')?.width, 480);
    expect(mB.document!.groupById('g_1')?.height, 280);
    // Remote operations must NOT be pushed onto Bob's local undo stack.
    expect(mB.canUndo, isFalse);
    expect(aB.parentMap()['n_http'], 'g_1');
    expect(aB.parentMap()['g_1'], 'wf_1');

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

  test('WorkflowCollabAdapter emits granular semantic ops with inverseMutations and avoids bulk-move duplicates', () {
    final m = HeadlessWorkflowModeler()..createBlankWorkflow();
    final adapter = WorkflowCollabAdapter(modeler: m, documentId: 'wf_1', clientId: 'c1', userId: 'u1');
    final captured = <CollabOperation>[];
    adapter.onLocalOperation = captured.add;

    final a = m.workflowModeling.createNodeFromCatalog('trigger.webhook', id: 'n1', x: 10, y: 20)!;
    final b = m.workflowModeling.createNodeFromCatalog('action.http', id: 'n2', x: 260, y: 20)!;
    m.workflowModeling.connect(a.id, 'out', b.id, 'in', id: 'e1', label: 'fire');
    m.workflowModeling.setProperty(b.id, 'url', 'https://example.org');
    final n1Shape = m.elementRegistry.get('n1')! as DiagramShape;
    m.diagram.modeling.moveElements([n1Shape], const DiagramPoint(40, 15));

    expect(captured[0].mutations.single, isA<CreateElementMutation>());
    expect(captured[0].inverseMutations!.single, isA<DeleteElementMutation>());
    expect(captured[2].mutations.single, isA<CreateConnectionMutation>());
    expect(captured[2].inverseMutations!.single, isA<DeleteElementMutation>());
    expect(captured[3].mutations.single, isA<UpdatePropertiesMutation>());
    expect(captured[3].inverseMutations!.single, isA<UpdatePropertiesMutation>());
    // elements.move must emit exactly one MoveElementMutation (not duplicated by inner shape.move).
    final moveOps = captured[4].mutations.whereType<MoveElementMutation>().toList();
    expect(moveOps.length, 1);
    expect(moveOps.single.dx, 40);
    expect(moveOps.single.dy, 15);
    expect((captured[4].inverseMutations!.single as MoveElementMutation).dx, -40);

    // Applying inverse of createEdge removes edge without polluting commandStack.
    m.commandStack.clear();
    adapter.applyOperation(
      CollabOperation(
        opId: 'inv_1',
        clientId: 'c2',
        userId: 'u2',
        documentId: 'wf_1',
        baseRevision: 1,
        timestampUtc: DateTime.now().toUtc(),
        mutations: captured[2].inverseMutations!,
      ),
      isRemote: true,
    );
    expect(m.document!.edges, isEmpty);
    expect(m.canUndo, isFalse);

    adapter.dispose();
    m.dispose();
  });

  test('WorkflowCollabServerValidator validates port existence, direction, multiplicity, and type compatibility', () {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.numOut',
        displayName: 'Number Out',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 'n', name: 'num', direction: WorkflowPortDirection.output, dataType: 'number', multiple: false)],
      ),
      WorkflowNodeDefinition(
        id: 'custom.strIn',
        displayName: 'String In',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 's', name: 'str', direction: WorkflowPortDirection.input, dataType: 'string', multiple: false)],
      ),
      WorkflowNodeDefinition(
        id: 'custom.numIn',
        displayName: 'Number In',
        category: 'Custom',
        ports: [WorkflowPortDefinition(id: 'ni', name: 'num', direction: WorkflowPortDirection.input, dataType: 'number', multiple: false)],
      ),
    ]);
    final validator = WorkflowCollabServerValidator(catalog: catalog);
    final baseDoc = WorkflowDocument(
      id: 'wf_v',
      nodes: [
        WorkflowNode(id: 'a', definitionId: 'custom.numOut', title: 'A'),
        WorkflowNode(id: 'b', definitionId: 'custom.strIn', title: 'B'),
        WorkflowNode(id: 'c', definitionId: 'custom.numIn', title: 'C'),
        WorkflowNode(id: 'd', definitionId: 'custom.numIn', title: 'D'),
      ],
    );
    final snap = CollabSnapshot(
      documentId: 'wf_v',
      domain: 'workflow',
      revision: 1,
      serializedDocument: const WorkflowJsonCodec().encode(baseDoc, pretty: false),
      format: 'workflow-json',
      createdAtUtc: DateTime.now().toUtc(),
    );

    CollabOperation connOp(String id, String src, String sp, String tgt, String tp) => CollabOperation(
      opId: 'op_$id',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'wf_v',
      baseRevision: 1,
      timestampUtc: DateTime.now().toUtc(),
      mutations: [
        CreateConnectionMutation(
          connectionId: id,
          connectionType: 'wf:Edge',
          sourceId: src,
          targetId: tgt,
          parentId: 'wf_v',
          properties: {'sourcePortId': sp, 'targetPortId': tp},
        ),
      ],
    );

    // Incompatible types (number -> string) rejected.
    final badType = validator.validateOperation(operation: connOp('e_bad', 'a', 'n', 'b', 's'), latestSnapshot: snap, committedOps: const []);
    expect(badType.isValid, isFalse);
    expect(badType.domainErrors.single, contains('incompatible port types'));

    // Missing port rejected.
    final badPort = validator.validateOperation(operation: connOp('e_miss', 'a', 'missing', 'c', 'ni'), latestSnapshot: snap, committedOps: const []);
    expect(badPort.isValid, isFalse);
    expect(badPort.domainErrors.single, contains('missing source port'));

    // Wrong direction rejected (both source and target directions reported).
    final badDir = validator.validateOperation(operation: connOp('e_dir', 'c', 'ni', 'a', 'n'), latestSnapshot: snap, committedOps: const []);
    expect(badDir.isValid, isFalse);
    expect(badDir.domainErrors.any((e) => e.contains('output port')), isTrue);
    expect(badDir.domainErrors.any((e) => e.contains('input port')), isTrue);

    // Valid connection accepted.
    final ok = connOp('e_ok', 'a', 'n', 'c', 'ni');
    expect(validator.validateOperation(operation: ok, latestSnapshot: snap, committedOps: const []).isValid, isTrue);

    // Second edge from single-cardinality output port rejected when first is committed.
    final dup = validator.validateOperation(operation: connOp('e_dup', 'a', 'n', 'd', 'ni'), latestSnapshot: snap, committedOps: [ok]);
    expect(dup.isValid, isFalse);
    expect(dup.domainErrors.single, contains('only one connection'));
  });
}
