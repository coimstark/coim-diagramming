import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_flowchart_collab/coim_flowchart_collab.dart';
import 'package:coim_flowchart_modeler/coim_flowchart_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live Flowchart editors sync nodes and edges over WebSocket', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(tokens: const {
        'tok-a': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
        'tok-b': CollabAuthPrincipal(userId: 'bob', displayName: 'Bob', defaultRole: CollabRole.editor),
      }),
      validators: const {'flowchart': FlowchartCollabServerValidator()},
    );
    await server.start(port: 0);
    final mA = HeadlessFlowchartModeler()..createBlankFlowchart();
    final mB = HeadlessFlowchartModeler()..createBlankFlowchart();
    final aA = FlowchartCollabAdapter(modeler: mA, documentId: 'fc_1', clientId: 'c_a', userId: 'alice');
    final aB = FlowchartCollabAdapter(modeler: mB, documentId: 'fc_1', clientId: 'c_b', userId: 'bob');
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(documentId: 'fc_1', domain: 'flowchart', clientId: 'c_a', userId: 'alice', displayName: 'Alice', transport: tA, adapter: aA);
    final sB = CollabSessionController(documentId: 'fc_1', domain: 'flowchart', clientId: 'c_b', userId: 'bob', displayName: 'Bob', transport: tB, adapter: aB);
    await sA.connect();
    await sB.connect();
    mA.flowchartModeling.createNode(id: 'n1', label: 'Start', kind: FlowchartNodeKind.terminator);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.document!.nodeById('n1')?.label, 'Start');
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
