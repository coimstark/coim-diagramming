import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/workflow_model.dart';

/// Resolved hit descriptor returned by [WorkflowPortGeometry.hitTestPort].
final class WorkflowPortHit {
  const WorkflowPortHit({
    required this.nodeId,
    required this.portId,
    required this.port,
    required this.center,
    required this.distance,
  });

  final String nodeId;
  final String portId;
  final WorkflowPortDefinition port;
  final DiagramPoint center;
  final double distance;
}

/// Shared pure-Dart port coordinate math so scene building, canvas rendering,
/// SVG export, and pointer hit-testing agree to the exact pixel.
final class WorkflowPortGeometry {
  const WorkflowPortGeometry._();

  static const double headerHeight = 26.0;
  static const double firstPortOffsetY = 38.0;
  static const double portSpacingY = 18.0;
  static const double portRadius = 5.0;

  /// Stable lookup key combining a node ID and port ID.
  static String portKey(String nodeId, String portId) => '$nodeId::$portId';

  /// Returns the port center offset relative to `(node.x, node.y)`, or `null`
  /// if [def] is `null` or does not declare [portId].
  static DiagramPoint? portOffset(
    WorkflowNode node,
    WorkflowNodeDefinition? def,
    String portId,
  ) {
    if (def == null) return null;
    final ins = def.inputPorts;
    for (var i = 0; i < ins.length; i++) {
      if (ins[i].id == portId) {
        return DiagramPoint(0, firstPortOffsetY + i * portSpacingY);
      }
    }
    final outs = def.outputPorts;
    for (var i = 0; i < outs.length; i++) {
      if (outs[i].id == portId) {
        return DiagramPoint(node.width, firstPortOffsetY + i * portSpacingY);
      }
    }
    return null;
  }

  /// Returns the port center in diagram world coordinates, or `null` if [def]
  /// is `null` or does not declare [portId].
  static DiagramPoint? portCenter(
    WorkflowNode node,
    WorkflowNodeDefinition? def,
    String portId,
  ) {
    final offset = portOffset(node, def, portId);
    if (offset == null) return null;
    return DiagramPoint(node.x + offset.x, node.y + offset.y);
  }

  /// Returns the nearest port on [nodeId] within [hitRadius] diagram units of
  /// `(diagramX, diagramY)`, or `null` if none matches.
  static WorkflowPortHit? hitTestPort(
    WorkflowDocument doc,
    WorkflowNodeCatalog catalog,
    String nodeId,
    double diagramX,
    double diagramY, {
    double hitRadius = 12.0,
  }) {
    final node = doc.nodeById(nodeId);
    if (node == null) return null;
    final def = catalog.get(node.definitionId);
    if (def == null) return null;

    WorkflowPortHit? best;
    for (final port in def.ports) {
      final center = portCenter(node, def, port.id);
      if (center == null) continue;
      final dx = diagramX - center.x;
      final dy = diagramY - center.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      if (dist <= hitRadius && (best == null || dist < best.distance)) {
        best = WorkflowPortHit(
          nodeId: node.id,
          portId: port.id,
          port: port,
          center: center,
          distance: dist,
        );
      }
    }
    return best;
  }

  /// Returns the nearest port on any node in [doc] within [hitRadius] diagram
  /// units of `(diagramX, diagramY)`, or `null` if none matches.
  static WorkflowPortHit? hitTestAnyPort(
    WorkflowDocument doc,
    WorkflowNodeCatalog catalog,
    double diagramX,
    double diagramY, {
    double hitRadius = 12.0,
  }) {
    WorkflowPortHit? best;
    for (final node in doc.nodes) {
      final hit = hitTestPort(
        doc,
        catalog,
        node.id,
        diagramX,
        diagramY,
        hitRadius: best == null ? hitRadius : best.distance,
      );
      if (hit != null && (best == null || hit.distance < best.distance)) {
        best = hit;
      }
    }
    return best;
  }
}
