import 'dart:convert';
import 'dart:io';

import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_core/collab.dart';
import 'package:test/test.dart';

CollabOperation _operation(
  String id,
  CollabMutation mutation, {
  int? revision,
}) => CollabOperation(
  opId: id,
  clientId: 'c',
  userId: 'u',
  documentId: 'd',
  baseRevision: 0,
  serverRevision: revision,
  timestampUtc: DateTime.utc(2026, 12, 29),
  mutations: <CollabMutation>[mutation],
);

CreateElementMutation _create(String id) => CreateElementMutation(
  elementId: id,
  elementType: 'node',
  parentId: 'root',
  x: 0,
  y: 0,
  width: 10,
  height: 10,
);

void main() {
  test('registers a validator for all eight domains', () {
    expect(builtInDomainValidators.keys, {
      'bpmn',
      'cmmn',
      'dmn',
      'erd',
      'flowchart',
      'mindmap',
      'uml',
      'workflow',
    });
    builtInDomainValidators.forEach(
      (name, validator) => expect(validator.domain, name),
    );
  });

  for (final domain in ['bpmn', 'erd']) {
    test('$domain accepts a connection to an element restored by undo', () {
      final validator = builtInDomainValidators[domain]!;
      const connect = CreateConnectionMutation(
        connectionId: 'edge',
        connectionType: 'edge',
        sourceId: 'a',
        targetId: 'b',
        parentId: 'root',
      );
      final deleted = [
        _operation(
          '1',
          const DeleteElementMutation(elementId: 'b'),
          revision: 1,
        ),
      ];
      CollabValidationResult check(List<CollabOperation> committed) =>
          validator.validateOperation(
            operation: _operation('n', connect),
            latestSnapshot: null,
            committedOps: committed,
          );
      expect(check(deleted).isValid, isFalse);
      expect(
        check([...deleted, _operation('2', _create('b'), revision: 2)]).isValid,
        isTrue,
      );
    });
  }

  test('requires a hello with the exact protocol version', () async {
    final server = CollabServer(
      authProvider: StaticTokenAuthProvider(
        tokens: const {
          't': CollabAuthPrincipal(
            userId: 'u',
            displayName: 'U',
            defaultRole: CollabRole.owner,
          ),
        },
      ),
    );
    await server.start();
    addTearDown(server.stop);

    Future<String> firstError(CollabWireMessage message) async {
      // The server closes the socket after reporting the error.
      // ignore: close_sinks
      final socket = await WebSocket.connect('${server.wsUri}?token=t');
      socket.add(message.encode());
      final replies = await socket.toList();
      return (CollabWireMessage.decode(
        replies.single as String,
      ) as ErrorMessage).code;
    }

    expect(
      await firstError(const JoinMessage(documentId: 'd', domain: 'bpmn')),
      'hello_required',
    );
    expect(
      await firstError(
        const HelloMessage(
          clientId: 'c',
          protocolVersion: kCollabProtocolVersion + 1,
        ),
      ),
      'version_mismatch',
    );
  });

  test('documents with similar IDs are stored separately', () async {
    final dir = await Directory.systemTemp.createTemp('coim_ids_');
    addTearDown(() => dir.delete(recursive: true));
    final storage = FileSystemCollabStorage(dir);
    CollabSnapshot snapshot(String id) => CollabSnapshot(
      documentId: id,
      domain: 'erd',
      revision: 0,
      serializedDocument: 'content of $id',
      format: 'erd-json',
      createdAtUtc: DateTime.utc(2026),
    );
    for (final id in ['a/b', 'a_b', '../escape']) {
      await storage.saveSnapshot(id, snapshot(id));
    }
    expect(
      await storage.listDocuments(),
      unorderedEquals(['a/b', 'a_b', '../escape']),
    );
    expect(
      (await storage.loadDocument('a_b'))!.snapshot!.serializedDocument,
      'content of a_b',
    );
    expect(dir.listSync(), hasLength(3));
  });

  test(
    'the executable refuses to run open, then serves and stops cleanly',
    () async {
      final dir = await Directory.systemTemp.createTemp('coim_exe_');
      addTearDown(() => dir.delete(recursive: true));
      final script = File('bin/coim_collab_server.dart').absolute.path;
      final clean = Map.of(Platform.environment)
        ..removeWhere((key, _) => key.startsWith('COIM_'));
      Future<Process> run(Map<String, String> tokens) => Process.start(
        Platform.resolvedExecutable,
        ['run', script, '--port', '0', '--data', '${dir.path}/data'],
        environment: {...clean, ...tokens},
        includeParentEnvironment: false,
      );

      final open = await run(const {});
      expect(await open.exitCode, 64);

      final server = await run(const {'COIM_EDITOR_TOKEN': 'editor-token'});
      final line = await server.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .firstWhere((line) => line.contains('listening on'));
      final transport = WebSocketCollabTransport(
        uri: Uri.parse(line.split(' ').last),
        authToken: 'editor-token',
      );
      final session = CollabSessionController(
        documentId: 'd',
        domain: 'bpmn',
        clientId: 'c',
        userId: 'editor',
        displayName: 'Editor',
        transport: transport,
      );
      await session.connect();
      expect(session.role, CollabRole.editor);
      session.dispose();
      await transport.dispose();
      server.kill();
      expect(await server.exitCode, 0);
    },
    testOn: '!windows',
  );
}
