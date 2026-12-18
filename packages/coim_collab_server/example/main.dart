import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_collab_server/coim_collab_server.dart';

Future<void> main() async {
  final server = CollabServer(
    authProvider: StaticTokenAuthProvider(
      tokens: const <String, CollabAuthPrincipal>{
        'tok-owner': CollabAuthPrincipal(
          userId: 'owner',
          displayName: 'Owner',
          defaultRole: CollabRole.owner,
        ),
      },
    ),
  );
  await server.start(port: 0);
  // ignore: avoid_print
  print('Started loopback CollabServer at ${server.wsUri}');
  await server.stop();
}
