import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_mindmap_collab/coim_mindmap_collab.dart';
import 'package:coim_mindmap_modeler/coim_mindmap_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live Mind Map editors sync branches over WebSocket', () async {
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
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.document!.root.findById('t1')?.title, 'Launch');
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
