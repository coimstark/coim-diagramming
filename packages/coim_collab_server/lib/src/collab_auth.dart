import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:meta/meta.dart';

/// Authenticated participant identity resolved by [CollabAuthProvider].
@immutable
final class CollabAuthPrincipal {
  const CollabAuthPrincipal({
    required this.userId,
    required this.displayName,
    this.defaultRole = CollabRole.viewer,
    this.roleByDocument = const <String, CollabRole>{},
  });

  final String userId;
  final String displayName;
  final CollabRole defaultRole;
  final Map<String, CollabRole> roleByDocument;

  CollabRole roleForDocument(String documentId) =>
      roleByDocument[documentId] ?? defaultRole;
}

/// Pluggable authentication contract allowing host apps to integrate JWT, OAuth,
/// mTLS, or enterprise SSO without coupling `coim_collab_server` to a vendor.
abstract interface class CollabAuthProvider {
  Future<CollabAuthPrincipal?> authenticate(String? bearerToken);
}

/// Simple bearer-token map provider suitable for self-hosted deployments,
/// embedded loopback demos, and automated tests.
final class StaticTokenAuthProvider implements CollabAuthProvider {
  StaticTokenAuthProvider({
    required this.tokens,
    this.allowAnonymousViewer = false,
  });

  final Map<String, CollabAuthPrincipal> tokens;
  final bool allowAnonymousViewer;

  @override
  Future<CollabAuthPrincipal?> authenticate(String? bearerToken) async {
    if (bearerToken != null && bearerToken.isNotEmpty) {
      return tokens[bearerToken];
    }
    if (allowAnonymousViewer) {
      return const CollabAuthPrincipal(
        userId: 'anonymous',
        displayName: 'Guest Viewer',
        defaultRole: CollabRole.viewer,
      );
    }
    return null;
  }
}
