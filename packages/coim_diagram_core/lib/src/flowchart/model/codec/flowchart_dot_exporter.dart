import '../model/flowchart_model.dart';

/// Graphviz DOT exporter for [FlowchartDocument], emitting `subgraph cluster_*`
/// blocks for swimlanes and groups.
final class FlowchartDotExporter {
  const FlowchartDotExporter();

  String export(FlowchartDocument doc) {
    final rankdir = doc.direction == FlowchartDirection.leftRight ? 'LR' : 'TB';
    final sb = StringBuffer()
      ..writeln('digraph "${_escape(doc.name)}" {')
      ..writeln('  rankdir=$rankdir;');

    final emittedNodes = <String>{};
    final emittedGroups = <String>{};

    void writeNode(FlowchartNode n, String indent) {
      final shape = switch (n.kind) {
        FlowchartNodeKind.terminator => 'ellipse',
        FlowchartNodeKind.decision => 'diamond',
        FlowchartNodeKind.database => 'cylinder',
        FlowchartNodeKind.io => 'parallelogram',
        FlowchartNodeKind.document || FlowchartNodeKind.multiDocument => 'note',
        FlowchartNodeKind.preparation => 'hexagon',
        FlowchartNodeKind.manualOperation => 'invtrapezium',
        FlowchartNodeKind.onPageConnector => 'circle',
        FlowchartNodeKind.offPageConnector => 'invhouse',
        FlowchartNodeKind.display => 'cds',
        _ => 'box',
      };
      final attrs = <String>[
        'label="${_escape(n.label)}"',
        'shape=$shape',
        if (n.fillHex != null && n.fillHex!.isNotEmpty) ...[
          'style=filled',
          'fillcolor="${_escape(n.fillHex!)}"',
        ],
        if (n.strokeHex != null && n.strokeHex!.isNotEmpty)
          'color="${_escape(n.strokeHex!)}"',
      ];
      sb.writeln('$indent${n.id} [${attrs.join(', ')}];');
      emittedNodes.add(n.id);
    }

    for (final lane in doc.swimlanes) {
      sb
        ..writeln('  subgraph cluster_${_safeClusterId(lane.id)} {')
        ..writeln('    label="${_escape(lane.name)}";')
        ..writeln('    style=filled;')
        ..writeln('    fillcolor="#F1F5F9";');

      // Nest groups whose member nodes all belong to this swimlane.
      for (final g in doc.groups) {
        if (emittedGroups.contains(g.id)) continue;
        final members = doc.nodes.where((n) => n.groupId == g.id).toList();
        if (members.isNotEmpty && members.every((n) => n.laneId == lane.id)) {
          sb
            ..writeln('    subgraph cluster_${_safeClusterId(g.id)} {')
            ..writeln('      label="${_escape(g.name)}";')
            ..writeln('      style=dashed;');
          for (final n in members) {
            if (!emittedNodes.contains(n.id)) writeNode(n, '      ');
          }
          sb.writeln('    }');
          emittedGroups.add(g.id);
        }
      }

      for (final n in doc.nodes) {
        if (n.laneId == lane.id && !emittedNodes.contains(n.id)) {
          writeNode(n, '    ');
        }
      }
      sb.writeln('  }');
    }

    for (final g in doc.groups) {
      if (emittedGroups.contains(g.id)) continue;
      sb
        ..writeln('  subgraph cluster_${_safeClusterId(g.id)} {')
        ..writeln('    label="${_escape(g.name)}";')
        ..writeln('    style=dashed;');
      for (final n in doc.nodes) {
        if (n.groupId == g.id && !emittedNodes.contains(n.id)) {
          writeNode(n, '    ');
        }
      }
      sb.writeln('  }');
      emittedGroups.add(g.id);
    }

    for (final n in doc.nodes) {
      if (!emittedNodes.contains(n.id)) {
        writeNode(n, '  ');
      }
    }

    for (final e in doc.edges) {
      final attrs = <String>[
        if (e.label.isNotEmpty) 'label="${_escape(e.label)}"',
        if (e.lineStyle == FlowchartEdgeStyle.dotted) 'style=dotted',
        if (e.lineStyle == FlowchartEdgeStyle.thick) 'penwidth=2.5',
      ];
      final suffix = attrs.isEmpty ? '' : ' [${attrs.join(', ')}]';
      sb.writeln('  ${e.sourceId} -> ${e.targetId}$suffix;');
    }

    sb.writeln('}');
    return sb.toString();
  }

  static String _escape(String raw) =>
      raw.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  static String _safeClusterId(String id) {
    final cleaned = id.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    return cleaned.isEmpty ? 'unnamed' : cleaned;
  }
}
