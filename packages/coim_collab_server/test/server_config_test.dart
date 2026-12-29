import 'dart:io';

import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:coim_diagram_core/collab.dart';
import 'package:test/test.dart';

ServerConfig parse(
  List<String> arguments, [
  Map<String, String> environment = const <String, String>{},
]) => ServerConfig.parse(arguments, environment: environment);

Matcher failsWith(String text) => throwsA(
  isA<FormatException>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('coim_config_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String authFile(String json) =>
      (File('${dir.path}/auth.json')..writeAsStringSync(json)).path;

  test('refuses to start without credentials', () {
    expect(() => parse(const []), failsWith('No credentials configured'));
    expect(
      () => parse(const [], const {'COIM_OWNER_TOKEN': '  '}),
      failsWith('No credentials configured'),
    );
  });

  test('each token variable grants its named role', () async {
    final config = parse(const [], const {
      'COIM_OWNER_TOKEN': 'a',
      'COIM_EDITOR_TOKEN': 'b',
      'COIM_COMMENTER_TOKEN': 'c',
      'COIM_VIEWER_TOKEN': 'd',
    });
    final roles = [
      for (final token in ['a', 'b', 'c', 'd'])
        (await config.auth.authenticate(token))!.defaultRole,
    ];
    expect(roles, [
      CollabRole.owner,
      CollabRole.editor,
      CollabRole.commenter,
      CollabRole.viewer,
    ]);
    expect(await config.auth.authenticate('unknown'), isNull);
    expect(await config.auth.authenticate(null), isNull);
  });

  test('credentials file defines users and per-document roles', () async {
    final config = parse([
      '--auth-file',
      authFile('''
{"allowAnonymousViewer": true, "users": [
  {"token": "t1", "userId": "alice", "displayName": "Alice",
   "role": "viewer", "documentRoles": {"order": "editor"}}
]}'''),
    ]);
    final alice = (await config.auth.authenticate('t1'))!;
    expect(alice.displayName, 'Alice');
    expect(alice.roleForDocument('order'), CollabRole.editor);
    expect(alice.roleForDocument('other'), CollabRole.viewer);
    expect(
      (await config.auth.authenticate(null))!.defaultRole,
      CollabRole.viewer,
    );
  });

  test('rejects unsafe or malformed settings', () {
    const env = {'COIM_OWNER_TOKEN': 'secret'};
    expect(
      () => parse(['--auth-file', authFile('{"users":[{"userId":"a"}]}')]),
      failsWith('needs a "token"'),
    );
    expect(
      () => parse([
        '--auth-file',
        authFile('{"users":[{"userId":"a","token":"t","role":"admin"}]}'),
      ]),
      failsWith('Unknown role "admin"'),
    );
    expect(
      () => parse([
        '--auth-file',
        authFile('{"users":[{"userId":"a","token":"secret"}]}'),
      ], env),
      failsWith("reuses another user's token"),
    );
    expect(
      () => parse(['--auth-file', authFile('{"token": "secret"')]),
      throwsA(
        isA<FormatException>().having(
          (e) => '$e',
          'text',
          isNot(contains('secret')),
        ),
      ),
    );
    expect(() => parse(['--port', '70000'], env), failsWith('--port'));
    expect(() => parse(['--unknown'], env), throwsFormatException);
  });
}
