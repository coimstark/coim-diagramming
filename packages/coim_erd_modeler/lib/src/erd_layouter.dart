import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_erd_core/coim_erd_core.dart';

/// Column-anchored orthogonal Crow's Foot connection layouter supporting
/// horizontal, vertical/stacked, and self-referencing side loops.
class ErdLayouter extends BaseLayouter {
  ErdLayouter();

  @override
  List<DiagramPoint> layoutConnection(
    DiagramConnection connection, {
    DiagramElement? source,
    DiagramElement? target,
    DiagramPoint? connectionStart,
    DiagramPoint? connectionEnd,
    List<DiagramPoint>? waypoints,
    List<String> preferredLayouts = const <String>[],
    String? preserveDocking,
  }) {
    final src = source ?? connection.source;
    final tgt = target ?? connection.target;
    final bo = connection.businessObject;
    if (src is DiagramShape && tgt is DiagramShape && bo is ErdRelationship) {
      return ErdLayoutMetrics.computeRelationshipWaypoints(
        srcShape: src,
        tgtShape: tgt,
        rel: bo,
      );
    }
    return ManhattanLayouter().layoutConnection(
      connection,
      source: source,
      target: target,
      connectionStart: connectionStart,
      connectionEnd: connectionEnd,
      waypoints: waypoints,
      preferredLayouts: preferredLayouts,
      preserveDocking: preserveDocking,
    );
  }
}
