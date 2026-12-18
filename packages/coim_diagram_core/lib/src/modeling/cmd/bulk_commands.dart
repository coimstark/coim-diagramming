import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../../command/command_handler.dart';
import '../../features/align_elements.dart';
import '../../features/distribute_elements.dart';
import '../../features/space_tool.dart';
import '../../layout/anchors_helper.dart';
import '../modeling.dart';

/// Batch-creates shapes and connections around a target `position`
/// (`elements.create`).
final class CreateElementsHandler extends CommandHandler {
  CreateElementsHandler(this._modeling);

  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final elements = context['elements'] as List<DiagramElement>;
    final position = context['position'] as DiagramPoint?;
    final parent = context['parent'] as DiagramContainer?;
    final host = context['host'] as DiagramShape?;
    final hints = context['hints'] as Map<String, Object?>?;

    var offset = DiagramPoint.zero;
    if (position != null) {
      final shapes = elements.whereType<DiagramShape>().toList();
      if (shapes.isNotEmpty) {
        var minX = shapes.first.x;
        var minY = shapes.first.y;
        var maxX = shapes.first.bounds.right;
        var maxY = shapes.first.bounds.bottom;
        for (final s in shapes.skip(1)) {
          if (s.x < minX) minX = s.x;
          if (s.y < minY) minY = s.y;
          if (s.bounds.right > maxX) maxX = s.bounds.right;
          if (s.bounds.bottom > maxY) maxY = s.bounds.bottom;
        }
        final center = DiagramPoint((minX + maxX) / 2, (minY + maxY) / 2);
        offset = (position - center).round();
      }
    }

    final batchSet = elements.toSet();

    // 1. Create non-label shapes first so connection endpoints and label
    //    targets exist in the graph.
    for (final el in elements) {
      if (el is DiagramShape && el is! DiagramLabel) {
        final hasBatchAncestor =
            el.parent is DiagramElement &&
            batchSet.contains(el.parent! as DiagramElement);
        final targetParent = el.parent ?? parent;
        el.x += offset.x;
        el.y += offset.y;
        _modeling.createShape(
          el,
          DiagramPoint(el.x + el.width / 2, el.y + el.height / 2),
          targetParent,
          host: el.host ?? (hasBatchAncestor ? null : host),
          hints: hints,
        );
      }
    }

    // 2. Create connections referencing the newly created shapes.
    final connHints = <String, Object?>{...?hints, 'crop': false};
    for (final el in elements) {
      if (el is DiagramConnection) {
        final targetParent = el.parent ?? parent;
        el.waypoints = el.waypoints
            .map((w) => w.translate(offset.x, offset.y))
            .toList();
        if (el.source != null && el.target != null) {
          _modeling.createConnection(
            el.source!,
            el.target!,
            el,
            targetParent,
            hints: connHints,
          );
        }
      }
    }

    // 3. Create labels after both shapes and connections are created.
    for (final el in elements) {
      if (el is DiagramLabel) {
        final targetParent = el.parent ?? el.labelTarget?.parent ?? parent;
        el.x += offset.x;
        el.y += offset.y;
        final labelTarget = el.labelTarget;
        if (labelTarget != null) {
          _modeling.createLabel(
            labelTarget,
            DiagramPoint(el.x + el.width / 2, el.y + el.height / 2),
            el,
            parent: targetParent,
          );
        } else {
          _modeling.createShape(
            el,
            DiagramPoint(el.x + el.width / 2, el.y + el.height / 2),
            targetParent,
            hints: hints,
          );
        }
      }
    }
  }
}

/// Moves a set of shapes and their enclosed closure (`elements.move`).
final class MoveElementsHandler extends CommandHandler {
  MoveElementsHandler(this._modeling);

  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final shapes = context['shapes'] as List<DiagramElement>;
    final delta = context['delta'] as DiagramPoint;
    final newParent = context['newParent'] as DiagramContainer?;
    final newHost = context['newHost'] as DiagramShape?;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    final closure = getClosure(shapes);
    context['closure'] = closure;

    for (final el in closure.topLevel) {
      if (el is DiagramShape) {
        _modeling.moveShape(
          el,
          delta,
          newParent: newParent,
          hints: <String, Object?>{...hints, 'recurse': false, 'layout': false},
        );
        if (newHost != null &&
            (el == hints['primaryShape'] || closure.topLevel.length == 1)) {
          _modeling.updateAttachment(el, newHost);
        } else if (el.host != null &&
            newHost == null &&
            !closure.allShapes.contains(el.host)) {
          _modeling.updateAttachment(el, null);
        }
      } else if (el is DiagramConnection) {
        _modeling.moveConnection(el, delta, newParent: newParent);
      }
    }

    for (final el in closure.enclosedElements) {
      if (closure.topLevel.contains(el)) continue;
      if (el is DiagramShape) {
        _modeling.moveShape(
          el,
          delta,
          hints: const {'recurse': false, 'layout': false},
        );
      }
    }

    for (final conn in closure.enclosedConnections) {
      if (closure.topLevel.contains(conn)) continue;
      _modeling.moveConnection(conn, delta, newParent: newParent);
    }
  }

  @override
  void postExecute(CommandContext context) {
    final closure =
        context['closure']
            as ({
              Set<DiagramElement> allShapes,
              Set<DiagramConnection> allConnections,
              Set<DiagramElement> topLevel,
              Set<DiagramConnection> enclosedConnections,
              Set<DiagramElement> enclosedElements,
            })?;
    if (closure == null) return;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};
    if (hints['layout'] == false) return;
    final delta = context['delta'] as DiagramPoint;

    for (final conn in closure.allConnections) {
      if (closure.enclosedConnections.contains(conn)) continue;
      final srcMoved =
          conn.source is DiagramShape &&
          closure.allShapes.contains(conn.source);
      final tgtMoved =
          conn.target is DiagramShape &&
          closure.allShapes.contains(conn.target);
      if (srcMoved && !tgtMoved) {
        _modeling.layoutConnection(
          conn,
          hints: <String, Object?>{
            'connectionStart': getMovedSourceAnchor(
              conn,
              conn.source! as DiagramShape,
              delta,
            ),
          },
        );
      } else if (tgtMoved && !srcMoved) {
        _modeling.layoutConnection(
          conn,
          hints: <String, Object?>{
            'connectionEnd': getMovedTargetAnchor(
              conn,
              conn.target! as DiagramShape,
              delta,
            ),
          },
        );
      }
    }
  }
}

/// Batch-deletes elements (`elements.delete`).
final class DeleteElementsHandler extends CommandHandler {
  DeleteElementsHandler(this._modeling);

  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final elements = List<DiagramElement>.of(
      context['elements'] as List<DiagramElement>,
    );
    for (final el in elements) {
      if (el.parent == null) continue; // Already removed by cascading delete
      if (el is DiagramConnection) {
        _modeling.removeConnection(el);
      } else if (el is DiagramShape) {
        _modeling.removeShape(el);
      }
    }
  }
}

/// Aligns shapes along `alignment` (`elements.align`).
final class AlignElementsHandler extends CommandHandler {
  AlignElementsHandler(this._modeling);

  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final rawElements = context['elements'] as List<DiagramShape>;
    final filtered = filterAlignOrDistributeShapes(rawElements);
    if (filtered.length < 2) return;
    final alignment = context['alignment'] as AlignDirection;
    final deltas = computeAlignDeltas(filtered, alignment);
    deltas.forEach((shape, delta) {
      if (delta.x != 0 || delta.y != 0) {
        _modeling.moveElements(<DiagramElement>[shape], delta);
      }
    });
  }
}

/// Distributes shapes evenly along `axis` (`elements.distribute`).
final class DistributeElementsHandler extends CommandHandler {
  DistributeElementsHandler(this._modeling);

  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final groups = context['groups'] as List<DistributeGroup>;
    final axis = context['axis'] as DistributeAxis;
    final deltas = computeDistributeDeltas(groups, axis);
    deltas.forEach((shape, delta) {
      if (delta.x != 0 || delta.y != 0) {
        _modeling.moveElements(<DiagramElement>[shape], delta);
      }
    });
  }
}

/// Adds or removes space along an axis by moving/resizing affected shapes and
/// updating connection waypoints (`spaceTool`).
final class SpaceToolHandler extends CommandHandler {
  SpaceToolHandler(this._modeling);

  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final delta = context['delta'] as DiagramPoint;
    final direction = context['direction'] as SpaceDirection;
    final movingShapes = context['movingShapes'] as List<DiagramShape>;
    final resizingShapes = context['resizingShapes'] as List<DiagramShape>;
    final start = context['start'] as double;

    final movedOrResized = <DiagramShape>{...movingShapes, ...resizingShapes};
    for (final shape in movingShapes) {
      _modeling.moveShape(
        shape,
        delta,
        hints: const {'autoResize': false, 'layout': false, 'recurse': false},
      );
      for (final attacher in List<DiagramShape>.of(shape.attachers)) {
        if (movedOrResized.add(attacher)) {
          _modeling.moveShape(
            attacher,
            delta,
            hints: const {
              'autoResize': false,
              'layout': false,
              'recurse': false,
            },
          );
        }
      }
      for (final label in List<DiagramLabel>.of(shape.labels)) {
        if (!movedOrResized.contains(label)) {
          _modeling.moveShape(
            label,
            delta,
            hints: const {
              'autoResize': false,
              'layout': false,
              'recurse': false,
            },
          );
        }
      }
    }

    final rawMinDims = resizingShapes.isNotEmpty
        ? _modeling.eventBus.fire(
            'spaceTool.getMinDimensions',
            <String, Object?>{
              'shapes': resizingShapes,
              'axis':
                  direction == SpaceDirection.west ||
                      direction == SpaceDirection.east
                  ? 'x'
                  : 'y',
              'start': start,
            },
          )
        : null;
    final minDimsById = rawMinDims is Map
        ? rawMinDims.cast<String, ({double width, double height})>()
        : const <String, ({double width, double height})>{};

    final oldBoundsMap = <DiagramShape, DiagramRect>{};
    for (final shape in resizingShapes) {
      oldBoundsMap[shape] = shape.bounds;
      final minDim = minDimsById[shape.id];
      final newBounds = computeResizedSpaceBounds(
        shape,
        direction,
        delta,
        minWidth: minDim?.width ?? 10,
        minHeight: minDim?.height ?? 10,
      );
      _modeling.resizeShape(
        shape,
        newBounds,
        hints: const {
          'attachSupport': false,
          'autoResize': false,
          'layout': false,
        },
      );
    }

    final connections = collectSpaceToolConnections(
      movingShapes,
      resizingShapes,
    );
    final movingSet = movingShapes.toSet();
    final resizingSet = resizingShapes.toSet();

    bool isPastStart(DiagramPoint pt) {
      final axisIsX =
          direction == SpaceDirection.west || direction == SpaceDirection.east;
      final coord = axisIsX ? pt.x : pt.y;
      return switch (direction) {
        SpaceDirection.east || SpaceDirection.south => coord > start,
        SpaceDirection.west || SpaceDirection.north => coord < start,
      };
    }

    for (final conn in connections) {
      final srcMoving = movingSet.contains(conn.source);
      final tgtMoving = movingSet.contains(conn.target);
      final srcResized = resizingSet.contains(conn.source);
      final tgtResized = resizingSet.contains(conn.target);

      if (srcMoving && tgtMoving) {
        _modeling.moveConnection(conn, delta);
        for (final label in List<DiagramLabel>.of(conn.labels)) {
          _modeling.moveShape(
            label,
            delta,
            hints: const {
              'autoResize': false,
              'layout': false,
              'recurse': false,
            },
          );
        }
      } else {
        final updated = conn.waypoints
            .map((pt) => isPastStart(pt) ? pt.translate(delta.x, delta.y) : pt)
            .toList();
        _modeling.updateWaypoints(conn, updated);

        if ((srcResized || srcMoving) && conn.source is DiagramShape) {
          final srcShape = conn.source! as DiagramShape;
          if (srcResized) {
            final anchor = getResizedSourceAnchor(
              conn,
              srcShape,
              oldBoundsMap[srcShape]!,
            );
            _modeling.layoutConnection(
              conn,
              hints: <String, Object?>{'connectionStart': anchor},
            );
          }
        }
        if ((tgtResized || tgtMoving) && conn.target is DiagramShape) {
          final tgtShape = conn.target! as DiagramShape;
          if (tgtResized) {
            final anchor = getResizedTargetAnchor(
              conn,
              tgtShape,
              oldBoundsMap[tgtShape]!,
            );
            _modeling.layoutConnection(
              conn,
              hints: <String, Object?>{'connectionEnd': anchor},
            );
          }
        }
      }
    }
  }
}
