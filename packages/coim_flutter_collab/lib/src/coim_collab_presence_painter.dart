import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import 'coim_collab_canvas_bridge.dart';

/// Renders remote selections, live drag previews, and device-aware presence
/// indicators on top of any Coim viewer or editor canvas.
///
/// Touch participants render selection badges rather than fake permanent mouse
/// cursors so smartphone and tablet screens remain uncluttered.
class CoimCollabPresencePainter extends CustomPainter {
  CoimCollabPresencePainter({
    required this.bridge,
    required this.viewport,
    required this.scene,
  }) : super(repaint: Listenable.merge(<Listenable>[bridge, viewport, scene]));

  final CoimCollabCanvasBridge bridge;
  final DiagramViewportController viewport;
  final DiagramSceneController scene;

  @override
  void paint(Canvas canvas, Size size) {
    final presences = bridge.session.remotePresences.values;
    if (presences.isEmpty) return;

    final reg = scene.diagramScene.elementRegistry;
    for (final p in presences) {
      final color = parseCollabColor(p.colorHex);
      final outlinePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      // Remote element selections (touch & pointer).
      for (final elId in p.selectedElementIds) {
        final el = reg.get(elId);
        if (el == null) continue;
        final b = el.bounds;
        final topLeft = viewport.diagramToScreen(b.topLeft);
        final bottomRight = viewport.diagramToScreen(b.bottomRight);
        final rect = Rect.fromPoints(topLeft, bottomRight).inflate(3);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(6)),
          outlinePaint,
        );
        _drawBadge(
          canvas,
          p.displayName,
          Offset(rect.left, rect.top - 18),
          color,
        );
      }

      // Remote drag preview ghost.
      final drag = p.dragPreviewBounds;
      if (drag != null) {
        final r = Rect.fromPoints(
          viewport.diagramToScreen(DiagramPoint(drag.x, drag.y)),
          viewport.diagramToScreen(
            DiagramPoint(drag.x + drag.width, drag.y + drag.height),
          ),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(4)),
          Paint()
            ..color = color.withValues(alpha: 0.14)
            ..style = PaintingStyle.fill,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(4)),
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }

      // Pointer/stylus cursor only — mobile touch participants show selection
      // badges instead of simulated permanent mouse cursors.
      if ((p.deviceKind == CollabDeviceKind.pointer ||
              p.deviceKind == CollabDeviceKind.stylus) &&
          p.cursor != null) {
        final pos = viewport.diagramToScreen(
          DiagramPoint(p.cursor!.x, p.cursor!.y),
        );
        final arrow = Path()
          ..moveTo(pos.dx, pos.dy)
          ..lineTo(pos.dx + 4, pos.dy + 14)
          ..lineTo(pos.dx + 8, pos.dy + 9)
          ..lineTo(pos.dx + 14, pos.dy + 8)
          ..close();
        canvas.drawPath(arrow, Paint()..color = color);
        canvas.drawPath(
          arrow,
          Paint()
            ..color = const Color(0xFFFFFFFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        _drawBadge(canvas, p.displayName, pos + const Offset(12, 12), color);
      }
    }
  }

  void _drawBadge(Canvas canvas, String label, Offset origin, Color bg) {
    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(maxWidth: 110);

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(origin.dx, origin.dy, tp.width + 10, tp.height + 4),
      const Radius.circular(8),
    );
    canvas.drawRRect(rect, Paint()..color = bg);
    tp.paint(canvas, origin + const Offset(5, 2));
  }

  @override
  bool shouldRepaint(covariant CoimCollabPresencePainter oldDelegate) =>
      !identical(oldDelegate.bridge, bridge) ||
      !identical(oldDelegate.viewport, viewport) ||
      !identical(oldDelegate.scene, scene);
}
