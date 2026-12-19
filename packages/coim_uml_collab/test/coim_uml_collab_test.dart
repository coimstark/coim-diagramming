import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_uml_collab/coim_uml_collab.dart';
import 'package:coim_uml_modeler/coim_uml_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('two live UML editors sync shared semantic class renames across WebSocket', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const <String, CollabAuthPrincipal>{
          'tok-a': CollabAuthPrincipal(userId: 'alice', displayName: 'Alice', defaultRole: CollabRole.owner),
          'tok-b': CollabAuthPrincipal(userId: 'bob', displayName: 'Bob', defaultRole: CollabRole.editor),
        },
      ),
      validators: const <String, CollabServerDomainValidator>{'uml': UmlCollabServerValidator()},
    );
    await server.start(port: 0);

    final mA = HeadlessUmlModeler()..createBlankModel(name: 'Shared');
    final mB = HeadlessUmlModeler()..createBlankModel(name: 'Shared');
    final aA = UmlCollabAdapter(modeler: mA, documentId: 'uml_1', clientId: 'c_a', userId: 'alice');
    final aB = UmlCollabAdapter(modeler: mB, documentId: 'uml_1', clientId: 'c_b', userId: 'bob');
    final tA = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-a');
    final tB = WebSocketCollabTransport(uri: server.wsUri, authToken: 'tok-b');
    final sA = CollabSessionController(documentId: 'uml_1', domain: 'uml', clientId: 'c_a', userId: 'alice', displayName: 'Alice', transport: tA, adapter: aA);
    final sB = CollabSessionController(documentId: 'uml_1', domain: 'uml', clientId: 'c_b', userId: 'bob', displayName: 'Bob', transport: tB, adapter: aB);
    await sA.connect();
    await sB.connect();

    mA.umlModeling.createElement(id: 'cls_inv', name: 'Invoice', kind: UmlElementKind.umlClass);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mB.model!.elementById('cls_inv')?.name, 'Invoice');

    mB.umlModeling.renameElement('cls_inv', 'TaxInvoice');
    await Future<void>.delayed(const Duration(milliseconds: 120));
    expect(mA.model!.elementById('cls_inv')?.name, 'TaxInvoice');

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
