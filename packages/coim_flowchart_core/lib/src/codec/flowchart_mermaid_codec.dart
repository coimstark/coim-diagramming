import '../model/flowchart_model.dart';

/// Practical Mermaid `flowchart TD`/`LR` import/export codec.
final class FlowchartMermaidCodec {
  const FlowchartMermaidCodec();

  String encode(FlowchartDocument doc) {
    final dir = doc.direction == FlowchartDirection.leftRight ? 'LR' : 'TD';
    final sb = StringBuffer()..writeln('flowchart $dir');
    for (final n in doc.nodes) {
      final lbl = n.label.replaceAll('"', "'");
      final shape = switch (n.kind) {
        FlowchartNodeKind.terminator => '(["$lbl"])',
        FlowchartNodeKind.decision => '{"$lbl"}',
        FlowchartNodeKind.subprocess => '[["$lbl"]]',
        FlowchartNodeKind.database => '[("$lbl")]',
        FlowchartNodeKind.io => '[/"$lbl"/]',
        FlowchartNodeKind.onPageConnector => '(("$lbl"))',
        FlowchartNodeKind.preparation => '{{"$lbl"}}',
        _ => '["$lbl"]',
      };
      sb.writeln('  ${n.id}$shape');
    }
    for (final e in doc.edges) {
      final lbl = e.label.isNotEmpty ? e.label : (e.condition ?? '');
      if (lbl.isNotEmpty) {
        sb.writeln('  ${e.sourceId} -->|$lbl| ${e.targetId}');
      } else {
        sb.writeln('  ${e.sourceId} --> ${e.targetId}');
      }
    }
    return sb.toString();
  }

  FlowchartDocument decode(String mermaid, {String name = 'Imported Flowchart'}) {
    final lines = mermaid.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    var dir = FlowchartDirection.topDown;
    final nodes = <String, FlowchartNode>{};
    final edges = <FlowchartEdge>[];
    final edgeRe = RegExp(r'^([A-Za-z0-9_]+)\s*-->\s*(?:\|([^|]+)\|\s*)?([A-Za-z0-9_]+)$');
    final nodeRe = RegExp(r'^([A-Za-z0-9_]+)\s*(\(\[|\[\(|\[\[|\{\{|\(\(|\[\||\[/|\{|\[|\()(.*?)(?:\]\)|\)\]|\]\]|\}\}|\)\)|/\]|\}|\]|\))$');

    for (final line in lines) {
      if (line.startsWith('flowchart ') || line.startsWith('graph ')) {
        if (line.contains('LR') || line.contains('RL')) dir = FlowchartDirection.leftRight;
        continue;
      }
      if (line.startsWith('%%')) continue;
      final em = edgeRe.firstMatch(line);
      if (em != null) {
        final s = em.group(1)!;
        final lbl = (em.group(2) ?? '').trim();
        final t = em.group(3)!;
        nodes.putIfAbsent(s, () => FlowchartNode(id: s, label: s, kind: FlowchartNodeKind.process));
        nodes.putIfAbsent(t, () => FlowchartNode(id: t, label: t, kind: FlowchartNodeKind.process));
        edges.add(FlowchartEdge(id: 'e_${edges.length + 1}', sourceId: s, targetId: t, label: lbl));
        continue;
      }
      final nm = nodeRe.firstMatch(line);
      if (nm != null) {
        final id = nm.group(1)!;
        final open = nm.group(2)!;
        final rawLbl = nm.group(3)!.replaceAll('"', '').trim();
        final kind = switch (open) {
          '([' => FlowchartNodeKind.terminator,
          '{' => FlowchartNodeKind.decision,
          '[[' => FlowchartNodeKind.subprocess,
          '[(' => FlowchartNodeKind.database,
          '[/' => FlowchartNodeKind.io,
          '((' => FlowchartNodeKind.onPageConnector,
          '{{' => FlowchartNodeKind.preparation,
          _ => FlowchartNodeKind.process,
        };
        nodes[id] = FlowchartNode(id: id, label: rawLbl.isEmpty ? id : rawLbl, kind: kind);
      }
    }

    final list = nodes.values.toList();
    for (var i = 0; i < list.length; i++) {
      if (dir == FlowchartDirection.leftRight) {
        list[i].x = 60 + i * 210;
        list[i].y = 120;
      } else {
        list[i].x = 180;
        list[i].y = 60 + i * 116;
      }
    }

    return FlowchartDocument(id: 'fc_mermaid', name: name, direction: dir, nodes: list, edges: edges);
  }
}
