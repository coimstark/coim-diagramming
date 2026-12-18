import '../core/element_registry.dart';
import '../core/event_bus.dart';
import '../geometry/point.dart';
import '../geometry/rect.dart';
import '../model/diagram_element.dart';
import '../modeling/modeling.dart';

/// Collision-aware automatic placement service matching
/// `diagram-js/lib/features/auto-place`.
class AutoPlace {
  AutoPlace({
    required this.eventBus,
    required this.elementRegistry,
    required this.modeling,
    this.defaultHorizontalGap = 50.0,
    this.defaultVerticalOffset = 80.0,
  });

  final EventBus eventBus;
  final ElementRegistry elementRegistry;
  final Modeling modeling;
  final double defaultHorizontalGap;
  final double defaultVerticalOffset;

  /// Computes a non-overlapping placement position for [shape] appended from
  /// [source]. Listeners can override via `'autoPlace'` on [eventBus].
  DiagramPoint getPlacementPosition(DiagramShape source, DiagramShape shape) {
    final custom = eventBus.fire('autoPlace', <String, Object?>{
      'source': source,
      'shape': shape,
    });
    if (custom is DiagramPoint) return custom;

    var baseY = source.mid.y;
    if (source.outgoing.isNotEmpty) {
      double? maxSiblingBottom;
      for (final conn in source.outgoing) {
        final tgt = conn.target;
        if (tgt is DiagramShape && !tgt.hidden && !identical(tgt, shape)) {
          final bottom = tgt.bounds.bottom;
          if (maxSiblingBottom == null || bottom > maxSiblingBottom) {
            maxSiblingBottom = bottom;
          }
        }
      }
      if (maxSiblingBottom != null) {
        baseY = maxSiblingBottom + defaultVerticalOffset / 2 + shape.height / 2;
      }
    }

    final startCenter = DiagramPoint(
      source.bounds.right + defaultHorizontalGap + shape.width / 2,
      baseY,
    );

    return findFreePosition(
      source,
      shape,
      startCenter,
    );
  }

  /// Finds the nearest collision-free center position starting at [candidate].
  DiagramPoint findFreePosition(
    DiagramShape source,
    DiagramShape shape,
    DiagramPoint candidate,
  ) {
    var current = candidate;
    final ancestors = <DiagramElement>{};
    var anc = source.parent;
    while (anc is DiagramElement) {
      ancestors.add(anc as DiagramElement);
      anc = (anc as DiagramElement).parent;
    }

    const maxAttempts = 50;
    for (var i = 0; i < maxAttempts; i++) {
      final proposedRect = DiagramRect(
        current.x - shape.width / 2,
        current.y - shape.height / 2,
        shape.width,
        shape.height,
      );

      final overlapping = elementRegistry.queryRect(proposedRect).where((el) {
        if (identical(el, source) || identical(el, shape)) return false;
        if (el is! DiagramShape || el.isLabel || el.isRoot) return false;
        // Ignore ancestor containers (Lane -> Pool -> ...) when placing inside
        if (ancestors.contains(el)) return false;
        if (el.children.isNotEmpty && el.bounds.containsRect(proposedRect)) {
          return false;
        }
        return el.bounds.intersects(proposedRect, tolerance: 5);
      });

      if (overlapping.isEmpty) {
        return current.round();
      }
      current = DiagramPoint(current.x, current.y + defaultVerticalOffset);
    }
    return current.round();
  }

  /// Appends [shape] after [source] at a collision-free position.
  DiagramShape append(
    DiagramShape source,
    DiagramShape shape, {
    DiagramContainer? target,
    DiagramConnection? connection,
  }) {
    final pos = getPlacementPosition(source, shape);
    final appended = modeling.appendShape(
      source,
      shape,
      pos,
      target: target,
      connection: connection,
    );
    eventBus.fire('autoPlace.end', <String, Object?>{
      'source': source,
      'shape': appended,
    });
    return appended;
  }
}
