import 'package:coim_cmmn_collab/coim_cmmn_collab.dart';
import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:test/test.dart';

void main() {
  test('two live CMMN editors sync granular ops over WebSocket without polluting remote commandStack and support per-user undoLocal', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const <String, CollabAuthPrincipal>{
          'tok-a': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
          'tok-b': CollabAuthPrincipal(userId: 'bob', displayName: 'Bob', defaultRole: CollabRole.editor),
        },
      ),
      validators: const <String, CollabServerDomainValidator>{'cmmn': CmmnCollabServerValidator()},
    );
    await server.start(port: 0);

    final mA = HeadlessCmmnModeler()..createBlankCase(name: 'Claims');
    final mB = HeadlessCmmnModeler()..createBlankCase(name: 'Claims');
    final aA = CmmnCollabAdapter(modeler: mA, documentId: 'cmmn_1', clientId: 'c_a', userId: 'alice');
    final aB = CmmnCollabAdapter(modeler: mB, documentId: 'cmmn_1', clientId: 'c_b', userId: 'bob');
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(documentId: 'cmmn_1', domain: 'cmmn', clientId: 'c_a', userId: 'alice', displayName: 'Alice', transport: tA, adapter: aA);
    final sB = CollabSessionController(documentId: 'cmmn_1', domain: 'cmmn', clientId: 'c_b', userId: 'bob', displayName: 'Bob', transport: tB, adapter: aB);
    await sA.connect();
    await sB.connect();

    // Alice creates a stage -> emits granular CreateElementMutation (not documentReplace).
    final stg = mA.cmmnModeling.createStage(id: 'Stage_1', name: 'Investigate');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.definitions!.primaryCase.casePlanModel.planItemById('Stage_1'), isNotNull);
    // Remote client commandStack must stay untouched.
    expect(mB.canUndo, isFalse);
    expect(sA.authoritativeOps.last.mutations.single, isA<CreateElementMutation>());

    // Bob adds task, milestone, and sentry link.
    final t1 = mB.cmmnModeling.createTask(id: 'Task_1', name: 'Interview', parentStageId: stg.id);
    final ms = mB.cmmnModeling.createMilestone(id: 'MS_1', name: 'Reviewed', parentStageId: stg.id);
    mB.cmmnModeling.connectWithSentry(sourcePlanItemId: t1.id, targetPlanItemId: ms.id);
    await Future<void>.delayed(const Duration(milliseconds: 160));
    expect(mA.definitions!.primaryCase.casePlanModel.criteria.length, 1);
    expect(mA.definitions!.primaryCase.casePlanModel.sentries.length, 1);
    expect(
      sB.authoritativeOps.last.mutations.any((m) => m is CreateConnectionMutation),
      isTrue,
    );

    // Alice renames the stage, Bob creates another task concurrently, Alice runs undoLocal().
    mA.cmmnModeling.renameElement('Stage_1', 'Renamed by Alice');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.definitions!.primaryCase.casePlanModel.planItemById('Stage_1')!.name, 'Renamed by Alice');
    expect(
      sA.authoritativeOps.last.mutations.single,
      isA<UpdatePropertiesMutation>(),
    );

    mB.cmmnModeling.createTask(id: 'Task_Bob', name: 'Bob Task');
    await Future<void>.delayed(const Duration(milliseconds: 120));

    final undoRes = await sA.undoLocal();
    expect(undoRes.canUndo, isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(mA.definitions!.primaryCase.casePlanModel.planItemById('Stage_1')!.name, 'Investigate');
    expect(mB.definitions!.primaryCase.casePlanModel.planItemById('Stage_1')!.name, 'Investigate');
    // Bob's concurrent task stays intact!
    expect(mA.definitions!.primaryCase.casePlanModel.planItemById('Task_Bob'), isNotNull);
    expect(mB.definitions!.primaryCase.casePlanModel.planItemById('Task_Bob'), isNotNull);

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

  test('adapter and server validator enforce cycle-free stage nesting and valid sentry references', () {
    final m = HeadlessCmmnModeler()..createBlankCase(name: 'Rules');
    final sA = m.cmmnModeling.createStage(id: 'SA', name: 'A');
    final sB = m.cmmnModeling.createStage(id: 'SB', name: 'B', parentStageId: sA.id);
    final t1 = m.cmmnModeling.createTask(id: 'T1', name: 'T1');
    final adapter = CmmnCollabAdapter(modeler: m, documentId: 'd1', clientId: 'c1', userId: 'u1');
    final cpId = m.definitions!.primaryCase.casePlanModel.id;

    expect(adapter.parentMap()[sB.id], sA.id);
    expect(adapter.parentMap()[sA.id], cpId);

    final cycleOp = CollabOperation(
      opId: 'op_cycle',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'd1',
      baseRevision: 1,
      timestampUtc: DateTime.now().toUtc(),
      mutations: <CollabMutation>[
        ReparentElementMutation(elementId: sA.id, newParentId: sB.id, previousParentId: cpId),
      ],
    );
    expect(adapter.validateOperation(cycleOp).isValid, isFalse);

    final snap = CollabSnapshot(
      documentId: 'd1',
      domain: 'cmmn',
      revision: 1,
      serializedDocument: adapter.exportSnapshot(),
      format: 'cmmn-json',
      createdAtUtc: DateTime.now().toUtc(),
    );
    const validator = CmmnCollabServerValidator();
    expect(
      validator.validateOperation(operation: cycleOp, latestSnapshot: snap, committedOps: const []).isValid,
      isFalse,
    );

    final badSentryOp = CollabOperation(
      opId: 'op_bad_sentry',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'd1',
      baseRevision: 1,
      timestampUtc: DateTime.now().toUtc(),
      mutations: const <CollabMutation>[
        CreateElementMutation(
          elementId: 'Crit_Bad',
          elementType: CmmnSceneBuilder.criterionType,
          parentId: 'CPM',
          hostId: 'T1',
          x: 0,
          y: 0,
          width: 16,
          height: 22,
          properties: <String, Object?>{'kind': 'entry', 'planItemId': 'T1', 'sentryRef': 'Missing_Sentry'},
        ),
      ],
    );
    expect(adapter.validateOperation(badSentryOp).isValid, isFalse);
    expect(
      validator.validateOperation(operation: badSentryOp, latestSnapshot: snap, committedOps: const []).isValid,
      isFalse,
    );

    // Valid atomic [sentry, criterion, onPart] op passes both validators.
    final validAtomicSentryOp = CollabOperation(
      opId: 'op_ok_sentry',
      clientId: 'c1',
      userId: 'u1',
      documentId: 'd1',
      baseRevision: 1,
      timestampUtc: DateTime.now().toUtc(),
      mutations: <CollabMutation>[
        CreateElementMutation(
          elementId: 'S_New',
          elementType: 'cmmn:Sentry',
          parentId: cpId,
          x: 0,
          y: 0,
          width: 0,
          height: 0,
          properties: const <String, Object?>{'id': 'S_New'},
        ),
        CreateElementMutation(
          elementId: 'Crit_New',
          elementType: CmmnSceneBuilder.criterionType,
          parentId: cpId,
          hostId: t1.id,
          x: 0,
          y: 0,
          width: 16,
          height: 22,
          properties: <String, Object?>{'kind': 'entry', 'planItemId': t1.id, 'sentryRef': 'S_New'},
        ),
        CreateConnectionMutation(
          connectionId: 'OP_New',
          connectionType: CmmnSceneBuilder.onPartType,
          sourceId: sA.id,
          targetId: 'Crit_New',
          parentId: cpId,
          properties: const <String, Object?>{'sentryId': 'S_New', 'standardEvent': 'complete'},
        ),
      ],
    );
    expect(adapter.validateOperation(validAtomicSentryOp).isValid, isTrue);
    expect(
      validator.validateOperation(operation: validAtomicSentryOp, latestSnapshot: snap, committedOps: const []).isValid,
      isTrue,
    );

    adapter.dispose();
    m.dispose();
  });
}
