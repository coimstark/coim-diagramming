import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';

/// Domain-agnostic interactive miniature overview map with draggable viewport
/// indicator, shared across all Coim diagramming viewers and editors.
class DiagramMinimap extends StatelessWidget {
  const DiagramMinimap({
    super.key,
    required this.scene,
    required this.viewport,
    this.width = 180,
    this.height = 120,
  });

  final DiagramSceneController scene;
  final DiagramViewportController viewport;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(10),
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        width: width,
        height: height,
        child: AnimatedBuilder(
          animation: scene.sceneRevision,
          builder: (context, _) {
            final mapping = _computeMapping(Size(width, height));
            final rev = scene.sceneRevision.value;
            return GestureDetector(
              onTapDown: (d) => _panToLocal(d.localPosition, mapping),
              onPanUpdate: (d) => _panToLocal(d.localPosition, mapping),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _MinimapScenePainter(
                        scene: scene,
                        revision: rev,
                        mapping: mapping,
                        strokeColor: Theme.of(context)
                            .colorScheme
                            .onSurfaceVariant,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: _MinimapViewportPainter(
                        viewport: viewport,
                        mapping: mapping,
                        accent: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  _MinimapMapping _computeMapping(Size size) {
    var content = DiagramRect.zero;
    var hasBounds = false;
    for (final el in scene.orderedElements) {
      if (el.isRoot || el is DiagramLabel || el.hidden) continue;
      final b = el.bounds;
      if (b.width <= 0 && b.height <= 0) continue;
      content = hasBounds ? content.union(b) : b;
      hasBounds = true;
    }
    if (!hasBounds) {
      content = const DiagramRect(0, 0, 800, 500);
    } else {
      content = content.expand(40);
    }

    final pad = 8.0;
    final availW = math.max(1.0, size.width - pad * 2);
    final availH = math.max(1.0, size.height - pad * 2);
    final scale = math.min(availW / content.width, availH / content.height);
    final offsetX =
        pad + (availW - content.width * scale) / 2 - content.left * scale;
    final offsetY =
        pad + (availH - content.height * scale) / 2 - content.top * scale;
    return _MinimapMapping(scale: scale, offsetX: offsetX, offsetY: offsetY);
  }

  void _panToLocal(Offset localPos, _MinimapMapping m) {
    final diagramPt = DiagramPoint(
      (localPos.dx - m.offsetX) / m.scale,
      (localPos.dy - m.offsetY) / m.scale,
    );
    viewport.centerOn(diagramPt);
  }
}

final class _MinimapMapping {
  const _MinimapMapping({
    required this.scale,
    required this.offsetX,
    required this.offsetY,
  });

  final double scale;
  final double offsetX;
  final double offsetY;

  Rect rectToMinimap(DiagramRect r) => Rect.fromLTWH(
    r.x * scale + offsetX,
    r.y * scale + offsetY,
    math.max(1.5, r.width * scale),
    math.max(1.5, r.height * scale),
  );

  @override
  bool operator ==(Object other) =>
      other is _MinimapMapping &&
      other.scale == scale &&
      other.offsetX == offsetX &&
      other.offsetY == offsetY;

  @override
  int get hashCode => Object.hash(scale, offsetX, offsetY);
}

class _MinimapScenePainter extends CustomPainter {
  const _MinimapScenePainter({
    required this.scene,
    required this.revision,
    required this.mapping,
    required this.strokeColor,
  });

  final DiagramSceneController scene;
  final int revision;
  final _MinimapMapping mapping;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final shapePaint = Paint()
      ..color = strokeColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final connectionPath = Path();
    var hasConnections = false;
    for (final el in scene.orderedElements) {
      if (el.isRoot || el is DiagramLabel || el.hidden) continue;
      if (el is DiagramShape) {
        canvas.drawRect(mapping.rectToMinimap(el.bounds), shapePaint);
      } else if (el is DiagramConnection && el.waypoints.length >= 2) {
        hasConnections = true;
        connectionPath.moveTo(
          el.waypoints.first.x * mapping.scale + mapping.offsetX,
          el.waypoints.first.y * mapping.scale + mapping.offsetY,
        );
        for (var i = 1; i < el.waypoints.length; i++) {
          connectionPath.lineTo(
            el.waypoints[i].x * mapping.scale + mapping.offsetX,
            el.waypoints[i].y * mapping.scale + mapping.offsetY,
          );
        }
      }
    }
    if (hasConnections) {
      canvas.drawPath(connectionPath, shapePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MinimapScenePainter oldDelegate) =>
      oldDelegate.revision != revision ||
      oldDelegate.mapping != mapping ||
      oldDelegate.strokeColor != strokeColor;
}

class _MinimapViewportPainter extends CustomPainter {
  _MinimapViewportPainter({
    required this.viewport,
    required this.mapping,
    required this.accent,
  }) : super(repaint: viewport);

  final DiagramViewportController viewport;
  final _MinimapMapping mapping;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final lens = mapping.rectToMinimap(viewport.visibleDiagramRect);
    canvas.drawRect(
      lens,
      Paint()
        ..color = accent.withValues(alpha: 0.14)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      lens,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _MinimapViewportPainter oldDelegate) =>
      oldDelegate.mapping != mapping ||
      oldDelegate.accent != accent ||
      oldDelegate.viewport != viewport;
}
