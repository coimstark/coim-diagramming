import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_collab/coim_erd_collab.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live ERD editors synchronize tables, columns, FKs, and moves over WebSocket', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const <String, CollabAuthPrincipal>{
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
      validators: const <String, CollabServerDomainValidator>{
        'erd': ErdCollabServerValidator(),
      },
    );
    await server.start(port: 0);

    final mA = HeadlessErdModeler()..createBlankSchema(name: 'SaaS');
    final mB = HeadlessErdModeler()..createBlankSchema(name: 'SaaS');
    final aA = ErdCollabAdapter(
      modeler: mA,
      documentId: 'erd_1',
      clientId: 'c_a',
      userId: 'alice',
    );
    final aB = ErdCollabAdapter(
      modeler: mB,
      documentId: 'erd_1',
      clientId: 'c_b',
      userId: 'bob',
    );
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(
      documentId: 'erd_1',
      domain: 'erd',
      clientId: 'c_a',
      userId: 'alice',
      displayName: 'Alice',
      transport: tA,
      adapter: aA,
    );
    final sB = CollabSessionController(
      documentId: 'erd_1',
      domain: 'erd',
      clientId: 'c_b',
      userId: 'bob',
      displayName: 'Bob',
      transport: tB,
      adapter: aB,
    );

    await sA.connect();
    await sB.connect();

    final users = mA.erdModeling.createTable(
      id: 'tbl_users',
      name: 'users',
      x: 80,
      y: 80,
    );
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.document!.tableById('tbl_users'), isNotNull);

    // Bob adds a table and links FK to users
    final projects = mB.erdModeling.createTable(
      id: 'tbl_projects',
      name: 'projects',
      x: 420,
      y: 80,
    );
    mB.erdModeling.createRelationship(
      id: 'rel_proj_user',
      sourceTableId: projects.id,
      targetTableId: users.id,
    );
    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(mA.document!.tableById('tbl_projects'), isNotNull);
    expect(mA.document!.relationshipById('rel_proj_user'), isNotNull);

    // Alice moves tbl_users -> Bob receives move delta
    final uShape = mA.elementRegistry.get('tbl_users')! as DiagramShape;
    mA.commandStack.execute('elements.move', <String, Object?>{
      'shapes': <DiagramElement>[uShape],
      'delta': const DiagramPoint(40, 20),
    });
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.document!.tableById('tbl_users')!.x, 120);
    expect(mB.document!.tableById('tbl_users')!.y, 100);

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

  test(
    'ERD conflict resolver rejects FK creation to concurrently deleted table',
    () {
      const resolver = CollabConflictResolver();
      final res = resolver.rebaseOperation(
        localOp: CollabOperation(
          opId: 'l_fk',
          clientId: 'c_a',
          userId: 'alice',
          documentId: 'erd_c',
          baseRevision: 0,
          timestampUtc: DateTime.utc(2026, 12, 19),
          mutations: const <CollabMutation>[
            CreateConnectionMutation(
              connectionId: 'rel_1',
              connectionType: 'erd:Relationship',
              sourceId: 'tbl_orders',
              targetId: 'tbl_users',
              parentId: 'erd_schema_1',
            ),
          ],
        ),
        concurrentServerOps: <CollabOperation>[
          CollabOperation(
            opId: 's_del',
            clientId: 'c_b',
            userId: 'bob',
            documentId: 'erd_c',
            baseRevision: 0,
            serverRevision: 1,
            timestampUtc: DateTime.utc(2026, 12, 19),
            mutations: const <CollabMutation>[
              DeleteElementMutation(elementId: 'tbl_users'),
            ],
          ),
        ],
        existingElementIds: const <String>{'erd_schema_1', 'tbl_orders'},
        currentParentMap: const <String, String?>{'tbl_orders': 'erd_schema_1'},
      );
      expect(res.status, CollabResolutionStatus.rejected);
      expect(res.conflicts.single.reason, CollabConflictReason.endpointDeleted);
    },
  );
}
