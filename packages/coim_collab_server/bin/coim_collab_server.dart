import 'dart:async';
import 'dart:io';

import 'package:coim_collab_server/coim_collab_server.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.contains('--help') || arguments.contains('-h')) {
    stdout.writeln(
      'Coim collaboration server\n\n${ServerConfig.argParser.usage}\n\n'
      'Credentials: ${ServerConfig.tokenVariables.keys.join(', ')}, '
      'or --auth-file.',
    );
    return;
  }

  final ServerConfig config;
  try {
    config = ServerConfig.parse(arguments, environment: Platform.environment);
  } on FormatException catch (error) {
    stderr.writeln('${error.message}\nRun with --help for usage.');
    exitCode = 64;
    return;
  }

  final server = CollabServer(
    authProvider: config.auth,
    storage: FileSystemCollabStorage(config.dataDirectory),
    maxMessageBytes: config.maxMessageBytes,
    maxOpsPerSecond: config.maxOpsPerSecond,
    snapshotEveryNOps: config.snapshotEveryNOps,
  );
  await server.start(host: config.host, port: config.port);
  stdout.writeln('Coim Collab Server listening on ${server.wsUri}');

  // Containers are stopped with SIGTERM, which Dart cannot watch on Windows.
  final stop = Completer<void>();
  final signals = <StreamSubscription<ProcessSignal>>[
    for (final signal in <ProcessSignal>[
      ProcessSignal.sigint,
      if (!Platform.isWindows) ProcessSignal.sigterm,
    ])
      signal.watch().listen((_) {
        if (!stop.isCompleted) stop.complete();
      }),
  ];
  await stop.future;
  await server.stop();
  for (final subscription in signals) {
    await subscription.cancel();
  }
}
