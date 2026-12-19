import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_mindmap_collab/coim_mindmap_collab.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live Mind Map editors sync granular semantic ops without polluting remote commandStack', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(tokens: const {
        'tok-a': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
        'tok-b': CollabAuthPrincipal(userId: 'bob', displayName: 'Bob', defaultRole: CollabRole.editor),
      }),
      validators: const {'mindmap': MindMapCollabServerValidator()},
    );
    await server.start(port: 0);
    final mA = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Plan');
    final mB = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Plan');
    final aA = MindMapCollabAdapter(modeler: mA, documentId: 'mm_1', clientId: 'c_a', userId: 'alice');
    final aB = MindMapCollabAdapter(modeler: mB, documentId: 'mm_1', clientId: 'c_b', userId: 'bob');
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(documentId: 'mm_1', domain: 'mindmap', clientId: 'c_a', userId: 'alice', displayName: 'Alice', transport: tA, adapter: aA);
    final sB = CollabSessionController(documentId: 'mm_1', domain: 'mindmap', clientId: 'c_b', userId: 'bob', displayName: 'Bob', transport: tB, adapter: aB);
    await sA.connect();
    await sB.connect();

    mA.mindMapModeling.addChildTopic('root', id: 't1', title: 'Launch');
    mA.mindMapModeling.addChildTopic('root', id: 't2', title: 'Marketing');
    mA.mindMapModeling.updateTopic('t1', title: 'Launch v1', notes: 'Ship it', priority: 1);
    mA.mindMapModeling.addRelationship('t1', 't2', id: 'r1', label: 'drives');
    mA.mindMapModeling.reparentSubtree('t2', 't1');
    await Future<void>.delayed(const Duration(milliseconds: 220));

    expect(mB.document!.root.findById('t1')?.title, 'Launch v1');
    expect(mB.document!.root.findById('t1')?.notes, 'Ship it');
    expect(mB.document!.root.findById('t1')?.priority, 1);
    expect(mB.document!.root.findParentOf('t2')?.id, 't1');
    expect(mB.document!.relationships.single.label, 'drives');
    expect(mB.canUndo, isFalse);

    expect(aB.parentMap()['root'], isNull);
    expect(aB.parentMap()['t1'], 'root');
    expect(aB.parentMap()['t2'], 't1');

    mA.mindMapModeling.deleteTopic('t2');
    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(mB.document!.root.findById('t2'), isNull);
    expect(mB.document!.relationships, isEmpty);
    expect(mB.canUndo, isFalse);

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

  test('adapter emits granular semantic ops with true inverseMutations', () {
    final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Plan');
    final adapter = MindMapCollabAdapter(modeler: m, documentId: 'mm_2', clientId: 'c1', userId: 'u1');
    final captured = <CollabOperation>[];
    adapter.onLocalOperation = captured.add;
    addTearDown(() {
      adapter.dispose();
      m.dispose();
    });

    m.mindMapModeling.addChildTopic('root', id: 'a', title: 'A');
    expect(captured.last.mutations.single, isA<CreateElementMutation>());
    expect(captured.last.inverseMutations!.single, isA<DeleteElementMutation>());

    m.mindMapModeling.addChildTopic('a', id: 'a1', title: 'A1');
    m.mindMapModeling.updateTopic('a', title: 'Alpha');
    expect(captured.last.mutations.single, isA<UpdatePropertiesMutation>());
    expect(
      (captured.last.inverseMutations!.single as UpdatePropertiesMutation).properties['title'],
      'A',
    );

    m.mindMapModeling.addChildTopic('root', id: 'b', title: 'B');
    m.mindMapModeling.reparentSubtree('b', 'a');
    expect(captured.last.mutations.single, isA<ReparentElementMutation>());
    expect(
      (captured.last.inverseMutations!.single as ReparentElementMutation).newParentId,
      'root',
    );

    m.mindMapModeling.addRelationship('a', 'b', id: 'rel1', label: 'links');
    expect(captured.last.mutations.single, isA<CreateConnectionMutation>());
    expect(captured.last.inverseMutations!.single, isA<DeleteElementMutation>());

    m.mindMapModeling.deleteTopic('a');
    expect(captured.last.mutations.first, isA<DeleteElementMutation>());
    expect(captured.last.inverseMutations!.first, isA<CreateElementMutation>());
  });

  test('MindMapCollabServerValidator rejects root deletion, unknown parents, and cycle reparenting', () {
    final m = HeadlessMindMapModeler()..createBlankMindMap(rootTitle: 'Root');
    addTearDown(m.dispose);
    m.mindMapModeling.addChildTopic('root', id: 'a', title: 'A');
    m.mindMapModeling.addChildTopic('a', id: 'a1', title: 'A1');
    final snap = CollabSnapshot(
      documentId: 'mm_v',
      domain: 'mindmap',
      revision: 0,
      serializedDocument: m.exportJson(pretty: false),
      format: 'mindmap-json',
      createdAtUtc: DateTime.now().toUtc(),
    );
    const validator = MindMapCollabServerValidator();
    CollabOperation op(List<CollabMutation> muts) => CollabOperation(
      opId: 'op_1',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'mm_v',
      baseRevision: 0,
      timestampUtc: DateTime.now().toUtc(),
      mutations: muts,
    );

    // Reject root deletion.
    expect(
      validator.validateOperation(
        operation: op(const [DeleteElementMutation(elementId: 'root')]),
        latestSnapshot: snap,
        committedOps: const [],
      ).isValid,
      isFalse,
    );

    // Reject unknown parent creation.
    expect(
      validator.validateOperation(
        operation: op(const [
          CreateElementMutation(
            elementId: 'x',
            elementType: 'mm:Topic',
            parentId: 'ghost',
            x: 0,
            y: 0,
            width: 120,
            height: 40,
          ),
        ]),
        latestSnapshot: snap,
        committedOps: const [],
      ).isValid,
      isFalse,
    );

    // Reject cycle reparenting (moving 'a' under its own child 'a1').
    expect(
      validator.validateOperation(
        operation: op(const [
          ReparentElementMutation(elementId: 'a', newParentId: 'a1', previousParentId: 'root'),
        ]),
        latestSnapshot: snap,
        committedOps: const [],
      ).isValid,
      isFalse,
    );

    // Accept valid reparenting ('a1' directly to 'root').
    expect(
      validator.validateOperation(
        operation: op(const [
          ReparentElementMutation(elementId: 'a1', newParentId: 'root', previousParentId: 'a'),
        ]),
        latestSnapshot: snap,
        committedOps: const [],
      ).isValid,
      isTrue,
    );
  });
}
