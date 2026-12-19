import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../../command/command_handler.dart';
import '../../layout/anchors_helper.dart';
import '../../layout/layouter.dart';
import '../../rules/rules.dart';
import '../modeling.dart';

/// Creates a shape inside a parent container and optionally attaches it to a
/// host shape (`shape.create`).
final class CreateShapeHandler extends CommandHandler {
  CreateShapeHandler(this._canvas, this._elementRegistry);

  final DiagramCanvas _canvas;
  final ElementRegistry _elementRegistry;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final position = context['position'] as DiagramPoint?;
    final parent = context['parent'] as DiagramContainer?;
    final parentIndex = context['parentIndex'] as int?;
    final host = context['host'] as DiagramShape?;

    if (position != null) {
      shape.x = (position.x - shape.width / 2).roundToDouble();
      shape.y = (position.y - shape.height / 2).roundToDouble();
    }

    _canvas.addShape(shape, parent, parentIndex);
    _elementRegistry.updateBounds(shape);

    final dirty = <DiagramElement>[shape];
    if (host != null) {
      shape.host = host;
      dirty.add(host);
    }
    return dirty;
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final host = context['host'] as DiagramShape?;
    _canvas.removeShape(shape);
    final dirty = <DiagramElement>[shape];
    if (host != null) {
      shape.host = null;
      dirty.add(host);
    }
    return dirty;
  }
}

/// Creates a label linked to a `labelTarget` element (`label.create`).
final class CreateLabelHandler extends CommandHandler {
  CreateLabelHandler(this._canvas, this._elementRegistry);

  final DiagramCanvas _canvas;
  final ElementRegistry _elementRegistry;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final label = context['shape'] as DiagramLabel;
    final position = context['position'] as DiagramPoint?;
    final parent = context['parent'] as DiagramContainer?;
    final labelTarget = context['labelTarget'] as DiagramElement?;

    if (position != null) {
      label.x = (position.x - label.width / 2).roundToDouble();
      label.y = (position.y - label.height / 2).roundToDouble();
    }
    if (labelTarget != null) {
      label.labelTarget = labelTarget;
    }

    _canvas.addShape(label, parent);
    _elementRegistry.updateBounds(label);
    return <DiagramElement>[label, ?labelTarget];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final label = context['shape'] as DiagramLabel;
    final target = label.labelTarget;
    context['labelTarget'] ??= target;
    label.labelTarget = null;
    _canvas.removeShape(label);
    return <DiagramElement>[label, ?target];
  }
}

/// Deletes a shape along with its incoming/outgoing connections, children, and
/// labels (`shape.delete`).
final class DeleteShapeHandler extends CommandHandler {
  DeleteShapeHandler(this._canvas, this._modeling);

  final DiagramCanvas _canvas;
  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    // Drain live lists (`saveClear` pattern) so self-loops and nested child
    // connections are never deleted twice.
    while (shape.incoming.isNotEmpty) {
      final conn = shape.incoming.first;
      if (conn.parent != null) {
        _modeling.removeConnection(conn, hints: const {'nested': true});
      } else {
        conn.target = null;
      }
    }
    while (shape.outgoing.isNotEmpty) {
      final conn = shape.outgoing.first;
      if (conn.parent != null) {
        _modeling.removeConnection(conn, hints: const {'nested': true});
      } else {
        conn.source = null;
      }
    }
    while (shape.labels.isNotEmpty) {
      final label = shape.labels.first;
      if (label.parent != null) {
        _modeling.removeShape(label, hints: const {'nested': true});
      } else {
        label.labelTarget = null;
      }
    }
    while (shape.attachers.isNotEmpty) {
      final attacher = shape.attachers.first;
      if (attacher.parent != null) {
        _modeling.removeShape(attacher, hints: const {'nested': true});
      } else {
        attacher.host = null;
      }
    }
    while (shape.children.isNotEmpty) {
      final child = shape.children.first;
      if (child.parent == null) {
        shape.children.internalRemove(child);
        continue;
      }
      if (child is DiagramConnection) {
        _modeling.removeConnection(child, hints: const {'nested': true});
      } else if (child is DiagramShape) {
        _modeling.removeShape(child, hints: const {'nested': true});
      } else {
        child.parent = null;
      }
    }
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final oldParent = shape.parent;
    final oldHost = shape.host;
    context['oldParent'] = oldParent;
    context['oldParentIndex'] = oldParent != null
        ? oldParent.children.indexOf(shape)
        : -1;
    context['oldHost'] = oldHost;
    DiagramElement? oldLabelTarget;
    if (shape is DiagramLabel) {
      oldLabelTarget = shape.labelTarget;
      context['oldLabelTarget'] = oldLabelTarget;
      shape.labelTarget = null;
    }
    shape.host = null;
    _canvas.removeShape(shape);
    return <DiagramElement>[shape, ?oldHost, ?oldLabelTarget];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final oldParent = context['oldParent'] as DiagramContainer?;
    final oldIndex = context['oldParentIndex'] as int?;
    final oldHost = context['oldHost'] as DiagramShape?;
    final oldLabelTarget = context['oldLabelTarget'] as DiagramElement?;
    _canvas.addShape(
      shape,
      oldParent,
      oldIndex != null && oldIndex >= 0 ? oldIndex : null,
    );
    if (oldHost != null) {
      shape.host = oldHost;
    }
    if (shape is DiagramLabel) {
      shape.labelTarget = oldLabelTarget;
    }
    return <DiagramElement>[shape, ?oldHost, ?oldLabelTarget];
  }
}

/// Moves a shape by `delta` and optionally reparents it (`shape.move`).
final class MoveShapeHandler extends CommandHandler {
  MoveShapeHandler(this._modeling, this._elementRegistry);

  final Modeling _modeling;
  final ElementRegistry _elementRegistry;

  DiagramShape _resolveLive(DiagramShape orig) {
    final live = _elementRegistry.get(orig.id);
    return live is DiagramShape ? live : orig;
  }

  @override
  void preExecute(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    context['shape'] = shape;
    final delta = context['delta'] as DiagramPoint;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    if (hints['recurse'] != false) {
      final movedSet = <DiagramElement>{};
      for (final child in List<DiagramElement>.of(shape.children)) {
        movedSet.add(child);
        if (child is DiagramShape) {
          _modeling.moveShape(
            child,
            delta,
            hints: const {'recurse': true, 'layout': false},
          );
        } else if (child is DiagramConnection) {
          _modeling.moveConnection(child, delta);
        }
      }
      for (final attacher in List<DiagramShape>.of(shape.attachers)) {
        if (!movedSet.add(attacher)) continue;
        _modeling.moveShape(
          attacher,
          delta,
          hints: const {'recurse': true, 'layout': false},
        );
      }
      for (final label in List<DiagramLabel>.of(shape.labels)) {
        if (!movedSet.add(label)) continue;
        _modeling.moveShape(
          label,
          delta,
          hints: const {'recurse': false, 'layout': false},
        );
      }
    }
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    context['shape'] = shape;
    final delta = context['delta'] as DiagramPoint;
    final newParent = context['newParent'] as DiagramContainer?;
    final newParentIndex = context['newParentIndex'] as int?;

    context['oldParent'] = shape.parent;
    context['oldParentIndex'] = shape.parent?.children.indexOf(shape) ?? -1;

    shape.x += delta.x;
    shape.y += delta.y;

    if (newParent != null &&
        (!identical(newParent, shape.parent) || newParentIndex != null)) {
      shape.setParentAt(newParent, newParentIndex);
    }

    _elementRegistry.updateBounds(shape);
    return <DiagramElement>[shape];
  }

  @override
  void postExecute(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    final delta = context['delta'] as DiagramPoint;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};
    if (hints['layout'] != false) {
      for (final conn in List<DiagramConnection>.of(shape.incoming)) {
        final anchor = getMovedTargetAnchor(conn, shape, delta);
        _modeling.layoutConnection(
          conn,
          hints: <String, Object?>{'connectionEnd': anchor},
        );
      }
      for (final conn in List<DiagramConnection>.of(shape.outgoing)) {
        final anchor = getMovedSourceAnchor(conn, shape, delta);
        _modeling.layoutConnection(
          conn,
          hints: <String, Object?>{'connectionStart': anchor},
        );
      }
    }
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    final delta = context['delta'] as DiagramPoint;
    final oldParent = context['oldParent'] as DiagramContainer?;
    final oldIndex = context['oldParentIndex'] as int?;
    final newParent = context['newParent'] as DiagramContainer?;
    final newParentIndex = context['newParentIndex'] as int?;

    shape.x -= delta.x;
    shape.y -= delta.y;

    if (oldParent != null &&
        (!identical(oldParent, shape.parent) ||
            (identical(newParent, oldParent) && newParentIndex != null))) {
      final liveOldParent = oldParent is DiagramElement
          ? _elementRegistry.get((oldParent as DiagramElement).id)
          : null;
      final targetParent = liveOldParent is DiagramContainer
          ? liveOldParent as DiagramContainer
          : oldParent;
      shape.setParentAt(
        targetParent,
        oldIndex != null && oldIndex >= 0 ? oldIndex : null,
      );
    }

    _elementRegistry.updateBounds(shape);
    return <DiagramElement>[shape];
  }
}

/// Resizes a shape to `newBounds` (`shape.resize`).
final class ResizeShapeHandler extends CommandHandler {
  ResizeShapeHandler(this._modeling, this._elementRegistry);

  final Modeling _modeling;
  final ElementRegistry _elementRegistry;

  DiagramShape _resolveLive(DiagramShape orig) {
    final live = _elementRegistry.get(orig.id);
    return live is DiagramShape ? live : orig;
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    context['shape'] = shape;
    final newBounds = context['newBounds'] as DiagramRect;
    context['oldBounds'] = shape.bounds;
    shape.setBounds(newBounds);
    _elementRegistry.updateBounds(shape);
    return <DiagramElement>[shape];
  }

  @override
  void postExecute(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    final oldBounds = context['oldBounds'] as DiagramRect? ?? shape.bounds;
    final newBounds = shape.bounds;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    if (hints['attachSupport'] != false) {
      for (final attacher in List<DiagramShape>.of(shape.attachers)) {
        final attachDelta = getNewAttachShapeDelta(
          attacher,
          oldBounds,
          newBounds,
        );
        if (attachDelta.x != 0 || attachDelta.y != 0) {
          _modeling.moveShape(
            attacher,
            attachDelta,
            hints: const {'autoResize': false},
          );
        }
      }
    }

    if (hints['layout'] != false) {
      for (final conn in List<DiagramConnection>.of(shape.incoming)) {
        _modeling.layoutConnection(
          conn,
          hints: <String, Object?>{
            'connectionEnd': getResizedTargetAnchor(conn, shape, oldBounds),
          },
        );
      }
      for (final conn in List<DiagramConnection>.of(shape.outgoing)) {
        _modeling.layoutConnection(
          conn,
          hints: <String, Object?>{
            'connectionStart': getResizedSourceAnchor(conn, shape, oldBounds),
          },
        );
      }
    }
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = _resolveLive(context['shape'] as DiagramShape);
    final oldBounds = context['oldBounds'] as DiagramRect;
    shape.setBounds(oldBounds);
    _elementRegistry.updateBounds(shape);
    return <DiagramElement>[shape];
  }
}

/// Replaces `oldShape` with `newShape` while preserving connections and
/// children where requested (`shape.replace`).
final class ReplaceShapeHandler extends CommandHandler {
  ReplaceShapeHandler(this._modeling, this._rules);

  final Modeling _modeling;
  final Rules _rules;

  @override
  void preExecute(CommandContext context) {
    final oldShape = context['oldShape'] as DiagramShape;
    final newShape = context['newShape'] as DiagramShape;
    final parent = oldShape.parent;
    final oldParentIndex = parent != null
        ? parent.children.indexOf(oldShape)
        : -1;
    final oldBounds = oldShape.bounds;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    // Keep center aligned unless caller set explicit bounds
    if (newShape.width == 0 && newShape.height == 0) {
      newShape.setBounds(oldShape.bounds);
    } else if (hints['preserveCenter'] != false &&
        newShape.x == 0 &&
        newShape.y == 0) {
      final mid = oldShape.mid;
      newShape.x = (mid.x - newShape.width / 2).roundToDouble();
      newShape.y = (mid.y - newShape.height / 2).roundToDouble();
    }

    _modeling.createShape(
      newShape,
      DiagramPoint(
        newShape.x + newShape.width / 2,
        newShape.y + newShape.height / 2,
      ),
      parent,
      parentIndex: oldParentIndex >= 0 ? oldParentIndex : null,
      host: hints['detachHost'] == true
          ? null
          : (newShape.host ?? oldShape.host),
      hints: hints,
    );

    if (hints['moveAttachers'] != false) {
      for (final attacher in List<DiagramShape>.of(oldShape.attachers)) {
        _modeling.updateAttachment(attacher, newShape);
        final attachDelta = getNewAttachShapeDelta(
          attacher,
          oldBounds,
          newShape.bounds,
        );
        if (attachDelta.x != 0 || attachDelta.y != 0) {
          _modeling.moveShape(
            attacher,
            attachDelta,
            hints: const {'autoResize': false},
          );
        }
      }
    }

    if (hints['moveChildren'] != false) {
      for (final child in List<DiagramElement>.of(oldShape.children)) {
        if (child is DiagramShape) {
          _modeling.moveShape(
            child,
            DiagramPoint.zero,
            newParent: newShape,
            hints: const {'recurse': false, 'layout': false},
          );
        } else if (child is DiagramConnection) {
          _modeling.moveConnection(
            child,
            DiagramPoint.zero,
            newParent: newShape,
          );
        }
      }
    }

    if (hints['moveLabels'] == true ||
        (hints['moveLabels'] != false &&
            newShape.labels.isEmpty &&
            newShape.businessObject == null)) {
      for (final label in List<DiagramLabel>.of(oldShape.labels)) {
        label.labelTarget = newShape;
      }
    }

    final incoming = List<DiagramConnection>.of(oldShape.incoming);
    final outgoing = List<DiagramConnection>.of(oldShape.outgoing);

    for (final conn in incoming) {
      if (identical(conn.source, oldShape) &&
          identical(conn.target, oldShape)) {
        if (_rules.allowed('connection.reconnect', {
          'connection': conn,
          'source': newShape,
          'target': newShape,
        })) {
          _modeling.reconnect(conn, newShape, newShape);
        }
        continue;
      }
      if (_rules.allowed('connection.reconnect', {
        'connection': conn,
        'source': conn.source,
        'target': newShape,
      })) {
        final anchor = getResizedTargetAnchor(conn, newShape, oldBounds);
        _modeling.reconnectEnd(
          conn,
          newShape,
          dockingOrWaypoints: <DiagramPoint>[anchor],
        );
      }
    }
    for (final conn in outgoing) {
      if (identical(conn.source, oldShape) &&
          identical(conn.target, oldShape)) {
        continue; // Already handled above
      }
      if (_rules.allowed('connection.reconnect', {
        'connection': conn,
        'source': newShape,
        'target': conn.target,
      })) {
        final anchor = getResizedSourceAnchor(conn, newShape, oldBounds);
        _modeling.reconnectStart(
          conn,
          newShape,
          dockingOrWaypoints: <DiagramPoint>[anchor],
        );
      }
    }

    context['newShape'] = newShape;
  }

  @override
  void postExecute(CommandContext context) {
    final oldShape = context['oldShape'] as DiagramShape;
    _modeling.removeShape(oldShape);
  }
}

/// Appends a new target shape and connects it from `source` (`shape.append`).
final class AppendShapeHandler extends CommandHandler {
  AppendShapeHandler(this._modeling, this._layouter, this._rules);

  final Modeling _modeling;
  final BaseLayouter _layouter;
  final Rules _rules;

  @override
  void preExecute(CommandContext context) {
    final source = context['source'] as DiagramShape;
    final shape = context['shape'] as DiagramShape;
    final position = context['position'] as DiagramPoint;
    final target = context['target'] as DiagramContainer? ?? source.parent;
    final connection = context['connection'] as DiagramConnection?;
    final hints = context['hints'] as Map<String, Object?>?;

    _modeling.createShape(shape, position, target, hints: hints);

    if (connection != null) {
      if (_rules.evaluate('connection.create', {
            'connection': connection,
            'source': source,
            'target': shape,
            'parent': target,
          }) ==
          false) {
        return;
      }
      connection.source = source;
      connection.target = shape;
      if (connection.waypoints.isEmpty) {
        connection.waypoints = _layouter.layoutConnection(
          connection,
          source: source,
          target: shape,
        );
      }
      _modeling.createConnection(
        source,
        shape,
        connection,
        target,
        hints: hints,
      );
    } else {
      if (_rules.evaluate('connection.create', {
            'source': source,
            'target': shape,
            'parent': target,
          }) ==
          false) {
        return;
      }
      final createdConn = _modeling.connect(
        source,
        shape,
        parent: target,
        hints: hints,
      );
      context['connection'] = createdConn;
    }
  }
}

/// Toggles collapsed state of a container shape (`shape.toggleCollapse`).
final class ToggleShapeCollapseHandler extends CommandHandler {
  ToggleShapeCollapseHandler(this._modeling, this._elementRegistry);

  final Modeling _modeling;
  final ElementRegistry _elementRegistry;

  void _updateDescendantsVisibility(
    DiagramContainer container,
    bool collapseParent,
    List<DiagramElement> changed,
  ) {
    for (final child in container.children) {
      final targetHidden =
          collapseParent || (container is DiagramShape && container.collapsed);
      if (child.hidden != targetHidden) {
        child.hidden = targetHidden;
        changed.add(child);
      }
      if (child is DiagramContainer && !targetHidden) {
        // When expanding an ancestor, respect nested containers that remain
        // collapsed so their children stay hidden.
        _updateDescendantsVisibility(
          child as DiagramContainer,
          child is DiagramShape && child.collapsed,
          changed,
        );
      } else if (child is DiagramContainer && targetHidden) {
        _updateDescendantsVisibility(child as DiagramContainer, true, changed);
      }
    }
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final newCollapsed = !shape.collapsed;
    context['oldBounds'] = shape.bounds;
    shape.collapsed = newCollapsed;

    final changedHidden = <DiagramElement>[];
    _updateDescendantsVisibility(shape, newCollapsed, changedHidden);
    context['changedHidden'] = changedHidden;

    final targetBounds = context['newBounds'] as DiagramRect?;
    if (targetBounds != null) {
      shape.setBounds(targetBounds);
      _elementRegistry.updateBounds(shape);
    }
    return <DiagramElement>[shape, ...changedHidden];
  }

  @override
  void postExecute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final oldBounds = context['oldBounds'] as DiagramRect? ?? shape.bounds;
    for (final conn in List<DiagramConnection>.of(shape.incoming)) {
      _modeling.layoutConnection(
        conn,
        hints: <String, Object?>{
          'connectionEnd': getResizedTargetAnchor(conn, shape, oldBounds),
        },
      );
    }
    for (final conn in List<DiagramConnection>.of(shape.outgoing)) {
      _modeling.layoutConnection(
        conn,
        hints: <String, Object?>{
          'connectionStart': getResizedSourceAnchor(conn, shape, oldBounds),
        },
      );
    }
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final oldBounds = context['oldBounds'] as DiagramRect;
    final changedHidden =
        context['changedHidden'] as List<DiagramElement>? ?? const [];

    shape.collapsed = !shape.collapsed;
    for (final child in changedHidden) {
      child.hidden = !child.hidden;
    }
    shape.setBounds(oldBounds);
    _elementRegistry.updateBounds(shape);
    return <DiagramElement>[shape, ...changedHidden];
  }
}

/// Attaches or detaches a shape (e.g. boundary event) from a host shape
/// (`element.updateAttachment`).
final class UpdateAttachmentHandler extends CommandHandler {
  @override
  List<DiagramElement> execute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final newHost = context['newHost'] as DiagramShape?;
    final oldHost = shape.host;
    context['oldHost'] = oldHost;
    shape.host = newHost;
    return <DiagramElement>[shape, ?oldHost, ?newHost];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final oldHost = context['oldHost'] as DiagramShape?;
    final currentHost = shape.host;
    shape.host = oldHost;
    return <DiagramElement>[shape, ?oldHost, ?currentHost];
  }
}
