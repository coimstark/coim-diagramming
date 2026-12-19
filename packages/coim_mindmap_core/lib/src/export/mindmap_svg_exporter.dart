import '../layout/mindmap_layout_engine.dart';
import '../model/mindmap_model.dart';

final class MindMapSvgExporter {
  const MindMapSvgExporter();

  String export(MindMapDocument doc, {bool dark = false}) {
    const MindMapLayoutEngine().layout(doc);
    final bg = dark ? '#0F172A' : '#FFFFFF';
    final fg = dark ? '#E2E8F0' : '#0F172A';
    final sb = StringBuffer()
      ..writeln('<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="800" viewBox="-550 -350 1100 700">')
      ..writeln('<rect x="-550" y="-350" width="1100" height="700" fill="$bg"/>');
    void walk(MindMapTopic t) {
      sb.writeln('<rect x="${t.layoutX}" y="${t.layoutY}" width="${t.layoutWidth}" height="${t.layoutHeight}" rx="18" fill="#EFF6FF" stroke="#2563EB" stroke-width="1.4"/>');
      sb.writeln('<text x="${t.layoutX + t.layoutWidth / 2}" y="${t.layoutY + t.layoutHeight / 2 + 4}" text-anchor="middle" fill="$fg" font-family="sans-serif" font-size="12">${t.title}</text>');
      if (!t.collapsed) {
        for (final c in t.children) {
          walk(c);
        }
      }
    }
    walk(doc.root);
    sb.writeln('</svg>');
    return sb.toString();
  }
}
