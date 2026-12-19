import '../model/flowchart_model.dart';

final class FlowchartSvgExporter {
  const FlowchartSvgExporter();

  String export(FlowchartDocument doc, {bool dark = false}) {
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#E2E8F0' : '#0F172A';
    final fill = dark ? '#1E293B' : '#F8FAFC';
    final sb = StringBuffer()
      ..writeln('<svg xmlns="http://www.w3.org/2000/svg" width="900" height="600">')
      ..writeln('<rect width="900" height="600" fill="$bg"/>');
    for (final n in doc.nodes) {
      if (n.kind == FlowchartNodeKind.decision) {
        final cx = n.x + n.width / 2;
        final cy = n.y + n.height / 2;
        sb.writeln('<polygon points="$cx,${n.y} ${n.x + n.width},$cy $cx,${n.y + n.height} ${n.x},$cy" fill="$fill" stroke="$fg" stroke-width="1.4"/>');
      } else {
        final rx = n.kind == FlowchartNodeKind.terminator ? n.height / 2 : 6.0;
        sb.writeln('<rect x="${n.x}" y="${n.y}" width="${n.width}" height="${n.height}" rx="$rx" fill="$fill" stroke="$fg" stroke-width="1.4"/>');
      }
      sb.writeln('<text x="${n.x + n.width / 2}" y="${n.y + n.height / 2 + 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12">${n.label}</text>');
    }
    sb.writeln('</svg>');
    return sb.toString();
  }
}
