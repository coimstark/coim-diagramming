import 'dart:io';

import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

Future<void> main(List<String> args) async {
  var host = '127.0.0.1';
  var port = 8080;
  var dataDir = './collab_data';
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--host' && i + 1 < args.length) host = args[++i];
    if (args[i] == '--port' && i + 1 < args.length) {
      port = int.tryParse(args[++i]) ?? port;
    }
    if (args[i] == '--data' && i + 1 < args.length) dataDir = args[++i];
  }

  final editorToken = Platform.environment['COIM_EDITOR_TOKEN'] ?? 'dev-editor';
  final viewerToken = Platform.environment['COIM_VIEWER_TOKEN'] ?? 'dev-viewer';

  final server = CollabServer(
    authProvider: StaticTokenAuthProvider(
      tokens: <String, CollabAuthPrincipal>{
        editorToken: const CollabAuthPrincipal(
          userId: 'editor',
          displayName: 'Coim Editor',
          defaultRole: CollabRole.owner,
        ),
        viewerToken: const CollabAuthPrincipal(
          userId: 'viewer',
          displayName: 'Coim Viewer',
          defaultRole: CollabRole.viewer,
        ),
      },
    ),
    storage: FileSystemCollabStorage(Directory(dataDir)),
  );
  await server.start(host: host, port: port);
  stdout.writeln('Coim Collab Server listening on ${server.wsUri}');
  ProcessSignal.sigint.watch().listen((_) async {
    await server.stop();
    exit(0);
  });
}
