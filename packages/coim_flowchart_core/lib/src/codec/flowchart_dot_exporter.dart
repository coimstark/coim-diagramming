import '../model/flowchart_model.dart';

/// Graphviz DOT exporter for [FlowchartDocument].
final class FlowchartDotExporter {
  const FlowchartDotExporter();

  String export(FlowchartDocument doc) {
    final rankdir = doc.direction == FlowchartDirection.leftRight ? 'LR' : 'TB';
    final sb = StringBuffer()
      ..writeln('digraph "${doc.name.replaceAll('"', "'")}" {')
      ..writeln('  rankdir=$rankdir;');
    for (final n in doc.nodes) {
      final shape = switch (n.kind) {
        FlowchartNodeKind.terminator => 'ellipse',
        FlowchartNodeKind.decision => 'diamond',
        FlowchartNodeKind.database => 'cylinder',
        FlowchartNodeKind.io => 'parallelogram',
        FlowchartNodeKind.document => 'note',
        FlowchartNodeKind.preparation => 'hexagon',
        _ => 'box',
      };
      sb.writeln('  ${n.id} [label="${n.label.replaceAll('"', "'")}", shape=$shape];');
    }
    for (final e in doc.edges) {
      final lbl = e.label.isNotEmpty ? ' [label="${e.label.replaceAll('"', "'")}"]' : '';
      sb.writeln('  ${e.sourceId} -> ${e.targetId}$lbl;');
    }
    sb.writeln('}');
    return sb.toString();
  }
}
