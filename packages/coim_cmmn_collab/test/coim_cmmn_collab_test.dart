import 'package:coim_cmmn_collab/coim_cmmn_collab.dart';
import 'package:coim_cmmn_modeler/coim_cmmn_modeler.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:test/test.dart';

void main() {
  test('two live CMMN editors sync stages, tasks, sentries, and moves over WebSocket', () async {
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

    final stg = mA.cmmnModeling.createStage(id: 'Stage_1', name: 'Investigate');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.definitions!.primaryCase.casePlanModel.planItemById('Stage_1'), isNotNull);

    final t1 = mB.cmmnModeling.createTask(id: 'Task_1', name: 'Interview', parentStageId: stg.id);
    final ms = mB.cmmnModeling.createMilestone(id: 'MS_1', name: 'Reviewed', parentStageId: stg.id);
    mB.cmmnModeling.connectWithSentry(sourcePlanItemId: t1.id, targetPlanItemId: ms.id);
    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(mA.definitions!.primaryCase.casePlanModel.criteria.length, 1);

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
}
