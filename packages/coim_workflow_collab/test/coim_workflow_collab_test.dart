import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_workflow_collab/coim_workflow_collab.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live Workflow editors sync nodes and dynamic properties over WebSocket', () async {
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
    final n = mA.workflowModeling.createNodeFromCatalog('action.http', id: 'n_http')!;
    mA.workflowModeling.setProperty(n.id, 'url', 'https://api.coim.uk/orders');
    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(mB.document!.nodeById('n_http')?.properties['url'], 'https://api.coim.uk/orders');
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
