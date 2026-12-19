import 'package:coim_uml_core/coim_uml_core.dart';

/// Specialized automatic layout respecting sequence timelines, timing lanes,
/// and grid placement for structural/behavioral UML diagrams.
final class UmlAutoLayout {
  const UmlAutoLayout();

  void layout(UmlModel model, UmlDiagram diagram) {
    if (diagram.kind == UmlDiagramKind.sequenceDiagram) {
      var x = 80.0;
      for (final n in diagram.nodes) {
        final el = model.elementById(n.elementId);
        if (el?.kind == UmlElementKind.lifeline) {
          n
            ..x = x
            ..y = 48
            ..width = 128
            ..height = 360;
          x += 200;
        }
      }
      var y = 128.0;
      for (final e in diagram.edges) {
        e.messageY = y;
        y += 52;
      }
      return;
    }
    if (diagram.kind == UmlDiagramKind.timingDiagram) {
      var y = 48.0;
      for (final n in diagram.nodes) {
        final el = model.elementById(n.elementId);
        if (el?.kind == UmlElementKind.timingTimeline) {
          n
            ..x = 48
            ..y = y
            ..width = 640
            ..height = 128;
          y += 156;
        }
      }
      return;
    }
    // Clean grid layout for remaining 12 diagram kinds.
    const cols = 3;
    for (var i = 0; i < diagram.nodes.length; i++) {
      final n = diagram.nodes[i];
      n
        ..x = 64.0 + (i % cols) * 248.0
        ..y = 64.0 + (i ~/ cols) * 168.0;
    }
  }
}
