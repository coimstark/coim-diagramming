import '../geometry/point.dart';
import '../geometry/rect.dart';
import '../model/diagram_element.dart';

/// Anchor and attacher delta helpers ported from `diagram-js`:
/// - `lib/features/modeling/cmd/helper/AnchorsHelper.js`
/// - `lib/features/attach-support/AttachSupport.js` (`getNewAttachShapeDelta`)

DiagramPoint _getStart(DiagramConnection connection) =>
    connection.waypoints.first.original ?? connection.waypoints.first;

DiagramPoint _getEnd(DiagramConnection connection) =>
    connection.waypoints.last.original ?? connection.waypoints.last;

/// Returns the updated source anchor when [source] is moved by [delta].
DiagramPoint getMovedSourceAnchor(
  DiagramConnection connection,
  DiagramShape source,
  DiagramPoint delta,
) {
  if (connection.waypoints.isEmpty) {
    return source.mid;
  }
  return _getStart(connection).translate(delta.x, delta.y);
}

/// Returns the updated target anchor when [target] is moved by [delta].
DiagramPoint getMovedTargetAnchor(
  DiagramConnection connection,
  DiagramShape target,
  DiagramPoint delta,
) {
  if (connection.waypoints.isEmpty) {
    return target.mid;
  }
  return _getEnd(connection).translate(delta.x, delta.y);
}

/// Proportionally updates a connection anchor when a shape is resized from
/// [oldBounds] to [newBounds].
DiagramPoint _getResizedAnchor(
  DiagramPoint anchor,
  DiagramRect oldBounds,
  DiagramRect newBounds,
) {
  final oldW = oldBounds.width > 0 ? oldBounds.width : 1.0;
  final oldH = oldBounds.height > 0 ? oldBounds.height : 1.0;
  final relX = (anchor.x - oldBounds.x) / oldW;
  final relY = (anchor.y - oldBounds.y) / oldH;
  return DiagramPoint(
    newBounds.x + relX * newBounds.width,
    newBounds.y + relY * newBounds.height,
  ).round();
}

/// Returns the updated source anchor after [source] resized from [oldBounds].
DiagramPoint getResizedSourceAnchor(
  DiagramConnection connection,
  DiagramShape source,
  DiagramRect oldBounds,
) {
  if (connection.waypoints.isEmpty) {
    return source.mid;
  }
  return _getResizedAnchor(_getStart(connection), oldBounds, source.bounds);
}

/// Returns the updated target anchor after [target] resized from [oldBounds].
DiagramPoint getResizedTargetAnchor(
  DiagramConnection connection,
  DiagramShape target,
  DiagramRect oldBounds,
) {
  if (connection.waypoints.isEmpty) {
    return target.mid;
  }
  return _getResizedAnchor(_getEnd(connection), oldBounds, target.bounds);
}

/// Computes the movement delta required to keep an attached [attacher] (such as
/// a BPMN boundary event) pinned to the perimeter of its host when the host
/// changes bounds from [oldHostBounds] to [newHostBounds].
DiagramPoint getNewAttachShapeDelta(
  DiagramShape attacher,
  DiagramRect oldHostBounds,
  DiagramRect newHostBounds,
) {
  final center = attacher.mid;
  if (oldHostBounds.width <= 0 || oldHostBounds.height <= 0) {
    return DiagramPoint.zero;
  }

  final clampedX = center.x.clamp(oldHostBounds.left, oldHostBounds.right);
  final clampedY = center.y.clamp(oldHostBounds.top, oldHostBounds.bottom);

  final distLeft = (clampedX - oldHostBounds.left).abs();
  final distRight = (oldHostBounds.right - clampedX).abs();
  final distTop = (clampedY - oldHostBounds.top).abs();
  final distBottom = (oldHostBounds.bottom - clampedY).abs();

  var newCenterX = center.x;
  var newCenterY = center.y;

  final minH = distLeft < distRight ? distLeft : distRight;
  final minV = distTop < distBottom ? distTop : distBottom;

  if (minH <= minV) {
    newCenterX =
        distLeft <= distRight ? newHostBounds.left : newHostBounds.right;
    final ratioY = (center.y - oldHostBounds.top) / oldHostBounds.height;
    newCenterY = newHostBounds.top + ratioY * newHostBounds.height;
  } else {
    newCenterY =
        distTop <= distBottom ? newHostBounds.top : newHostBounds.bottom;
    final ratioX = (center.x - oldHostBounds.left) / oldHostBounds.width;
    newCenterX = newHostBounds.left + ratioX * newHostBounds.width;
  }

  return DiagramPoint(newCenterX - center.x, newCenterY - center.y).round();
}
