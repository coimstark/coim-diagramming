import '../../command/command_handler.dart';
import '../../core/canvas_model.dart';
import '../../core/element_registry.dart';
import '../../geometry/point.dart';
import '../../layout/connection_docking.dart';
import '../../layout/layouter.dart';
import '../../model/diagram_element.dart';
import '../modeling.dart';

/// Creates a connection between `source` and `target` (`connection.create`).
final class CreateConnectionHandler extends CommandHandler {
  CreateConnectionHandler(
    this._canvas,
    this._elementRegistry,
    this._layouter, [
    this._resolveDocking,
  ]);

  final DiagramCanvas _canvas;
  final ElementRegistry _elementRegistry;
  final BaseLayouter _layouter;
  final ConnectionDocking? Function()? _resolveDocking;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final source = context['source'] as DiagramElement;
    final target = context['target'] as DiagramElement;
    final parent = context['parent'] as DiagramContainer?;
    final parentIndex = context['parentIndex'] as int?;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    connection.source = source;
    connection.target = target;

    if (connection.waypoints.isEmpty) {
      connection.waypoints = _layouter.layoutConnection(
        connection,
        source: source,
        target: target,
        connectionStart: hints['connectionStart'] as DiagramPoint?,
        connectionEnd: hints['connectionEnd'] as DiagramPoint?,
        preferredLayouts:
            (hints['preferredLayouts'] as List<String>?) ?? const [],
      );
    }

    final docking = _resolveDocking?.call();
    if (docking != null &&
        hints['crop'] != false &&
        connection.waypoints.length >= 2) {
      connection.waypoints = docking.getCroppedWaypoints(
        connection,
        source: source,
        target: target,
      );
    }

    _canvas.addConnection(connection, parent, parentIndex);
    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection, source, target];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final oldSource = connection.source;
    final oldTarget = connection.target;
    _canvas.removeConnection(connection);
    connection.source = null;
    connection.target = null;
    return <DiagramElement>[connection, ?oldSource, ?oldTarget];
  }
}

/// Deletes a connection and its attached labels (`connection.delete`).
final class DeleteConnectionHandler extends CommandHandler {
  DeleteConnectionHandler(this._canvas, this._modeling);

  final DiagramCanvas _canvas;
  final Modeling _modeling;

  @override
  void preExecute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    for (final label in List<DiagramLabel>.of(connection.labels)) {
      _modeling.removeShape(label, hints: const {'nested': true});
    }
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final oldParent = connection.parent;
    context['oldParent'] = oldParent;
    context['oldParentIndex'] = oldParent != null
        ? oldParent.children.indexOf(connection)
        : -1;
    context['source'] = connection.source;
    context['target'] = connection.target;

    connection.source = null;
    connection.target = null;
    _canvas.removeConnection(connection);
    return <DiagramElement>[connection];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final oldParent = context['oldParent'] as DiagramContainer?;
    final oldIndex = context['oldParentIndex'] as int?;
    final source = context['source'] as DiagramElement?;
    final target = context['target'] as DiagramElement?;

    connection.source = source;
    connection.target = target;
    _canvas.addConnection(
      connection,
      oldParent,
      oldIndex != null && oldIndex >= 0 ? oldIndex : null,
    );
    return <DiagramElement>[connection];
  }
}

/// Translates all waypoints of a connection by `delta` and optionally updates
/// parent (`connection.move`).
final class MoveConnectionHandler extends CommandHandler {
  MoveConnectionHandler(this._elementRegistry);

  final ElementRegistry _elementRegistry;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final delta = context['delta'] as DiagramPoint;
    final newParent = context['newParent'] as DiagramContainer?;
    final newParentIndex = context['newParentIndex'] as int?;

    context['oldParent'] = connection.parent;
    context['oldParentIndex'] =
        connection.parent?.children.indexOf(connection) ?? -1;

    connection.waypoints = connection.waypoints
        .map((w) => w.translate(delta.x, delta.y))
        .toList();

    if (newParent != null &&
        (!identical(newParent, connection.parent) || newParentIndex != null)) {
      connection.setParentAt(newParent, newParentIndex);
    }

    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final delta = context['delta'] as DiagramPoint;
    final oldParent = context['oldParent'] as DiagramContainer?;
    final oldIndex = context['oldParentIndex'] as int?;
    final newParent = context['newParent'] as DiagramContainer?;
    final newParentIndex = context['newParentIndex'] as int?;

    connection.waypoints = connection.waypoints
        .map((w) => w.translate(-delta.x, -delta.y))
        .toList();

    if (oldParent != null &&
        (!identical(oldParent, connection.parent) ||
            (identical(newParent, oldParent) && newParentIndex != null))) {
      connection.setParentAt(
        oldParent,
        oldIndex != null && oldIndex >= 0 ? oldIndex : null,
      );
    }

    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection];
  }
}

/// Re-computes connection waypoints via `BaseLayouter` (`connection.layout`).
final class LayoutConnectionHandler extends CommandHandler {
  LayoutConnectionHandler(
    this._layouter,
    this._elementRegistry, [
    this._resolveDocking,
  ]);

  final BaseLayouter _layouter;
  final ElementRegistry _elementRegistry;
  final ConnectionDocking? Function()? _resolveDocking;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    context['oldWaypoints'] = List<DiagramPoint>.of(connection.waypoints);
    var laidOut = _layouter.layoutConnection(
      connection,
      source: hints['source'] as DiagramElement?,
      target: hints['target'] as DiagramElement?,
      connectionStart: hints['connectionStart'] as DiagramPoint?,
      connectionEnd: hints['connectionEnd'] as DiagramPoint?,
      preferredLayouts:
          (hints['preferredLayouts'] as List<String>?) ?? const [],
      preserveDocking: hints['preserveDocking'] as String?,
    );
    final docking = _resolveDocking?.call();
    if (docking != null && hints['crop'] != false && laidOut.length >= 2) {
      connection.waypoints = laidOut;
      laidOut = docking.getCroppedWaypoints(
        connection,
        source: hints['source'] as DiagramElement? ?? connection.source,
        target: hints['target'] as DiagramElement? ?? connection.target,
      );
    }
    connection.waypoints = laidOut;
    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final oldWaypoints = context['oldWaypoints'] as List<DiagramPoint>;
    connection.waypoints = List<DiagramPoint>.of(oldWaypoints);
    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection];
  }
}

/// Explicitly replaces waypoints on a connection (`connection.updateWaypoints`).
final class UpdateWaypointsHandler extends CommandHandler {
  UpdateWaypointsHandler(this._elementRegistry);

  final ElementRegistry _elementRegistry;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final newWaypoints = context['newWaypoints'] as List<DiagramPoint>;
    context['oldWaypoints'] = List<DiagramPoint>.of(connection.waypoints);
    connection.waypoints = List<DiagramPoint>.of(newWaypoints);
    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final oldWaypoints = context['oldWaypoints'] as List<DiagramPoint>;
    connection.waypoints = List<DiagramPoint>.of(oldWaypoints);
    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[connection];
  }
}

/// Reconnects `source` and/or `target` of a connection and updates waypoints
/// (`connection.reconnect`).
final class ReconnectConnectionHandler extends CommandHandler {
  ReconnectConnectionHandler(this._elementRegistry, [this._modeling]);

  final ElementRegistry _elementRegistry;
  final Modeling? _modeling;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final newSource = context['newSource'] as DiagramElement?;
    final newTarget = context['newTarget'] as DiagramElement?;
    final dockingOrWaypoints =
        context['dockingOrWaypoints'] as List<DiagramPoint>?;

    final oldSource = connection.source;
    final oldTarget = connection.target;
    context['oldSource'] = oldSource;
    context['oldTarget'] = oldTarget;
    context['oldWaypoints'] = List<DiagramPoint>.of(connection.waypoints);

    final sourceChanged = newSource != null && !identical(newSource, oldSource);
    final targetChanged = newTarget != null && !identical(newTarget, oldTarget);
    context['_sourceChanged'] = sourceChanged;
    context['_targetChanged'] = targetChanged;

    if (newSource != null) {
      connection.source = newSource;
    }
    if (newTarget != null) {
      connection.target = newTarget;
    }
    if (dockingOrWaypoints != null && dockingOrWaypoints.length >= 2) {
      connection.waypoints = List<DiagramPoint>.of(dockingOrWaypoints);
    }

    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[
      connection,
      ?oldSource,
      ?oldTarget,
      ?newSource,
      ?newTarget,
    ];
  }

  @override
  void postExecute(CommandContext context) {
    final modeling = _modeling;
    if (modeling == null) return;
    final connection = context['connection'] as DiagramConnection;
    final dockingOrWaypoints =
        context['dockingOrWaypoints'] as List<DiagramPoint>?;
    if (dockingOrWaypoints != null && dockingOrWaypoints.length >= 2) {
      return;
    }

    final singleDocking =
        dockingOrWaypoints != null && dockingOrWaypoints.length == 1
            ? dockingOrWaypoints.first
            : null;
    final sourceChanged = context['_sourceChanged'] == true;
    final targetChanged = context['_targetChanged'] == true;

    final hints = <String, Object?>{};
    if (sourceChanged) {
      hints['connectionStart'] = singleDocking ?? connection.source?.mid;
    } else if (targetChanged) {
      hints['connectionEnd'] = singleDocking ?? connection.target?.mid;
    } else if (singleDocking != null) {
      hints['connectionEnd'] = singleDocking;
    } else {
      if (connection.source != null) {
        hints['connectionStart'] = connection.source!.mid;
      }
      if (connection.target != null) {
        hints['connectionEnd'] = connection.target!.mid;
      }
    }
    modeling.layoutConnection(connection, hints: hints);
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final connection = context['connection'] as DiagramConnection;
    final oldSource = context['oldSource'] as DiagramElement?;
    final oldTarget = context['oldTarget'] as DiagramElement?;
    final currentSource = connection.source;
    final currentTarget = connection.target;
    final oldWaypoints = context['oldWaypoints'] as List<DiagramPoint>;

    connection.source = oldSource;
    connection.target = oldTarget;
    connection.waypoints = List<DiagramPoint>.of(oldWaypoints);

    _elementRegistry.updateBounds(connection);
    return <DiagramElement>[
      connection,
      ?oldSource,
      ?oldTarget,
      ?currentSource,
      ?currentTarget,
    ];
  }
}
