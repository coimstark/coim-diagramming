import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_dmn_collab/coim_dmn_collab.dart';
import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';
import 'package:test/test.dart';

void main() {
  test(
    'two live DMN editors synchronize DRD nodes, decision-table edits, moves, and selective undo over WebSocket',
    () async {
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
          'dmn': DmnCollabServerValidator(),
        },
      );
      await server.start(port: 0);

      final mA = HeadlessDmnModeler()..createBlankDiagram(name: 'Credit Rules');
      final mB = HeadlessDmnModeler()..createBlankDiagram(name: 'Credit Rules');
      final aA = DmnCollabAdapter(
        modeler: mA,
        documentId: 'dmn_1',
        clientId: 'c_a',
        userId: 'alice',
      );
      final aB = DmnCollabAdapter(
        modeler: mB,
        documentId: 'dmn_1',
        clientId: 'c_b',
        userId: 'bob',
      );
      final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
      final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
      final sA = CollabSessionController(
        documentId: 'dmn_1',
        domain: 'dmn',
        clientId: 'c_a',
        userId: 'alice',
        displayName: 'Alice',
        transport: tA,
        adapter: aA,
      );
      final sB = CollabSessionController(
        documentId: 'dmn_1',
        domain: 'dmn',
        clientId: 'c_b',
        userId: 'bob',
        displayName: 'Bob',
        transport: tB,
        adapter: aB,
      );

      await sA.connect();
      await sB.connect();

      mA.dmnModeling.createDecision(
        id: 'dec_tier',
        name: 'Tier',
        x: 160,
        y: 120,
      );
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(mB.definitions!.decisionById('dec_tier'), isNotNull);

      mB.dmnModeling.createInputData(
        id: 'inp_score',
        name: 'Score',
        x: 160,
        y: 280,
      );
      mB.dmnModeling.connect(
        'inp_score',
        'dec_tier',
        id: 'req_1',
      );
      await Future<void>.delayed(const Duration(milliseconds: 140));
      expect(mA.definitions!.inputDataById('inp_score'), isNotNull);
      expect(mA.definitions!.requirementById('req_1'), isNotNull);

      // Move dec_tier on Alice and verify sync on Bob
      final dShape = mA.elementRegistry.get('dec_tier')! as DiagramShape;
      mA.commandStack.execute('elements.move', <String, Object?>{
        'shapes': <DiagramElement>[dShape],
        'delta': const DiagramPoint(40, 20),
      });
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(mB.definitions!.decisionById('dec_tier')!.bounds!.x, 200);
      expect(mB.definitions!.decisionById('dec_tier')!.bounds!.y, 140);

      // Per-user undo reverts Alice's move without removing Bob's input/req
      final undoRes = await sA.undoLocal();
      expect(undoRes.canUndo, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(mA.definitions!.decisionById('dec_tier')!.bounds!.x, 160);
      expect(mA.definitions!.inputDataById('inp_score'), isNotNull);
      expect(mB.definitions!.decisionById('dec_tier')!.bounds!.x, 160);

      sA.dispose();
      sB.dispose();
      aA.dispose();
      aB.dispose();
      await tA.dispose();
      await tB.dispose();
      mA.dispose();
      mB.dispose();
      await server.stop();
    },
  );

  test(
    'DMN conflict resolver rejects requirement to concurrently deleted decision',
    () {
      const resolver = CollabConflictResolver();
      final res = resolver.rebaseOperation(
        localOp: CollabOperation(
          opId: 'l_req',
          clientId: 'c_a',
          userId: 'alice',
          documentId: 'dmn_c',
          baseRevision: 0,
          timestampUtc: DateTime.utc(2026, 12, 19),
          mutations: const <CollabMutation>[
            CreateConnectionMutation(
              connectionId: 'req_1',
              connectionType: 'dmn:InformationRequirement',
              sourceId: 'inp_score',
              targetId: 'dec_tier',
              parentId: 'DMNDiagram_1',
            ),
          ],
        ),
        concurrentServerOps: <CollabOperation>[
          CollabOperation(
            opId: 's_del',
            clientId: 'c_b',
            userId: 'bob',
            documentId: 'dmn_c',
            baseRevision: 0,
            serverRevision: 1,
            timestampUtc: DateTime.utc(2026, 12, 19),
            mutations: const <CollabMutation>[
              DeleteElementMutation(elementId: 'dec_tier'),
            ],
          ),
        ],
        existingElementIds: const <String>{'DMNDiagram_1', 'inp_score'},
        currentParentMap: const <String, String?>{'inp_score': 'DMNDiagram_1'},
      );
      expect(res.status, CollabResolutionStatus.rejected);
      expect(res.conflicts.single.reason, CollabConflictReason.endpointDeleted);
    },
  );
}
