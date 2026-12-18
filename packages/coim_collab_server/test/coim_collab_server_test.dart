import 'dart:io';

import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:test/test.dart';

void main() {
  test('loopback WebSocket enforces RBAC, idempotency, comments, and restart recovery', () async {
    final tmpDir = await Directory.systemTemp.createTemp('coim_collab_srv_');
    addTearDown(() async {
      if (tmpDir.existsSync()) await tmpDir.delete(recursive: true);
    });

    StaticTokenAuthProvider makeAuth() => StaticTokenAuthProvider(
      tokens: const <String, CollabAuthPrincipal>{
        'tok-alice': CollabAuthPrincipal(
          userId: 'alice',
          displayName: 'Alice',
          defaultRole: CollabRole.owner,
        ),
        'tok-viewer': CollabAuthPrincipal(
          userId: 'bob',
          displayName: 'Bob Viewer',
          defaultRole: CollabRole.viewer,
        ),
      },
    );

    final server1 = CollabServer(
      authProvider: makeAuth(),
      storage: FileSystemCollabStorage(tmpDir),
      snapshotEveryNOps: 2,
    );
    await server1.start(port: 0);

    final aliceTx = WebSocketCollabTransport(
      uri: server1.wsUri,
      authToken: 'tok-alice',
    );
    final bobTx = WebSocketCollabTransport(
      uri: server1.wsUri,
      authToken: 'tok-viewer',
    );
    final alice = CollabSessionController(
      documentId: 'doc_demo',
      domain: 'bpmn',
      clientId: 'c_alice',
      userId: 'alice',
      displayName: 'Alice',
      transport: aliceTx,
    );
    final bob = CollabSessionController(
      documentId: 'doc_demo',
      domain: 'bpmn',
      clientId: 'c_bob',
      userId: 'bob',
      displayName: 'Bob Viewer',
      transport: bobTx,
    );

    await alice.connect(
      initialSnapshot: CollabSnapshot(
        documentId: 'doc_demo',
        domain: 'bpmn',
        revision: 0,
        serializedDocument: '<definitions id="D1"/>',
        format: 'bpmn-xml',
        createdAtUtc: DateTime.utc(2026, 12, 19),
      ),
    );
    await bob.connect();
    expect(alice.role, CollabRole.owner);
    expect(bob.role, CollabRole.viewer);

    // Submit op and duplicate opId (idempotency).
    final op1 = await alice.submitLocalOperation(
      opId: 'dup_op_1',
      mutations: const <CollabMutation>[
        UpdatePropertiesMutation(
          elementId: 'Task_1',
          properties: <String, Object?>{'name': 'Review'},
        ),
      ],
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(alice.revision, 1);
    expect(bob.revision, 1);

    await aliceTx.send(SubmitOpMessage(op1!));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(alice.revision, 1); // duplicate did not bump revision

    // Viewer cannot mutate server-side even if forging a SubmitOpMessage.
    await bobTx.send(
      SubmitOpMessage(
        CollabOperation(
          opId: 'forged_1',
          clientId: 'c_bob',
          userId: 'bob',
          documentId: 'doc_demo',
          baseRevision: 1,
          timestampUtc: DateTime.utc(2026, 12, 19),
          mutations: const <CollabMutation>[
            DeleteElementMutation(elementId: 'Task_1'),
          ],
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(alice.revision, 1);
    expect(bob.lastError, contains('forbidden'));

    // Comment round-trip from owner -> viewer.
    await alice.addComment(elementId: 'Task_1', body: 'Check SLA timeout');
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(bob.commentThreads, hasLength(1));
    expect(bob.commentThreads.first.comments.first.body, 'Check SLA timeout');

    // Stop server and restart from FileSystemCollabStorage.
    alice.dispose();
    bob.dispose();
    await aliceTx.dispose();
    await bobTx.dispose();
    await server1.stop();

    final server2 = CollabServer(
      authProvider: makeAuth(),
      storage: FileSystemCollabStorage(tmpDir),
    );
    await server2.start(port: 0);
    final recoverTx = WebSocketCollabTransport(
      uri: server2.wsUri,
      authToken: 'tok-viewer',
    );
    final recovered = CollabSessionController(
      documentId: 'doc_demo',
      domain: 'bpmn',
      clientId: 'c_recover',
      userId: 'bob',
      displayName: 'Bob',
      transport: recoverTx,
    );
    await recovered.connect();
    expect(recovered.revision, 1);
    expect(
      recovered.latestSnapshot?.serializedDocument,
      '<definitions id="D1"/>',
    );
    expect(recovered.commentThreads, hasLength(1));

    recovered.dispose();
    await recoverTx.dispose();
    await server2.stop();
  });
}
