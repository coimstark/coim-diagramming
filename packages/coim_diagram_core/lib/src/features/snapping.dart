import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

/// Visual alignment guide line emitted during snapping.
final class SnapGuide {
  const SnapGuide({
    required this.isVertical,
    required this.position,
    required this.start,
    required this.end,
  });

  final bool isVertical;
  final double position;
  final double start;
  final double end;
}

/// Result of snapping a candidate bounds/point against grid and nearby shapes.
final class SnapResult {
  const SnapResult({required this.point, this.guides = const <SnapGuide>[]});

  final DiagramPoint point;
  final List<SnapGuide> guides;
}

/// Result of snapping candidate resize bounds against nearby shapes and grid.
final class ResizeSnapResult {
  const ResizeSnapResult({
    required this.bounds,
    this.guides = const <SnapGuide>[],
  });

  final DiagramRect bounds;
  final List<SnapGuide> guides;
}

/// Grid + alignment snapping engine matching `diagram-js/lib/features/snapping`
/// and `diagram-js/lib/features/grid-snapping`.
final class Snapping {
  const Snapping({
    this.gridSize = 10.0,
    this.gridEnabled = true,
    this.alignmentThreshold = 6.0,
  });

  final double gridSize;
  final bool gridEnabled;
  final double alignmentThreshold;

  double snapValueToGrid(double value) {
    if (!gridEnabled || gridSize <= 0) return value;
    return (value / gridSize).round() * gridSize;
  }

  DiagramPoint snapPointToGrid(DiagramPoint point) {
    return DiagramPoint(snapValueToGrid(point.x), snapValueToGrid(point.y));
  }

  double _effectiveThreshold(double zoom) =>
      alignmentThreshold / math.max(0.1, zoom);

  /// Snaps a candidate top-left [origin] of a shape with [size] against peer
  /// [candidates] (falling back to grid snapping when no alignment guide hits).
  SnapResult snapShapeOrigin(
    DiagramPoint origin,
    DiagramPoint size,
    Iterable<DiagramShape> candidates, {
    double zoom = 1.0,
  }) {
    final guides = <SnapGuide>[];
    final threshold = _effectiveThreshold(zoom);
    final candCenterX = origin.x + size.x / 2;
    final candCenterY = origin.y + size.y / 2;
    final candRight = origin.x + size.x;
    final candBottom = origin.y + size.y;

    double? bestDx;
    double bestDistX = threshold + 1;
    DiagramShape? bestRefX;
    double? guideXPos;

    double? bestDy;
    double bestDistY = threshold + 1;
    DiagramShape? bestRefY;
    double? guideYPos;

    void checkX(double diff, DiagramShape peer, double guidePos) {
      final ad = diff.abs();
      if (ad < bestDistX) {
        bestDistX = ad;
        bestDx = diff;
        bestRefX = peer;
        guideXPos = guidePos;
      }
    }

    void checkY(double diff, DiagramShape peer, double guidePos) {
      final ad = diff.abs();
      if (ad < bestDistY) {
        bestDistY = ad;
        bestDy = diff;
        bestRefY = peer;
        guideYPos = guidePos;
      }
    }

    for (final peer in candidates) {
      if (peer.hidden || peer.isRoot || peer.isLabel) continue;
      final peerMid = peer.bounds.exactMid;
      final peerRight = peer.bounds.right;
      final peerBottom = peer.bounds.bottom;

      // Center, left, and right edge X alignments
      checkX(peerMid.x - candCenterX, peer, peerMid.x);
      checkX(peer.x - origin.x, peer, peer.x);
      checkX(peerRight - candRight, peer, peerRight);
      checkX(peerRight - origin.x, peer, peerRight);
      checkX(peer.x - candRight, peer, peer.x);

      // Center, top, and bottom edge Y alignments
      checkY(peerMid.y - candCenterY, peer, peerMid.y);
      checkY(peer.y - origin.y, peer, peer.y);
      checkY(peerBottom - candBottom, peer, peerBottom);
      checkY(peerBottom - origin.y, peer, peerBottom);
      checkY(peer.y - candBottom, peer, peer.y);
    }

    final snappedX = bestDx != null && bestDistX <= threshold
        ? origin.x + bestDx!
        : snapValueToGrid(origin.x);
    final snappedY = bestDy != null && bestDistY <= threshold
        ? origin.y + bestDy!
        : snapValueToGrid(origin.y);

    if (bestRefX != null && guideXPos != null && bestDistX <= threshold) {
      final minY = snappedY < bestRefX!.y ? snappedY : bestRefX!.y;
      final maxY = (snappedY + size.y) > bestRefX!.bounds.bottom
          ? (snappedY + size.y)
          : bestRefX!.bounds.bottom;
      guides.add(
        SnapGuide(
          isVertical: true,
          position: guideXPos!,
          start: minY,
          end: maxY,
        ),
      );
    }

    if (bestRefY != null && guideYPos != null && bestDistY <= threshold) {
      final minX = snappedX < bestRefY!.x ? snappedX : bestRefY!.x;
      final maxX = (snappedX + size.x) > bestRefY!.bounds.right
          ? (snappedX + size.x)
          : bestRefY!.bounds.right;
      guides.add(
        SnapGuide(
          isVertical: false,
          position: guideYPos!,
          start: minX,
          end: maxX,
        ),
      );
    }

    return SnapResult(
      point: DiagramPoint(snappedX.roundToDouble(), snappedY.roundToDouble()),
      guides: guides,
    );
  }

  /// Snaps candidate resize [bounds] edges (moving [direction] edges) against
  /// peer shapes and the grid.
  ResizeSnapResult snapResizeBounds(
    DiagramRect bounds,
    String direction,
    Iterable<DiagramShape> candidates, {
    double minWidth = 24,
    double minHeight = 24,
    double zoom = 1.0,
  }) {
    final guides = <SnapGuide>[];
    final threshold = _effectiveThreshold(zoom);
    final moveLeft = direction.contains('w');
    final moveRight = direction.contains('e');
    final moveTop = direction.contains('n');
    final moveBottom = direction.contains('s');

    var left = bounds.left;
    var top = bounds.top;
    var right = bounds.right;
    var bottom = bounds.bottom;

    double snapEdge(
      double value,
      Iterable<double> refs,
      bool isVertical,
      double spanMin,
      double spanMax,
    ) {
      double? bestRef;
      var bestDist = threshold + 1;
      for (final r in refs) {
        final d = (r - value).abs();
        if (d < bestDist) {
          bestDist = d;
          bestRef = r;
        }
      }
      if (bestRef != null && bestDist <= threshold) {
        guides.add(
          SnapGuide(
            isVertical: isVertical,
            position: bestRef,
            start: spanMin,
            end: spanMax,
          ),
        );
        return bestRef;
      }
      return snapValueToGrid(value);
    }

    final peers = candidates
        .where((p) => !p.hidden && !p.isRoot && !p.isLabel)
        .toList();
    final xRefs = <double>[
      for (final p in peers) ...<double>[
        p.x,
        p.bounds.exactMid.x,
        p.bounds.right,
      ],
    ];
    final yRefs = <double>[
      for (final p in peers) ...<double>[
        p.y,
        p.bounds.exactMid.y,
        p.bounds.bottom,
      ],
    ];

    if (moveLeft) {
      left = math.min(
        right - minWidth,
        snapEdge(left, xRefs, true, top, bottom),
      );
    }
    if (moveRight) {
      right = math.max(
        left + minWidth,
        snapEdge(right, xRefs, true, top, bottom),
      );
    }
    if (moveTop) {
      top = math.min(
        bottom - minHeight,
        snapEdge(top, yRefs, false, left, right),
      );
    }
    if (moveBottom) {
      bottom = math.max(
        top + minHeight,
        snapEdge(bottom, yRefs, false, left, right),
      );
    }

    return ResizeSnapResult(
      bounds: DiagramRect.fromLTRB(
        left.roundToDouble(),
        top.roundToDouble(),
        right.roundToDouble(),
        bottom.roundToDouble(),
      ),
      guides: guides,
    );
  }

  /// Snaps a dragged bendpoint [candidate] orthogonally to adjacent [neighbors]
  /// (`BendpointSnapping`), falling back to grid snapping.
  SnapResult snapBendpoint(
    DiagramPoint candidate,
    Iterable<DiagramPoint> neighbors, {
    double zoom = 1.0,
  }) {
    final guides = <SnapGuide>[];
    final threshold = _effectiveThreshold(zoom);
    double? snapX;
    double bestDx = threshold + 1;
    DiagramPoint? refX;

    double? snapY;
    double bestDy = threshold + 1;
    DiagramPoint? refY;

    for (final n in neighbors) {
      final dx = (n.x - candidate.x).abs();
      if (dx < bestDx) {
        bestDx = dx;
        snapX = n.x;
        refX = n;
      }
      final dy = (n.y - candidate.y).abs();
      if (dy < bestDy) {
        bestDy = dy;
        snapY = n.y;
        refY = n;
      }
    }

    final fx = snapX != null && bestDx <= threshold
        ? snapX
        : snapValueToGrid(candidate.x);
    final fy = snapY != null && bestDy <= threshold
        ? snapY
        : snapValueToGrid(candidate.y);

    if (refX != null && bestDx <= threshold) {
      guides.add(
        SnapGuide(
          isVertical: true,
          position: fx,
          start: math.min(fy, refX.y),
          end: math.max(fy, refX.y),
        ),
      );
    }
    if (refY != null && bestDy <= threshold) {
      guides.add(
        SnapGuide(
          isVertical: false,
          position: fy,
          start: math.min(fx, refY.x),
          end: math.max(fx, refY.x),
        ),
      );
    }

    return SnapResult(
      point: DiagramPoint(fx.roundToDouble(), fy.roundToDouble()),
      guides: guides,
    );
  }
}
