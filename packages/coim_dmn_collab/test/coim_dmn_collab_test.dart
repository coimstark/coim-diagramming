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

      // Rename + table cell edit sync cleanly over WebSocket
      mA.dmnModeling.updateNodeDetails('dec_tier', name: 'Risk Tier', typeRef: 'string');
      mA.dmnModeling.setRuleCell('dec_tier', ruleIndex: 0, isInput: false, columnIndex: 0, expression: '"prime"');
      await Future<void>.delayed(const Duration(milliseconds: 140));
      expect(mB.definitions!.decisionById('dec_tier')!.name, 'Risk Tier');
      final dtB = mB.definitions!.decisionById('dec_tier')!.decisionLogic! as DmnDecisionTable;
      expect(dtB.rules.first.outputEntries.first, '"prime"');

      // Remote ops must not pollute local commandStack undo!
      final mFresh = HeadlessDmnModeler()..createBlankDiagram(name: 'Fresh');
      final aFresh = DmnCollabAdapter(
        modeler: mFresh,
        documentId: 'dmn_fresh',
        clientId: 'c_f',
        userId: 'carol',
      );
      final createOp = CollabOperation(
        opId: 'remote_1',
        clientId: 'c_x',
        userId: 'dave',
        documentId: 'dmn_fresh',
        baseRevision: 0,
        timestampUtc: DateTime.utc(2026, 12, 19),
        mutations: const <CollabMutation>[
          CreateElementMutation(
            elementId: 'dec_remote',
            elementType: DmnSceneBuilder.decisionType,
            parentId: 'DMNDiagram_1',
            x: 100,
            y: 100,
            width: 180,
            height: 80,
            properties: <String, Object?>{'name': 'Remote Decision'},
          ),
        ],
      );
      expect(aFresh.applyOperation(createOp, isRemote: true), isTrue);
      expect(mFresh.definitions!.decisionById('dec_remote')?.name, 'Remote Decision');
      expect(mFresh.canUndo, isFalse);
      aFresh.dispose();
      mFresh.dispose();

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

  test('DmnCollabAdapter emits granular mutations with true inverses and validates ops', () {
    final m = HeadlessDmnModeler()..createBlankDiagram();
    final emitted = <CollabOperation>[];
    final a = DmnCollabAdapter(
      modeler: m,
      documentId: 'dmn_g',
      clientId: 'c_g',
      userId: 'alice',
    )..onLocalOperation = emitted.add;

    final dec = m.dmnModeling.createDecision(id: 'd1', name: 'Dec 1');
    final inp = m.dmnModeling.createInputData(id: 'i1', name: 'Inp 1');
    m.dmnModeling.connect(inp.id, dec.id, id: 'r1');
    m.dmnModeling.updateNodeDetails(dec.id, name: 'Renamed', typeRef: 'string');
    m.dmnModeling.setHitPolicy(dec.id, DmnHitPolicy.first);
    m.dmnModeling.setRuleCell(dec.id, ruleIndex: 0, isInput: true, columnIndex: 0, expression: '>= 10');
    m.dmnModeling.addInputClause(dec.id, label: 'Flag', expression: 'flag');
    m.dmnModeling.setLiteralExpression(dec.id, 'score + 1');
    m.dmnModeling.setContextEntry(dec.id, index: 0, name: 'x', expression: '2');
    m.dmnModeling.runAutoLayout();

    expect(emitted[0].mutations.single, isA<CreateElementMutation>());
    expect(emitted[0].inverseMutations!.single, isA<DeleteElementMutation>());
    expect(emitted[1].mutations.single, isA<CreateElementMutation>());
    expect(emitted[2].mutations.single, isA<CreateConnectionMutation>());
    expect(emitted[3].mutations.single, isA<UpdatePropertiesMutation>());
    expect(emitted[4].mutations.single, isA<UpdatePropertiesMutation>());
    expect(emitted[5].mutations.single, isA<UpdatePropertiesMutation>());
    expect(emitted[6].mutations.single, isA<UpdatePropertiesMutation>());
    expect(emitted[7].mutations.single, isA<UpdatePropertiesMutation>());
    expect(emitted[8].mutations.single, isA<UpdatePropertiesMutation>());
    // Only autoLayout uses documentReplace fallback.
    expect(emitted[9].mutations.single, isA<DomainCustomMutation>());

    final parents = a.parentMap();
    expect(parents['DMNDiagram_1'], isNull);
    expect(parents['d1'], 'DMNDiagram_1');
    expect(parents['i1'], 'DMNDiagram_1');

    final badConn = a.validateOperation(
      CollabOperation(
        opId: 'bad_c',
        clientId: 'c_g',
        userId: 'alice',
        documentId: 'dmn_g',
        baseRevision: 0,
        timestampUtc: DateTime.utc(2026, 12, 19),
        mutations: const <CollabMutation>[
          CreateConnectionMutation(
            connectionId: 'r_bad',
            connectionType: DmnSceneBuilder.infoReqType,
            sourceId: 'd1',
            targetId: 'i1',
            parentId: 'DMNDiagram_1',
          ),
        ],
      ),
    );
    expect(badConn.isValid, isFalse);

    const serverValidator = DmnCollabServerValidator();
    final badTable = serverValidator.validateOperation(
      operation: CollabOperation(
        opId: 'bad_t',
        clientId: 'c_g',
        userId: 'alice',
        documentId: 'dmn_g',
        baseRevision: 0,
        timestampUtc: DateTime.utc(2026, 12, 19),
        mutations: <CollabMutation>[
          UpdatePropertiesMutation(
            elementId: 'd1',
            properties: <String, Object?>{
              'decisionTable': DmnDecisionTable(
                id: 'dt_bad',
                hitPolicy: DmnHitPolicy.unique,
                aggregation: DmnBuiltinAggregator.sum,
              ).toJson(),
            },
          ),
        ],
      ),
      latestSnapshot: null,
      committedOps: const <CollabOperation>[],
    );
    expect(badTable.isValid, isFalse);
    expect(badTable.structuralErrors.length, greaterThanOrEqualTo(2));

    a.dispose();
    m.dispose();
  });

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
