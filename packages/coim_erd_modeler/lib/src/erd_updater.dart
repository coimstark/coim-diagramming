import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_core/coim_erd_core.dart';

/// Synchronizes [ErdSchemaDocument] geometry & waypoints whenever graph shapes
/// or connections move, resize, or change via `CommandStack`.
class ErdUpdater {
  ErdUpdater({
    required this._eventBus,
    required this._elementRegistry,
    required this.getDocument,
  }) {
    _eventBus.onMany(
      const <String>[
        'commandStack.shape.move.executed',
        'commandStack.shape.move.reverted',
        'commandStack.shape.resize.executed',
        'commandStack.shape.resize.reverted',
        'commandStack.elements.move.executed',
        'commandStack.elements.move.reverted',
      ],
      (event) {
        final doc = getDocument();
        if (doc == null) return null;
        final ctx = event['context'] as Map<String, Object?>? ?? const {};
        final shape = ctx['shape'];
        final shapes = ctx['shapes'];
        if (shape is DiagramShape) {
          _syncShapeAndEdges(shape, doc);
        }
        if (shapes is Iterable<DiagramElement>) {
          for (final el in shapes) {
            if (el is DiagramShape) _syncShapeAndEdges(el, doc);
          }
        }
        return null;
      },
      priority: 1500,
    );

    _eventBus.onMany(
      const <String>[
        'commandStack.connection.updateWaypoints.executed',
        'commandStack.connection.updateWaypoints.reverted',
      ],
      (event) {
        final ctx = event['context'] as Map<String, Object?>? ?? const {};
        final conn = ctx['connection'];
        if (conn is DiagramConnection &&
            conn.businessObject is ErdRelationship) {
          final rel = conn.businessObject! as ErdRelationship;
          rel.waypoints
            ..clear()
            ..addAll(conn.waypoints.map((p) => (x: p.x, y: p.y)));
        }
        return null;
      },
      priority: 1500,
    );
  }

  final EventBus _eventBus;
  final ElementRegistry _elementRegistry;
  final ErdSchemaDocument? Function() getDocument;

  void _syncShapeAndEdges(DiagramShape shape, ErdSchemaDocument doc) {
    final bo = shape.businessObject;
    if (bo is ErdTable) {
      bo
        ..x = shape.x
        ..y = shape.y
        ..width = shape.width < ErdLayoutMetrics.minTableWidth
            ? ErdLayoutMetrics.minTableWidth
            : shape.width;
      relayoutTableConnections(shape, doc);
    } else if (bo is ErdNote) {
      bo
        ..x = shape.x
        ..y = shape.y
        ..width = shape.width
        ..height = shape.height;
    } else if (bo is ErdGroup) {
      bo
        ..x = shape.x
        ..y = shape.y
        ..width = shape.width
        ..height = shape.height;
    }
  }

  /// Recomputes column-anchored Crow's Foot waypoints for all connections
  /// attached to [tableShape].
  void relayoutTableConnections(
    DiagramShape tableShape,
    ErdSchemaDocument doc,
  ) {
    final affected = <DiagramConnection>{
      ...tableShape.incoming,
      ...tableShape.outgoing,
    };
    for (final conn in affected) {
      final src = conn.source;
      final tgt = conn.target;
      final bo = conn.businessObject;
      if (src is DiagramShape && tgt is DiagramShape && bo is ErdRelationship) {
        final pts = ErdLayoutMetrics.computeRelationshipWaypoints(
          srcShape: src,
          tgtShape: tgt,
          rel: bo,
        );
        conn.waypoints = pts;
        bo.waypoints
          ..clear()
          ..addAll(pts.map((p) => (x: p.x, y: p.y)));
        _elementRegistry.updateBounds(conn);
      }
    }
  }
}
