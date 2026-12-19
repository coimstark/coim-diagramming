import '../model/workflow_model.dart';

final class WorkflowSvgExporter {
  const WorkflowSvgExporter();

  String export(WorkflowDocument doc, {bool dark = false}) {
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#E2E8F0' : '#0F172A';
    final sb = StringBuffer()
      ..writeln('<svg xmlns="http://www.w3.org/2000/svg" width="960" height="540">')
      ..writeln('<rect width="960" height="540" fill="$bg"/>');
    for (final n in doc.nodes) {
      sb.writeln('<rect x="${n.x}" y="${n.y}" width="${n.width}" height="${n.height}" rx="10" fill="#EFF6FF" stroke="#2563EB" stroke-width="1.5"/>');
      sb.writeln('<text x="${n.x + n.width / 2}" y="${n.y + 28}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12">${n.title}</text>');
    }
    sb.writeln('</svg>');
    return sb.toString();
  }
}
