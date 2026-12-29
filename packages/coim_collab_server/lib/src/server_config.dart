import 'dart:convert';
import 'dart:io';

import 'package:args/args.dart';
import 'package:coim_diagram_core/collab.dart';

import 'collab_auth.dart';

/// Settings of the standalone server, read from command-line flags,
/// environment variables, and an optional credentials file.
final class ServerConfig {
  const ServerConfig({
    required this.host,
    required this.port,
    required this.dataDirectory,
    required this.auth,
    required this.maxMessageBytes,
    required this.maxOpsPerSecond,
    required this.snapshotEveryNOps,
  });

  /// Throws a [FormatException] with a user-facing message when the
  /// configuration is invalid or contains no credentials.
  factory ServerConfig.parse(
    List<String> arguments, {
    required Map<String, String> environment,
  }) {
    final args = argParser.parse(arguments);
    if (args.rest.isNotEmpty) {
      throw FormatException('Unexpected argument "${args.rest.first}".');
    }
    return ServerConfig(
      host: args.option('host')!,
      port: _integer(args, 'port', min: 0, max: 65535),
      dataDirectory: Directory(args.option('data')!),
      auth: _credentials(args.option('auth-file'), environment),
      maxMessageBytes: _integer(args, 'max-message-bytes', min: 1),
      maxOpsPerSecond: _integer(args, 'max-ops-per-second', min: 1),
      snapshotEveryNOps: _integer(args, 'snapshot-every', min: 0),
    );
  }

  static final ArgParser argParser = ArgParser()
    ..addOption('host', defaultsTo: '127.0.0.1', help: 'Address to bind.')
    ..addOption('port', defaultsTo: '8080', help: 'Port to bind.')
    ..addOption(
      'data',
      defaultsTo: './collab_data',
      help: 'Directory for documents and operation logs.',
    )
    ..addOption('auth-file', help: 'JSON file listing users and their roles.')
    ..addOption(
      'max-message-bytes',
      defaultsTo: '1048576',
      help: 'Largest accepted message.',
    )
    ..addOption(
      'max-ops-per-second',
      defaultsTo: '60',
      help: 'Edit limit per connection.',
    )
    ..addOption(
      'snapshot-every',
      defaultsTo: '50',
      help: 'Operations between automatic snapshots; 0 disables them.',
    )
    ..addFlag('help', abbr: 'h', negatable: false, help: 'Show this help.');

  /// Environment variables that each define one user with a fixed role.
  static const Map<String, CollabRole> tokenVariables = <String, CollabRole>{
    'COIM_OWNER_TOKEN': CollabRole.owner,
    'COIM_EDITOR_TOKEN': CollabRole.editor,
    'COIM_COMMENTER_TOKEN': CollabRole.commenter,
    'COIM_VIEWER_TOKEN': CollabRole.viewer,
  };

  final String host;
  final int port;
  final Directory dataDirectory;
  final StaticTokenAuthProvider auth;
  final int maxMessageBytes;
  final int maxOpsPerSecond;
  final int snapshotEveryNOps;

  static int _integer(
    ArgResults args,
    String name, {
    required int min,
    int? max,
  }) {
    final value = int.tryParse(args.option(name)!);
    if (value == null || value < min || (max != null && value > max)) {
      throw FormatException(
        '--$name must be a whole number '
        '${max == null ? 'of at least $min' : 'from $min to $max'}.',
      );
    }
    return value;
  }

  static StaticTokenAuthProvider _credentials(
    String? authFile,
    Map<String, String> environment,
  ) {
    final tokens = <String, CollabAuthPrincipal>{};
    void add(String token, CollabAuthPrincipal principal) {
      if (tokens.containsKey(token)) {
        throw FormatException(
          'User "${principal.userId}" reuses another user\'s token.',
        );
      }
      tokens[token] = principal;
    }

    tokenVariables.forEach((name, role) {
      final token = environment[name]?.trim() ?? '';
      if (token.isEmpty) return;
      add(
        token,
        CollabAuthPrincipal(
          userId: role.name,
          displayName: '${role.name[0].toUpperCase()}${role.name.substring(1)}',
          defaultRole: role,
        ),
      );
    });

    var allowAnonymousViewer = false;
    if (authFile != null) {
      final Object? json;
      try {
        json = jsonDecode(File(authFile).readAsStringSync());
      } on FileSystemException catch (error) {
        throw FormatException('Cannot read --auth-file: ${error.message}.');
      } on FormatException {
        // The parser's message can quote the file, which contains tokens.
        throw const FormatException('--auth-file is not valid JSON.');
      }
      if (json is! Map<String, Object?>) {
        throw const FormatException('--auth-file must contain a JSON object.');
      }
      allowAnonymousViewer =
          _field<bool>(json, 'allowAnonymousViewer') ?? false;
      for (final entry in _field<List<Object?>>(json, 'users') ?? const []) {
        if (entry is! Map<String, Object?>) {
          throw const FormatException('Each user must be a JSON object.');
        }
        final userId = _required(entry, 'userId');
        add(
          _required(entry, 'token'),
          CollabAuthPrincipal(
            userId: userId,
            displayName: _field<String>(entry, 'displayName') ?? userId,
            defaultRole: _role(entry['role'] ?? CollabRole.viewer.name),
            roleByDocument: <String, CollabRole>{
              for (final MapEntry(:key, :value)
                  in (_field<Map<String, Object?>>(entry, 'documentRoles') ??
                          const <String, Object?>{})
                      .entries)
                key: _role(value),
            },
          ),
        );
      }
    }

    if (tokens.isEmpty && !allowAnonymousViewer) {
      throw FormatException(
        'No credentials configured. Set ${tokenVariables.keys.join(', ')}, '
        'or pass --auth-file.',
      );
    }
    return StaticTokenAuthProvider(
      tokens: tokens,
      allowAnonymousViewer: allowAnonymousViewer,
    );
  }

  static T? _field<T>(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is T) return value as T;
    throw FormatException('"$key" in --auth-file has the wrong type.');
  }

  static String _required(Map<String, Object?> json, String key) {
    final value = _field<String>(json, key)?.trim() ?? '';
    if (value.isEmpty) {
      throw FormatException('Each user in --auth-file needs a "$key".');
    }
    return value;
  }

  static CollabRole _role(Object? name) => CollabRole.values.firstWhere(
    (role) => role.name == name,
    orElse: () => throw FormatException(
      'Unknown role "$name". Use one of: '
      '${CollabRole.values.map((role) => role.name).join(', ')}.',
    ),
  );
}
