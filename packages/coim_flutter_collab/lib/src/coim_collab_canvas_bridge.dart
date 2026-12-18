import 'dart:ui';

import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/foundation.dart';

/// Bridges a [CollabSessionController] to any Coim viewer or editor canvas
/// (`DiagramViewportController` + `Selection` + `DiagramSceneController`),
/// keeping presence updates throttled and optionally following a collaborator's
/// viewport without importing domain or editing packages.
final class CoimCollabCanvasBridge extends ChangeNotifier {
  CoimCollabCanvasBridge({
    required this.session,
    required this.viewport,
    required this.selection,
    required this.scene,
  }) {
    _sessionListener = _onSessionChanged;
    session.addListener(_sessionListener);
    viewport.addListener(_onLocalViewportChanged);
    _selectionUnsub = scene.diagramScene.eventBus.on('selection.changed', (_) {
      _emitSelectionPresence();
      return null;
    });
  }

  final CollabSessionController session;
  final DiagramViewportController viewport;
  final Selection selection;
  final DiagramSceneController scene;

  late final VoidCallback _sessionListener;
  VoidCallback? _selectionUnsub;
  String? _followingClientId;
  bool _disposed = false;

  String? get followingClientId => _followingClientId;

  void followCollaborator(String? clientId) {
    if (_followingClientId == clientId) return;
    _followingClientId = clientId;
    session.updatePresence(
      selectedElementIds: selection.selectedElements
          .map((e) => e.id)
          .toList(growable: false),
      followingClientId: clientId,
      clearFollowing: clientId == null,
    );
    _syncFollowViewport();
    notifyListeners();
  }

  void updateLocalCursor(Offset screenPos) {
    if (session.deviceKind != CollabDeviceKind.pointer &&
        session.deviceKind != CollabDeviceKind.stylus) {
      return;
    }
    final pt = viewport.screenToDiagram(screenPos);
    session.updatePresence(
      cursor: CollabPoint(pt.x, pt.y),
      selectedElementIds: selection.selectedElements
          .map((e) => e.id)
          .toList(growable: false),
    );
  }

  void _emitSelectionPresence() {
    final vRect = viewport.visibleDiagramRect;
    session.updatePresence(
      selectedElementIds: selection.selectedElements
          .map((e) => e.id)
          .toList(growable: false),
      viewportRect: CollabRect(vRect.x, vRect.y, vRect.width, vRect.height),
    );
  }

  void _onLocalViewportChanged() {
    if (_disposed || _followingClientId != null) return;
    final vRect = viewport.visibleDiagramRect;
    session.updatePresence(
      selectedElementIds: selection.selectedElements
          .map((e) => e.id)
          .toList(growable: false),
      viewportRect: CollabRect(vRect.x, vRect.y, vRect.width, vRect.height),
    );
  }

  void _onSessionChanged() {
    if (_disposed) return;
    _syncFollowViewport();
    notifyListeners();
  }

  void _syncFollowViewport() {
    final targetId = _followingClientId;
    if (targetId == null) return;
    final remote = session.remotePresences[targetId];
    if (remote == null) return;
    final r = remote.viewportRect;
    if (r != null && r.width > 0 && r.height > 0) {
      final center = DiagramPoint(r.x + r.width / 2, r.y + r.height / 2);
      final targetScale = (viewport.viewportSize.width / r.width).clamp(
        0.25,
        2.5,
      );
      viewport.setTransform(
        zoom: targetScale,
        pan: Offset(
          viewport.viewportSize.width / 2 - center.x * targetScale,
          viewport.viewportSize.height / 2 - center.y * targetScale,
        ),
      );
    } else if (remote.selectedElementIds.isNotEmpty) {
      final el = scene.diagramScene.elementRegistry.get(
        remote.selectedElementIds.first,
      );
      if (el != null) viewport.scrollToElement(el);
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    session.removeListener(_sessionListener);
    viewport.removeListener(_onLocalViewportChanged);
    _selectionUnsub?.call();
    _selectionUnsub = null;
    super.dispose();
  }
}

Color parseCollabColor(String hex) {
  final cleaned = hex.replaceFirst('#', '');
  final val = int.tryParse(cleaned, radix: 16);
  if (val == null) return const Color(0xFF2563EB);
  if (cleaned.length == 6) return Color(0xFF000000 | val);
  return Color(val);
}
