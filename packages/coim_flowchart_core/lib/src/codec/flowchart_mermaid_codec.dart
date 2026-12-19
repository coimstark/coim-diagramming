import 'dart:collection';
import 'dart:math' as math;

import '../model/flowchart_model.dart';

/// Practical Mermaid `flowchart TD`/`LR` import/export codec supporting inline
/// node definitions, chained edges, dotted/thick arrows, `subgraph ... end`
/// groups, and deterministic layered auto-layout on decode.
final class FlowchartMermaidCodec {
  const FlowchartMermaidCodec();

  String encode(FlowchartDocument doc) {
    final dir = doc.direction == FlowchartDirection.leftRight ? 'LR' : 'TD';
    final sb = StringBuffer()..writeln('flowchart $dir');
    final emittedNodes = <String>{};

    void writeNode(FlowchartNode n, String indent) {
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
      sb.writeln('$indent${n.id}$shape');
      emittedNodes.add(n.id);
    }

    for (final g in doc.groups) {
      final members = doc.nodes.where((n) => n.groupId == g.id).toList();
      final safeName = g.name.replaceAll('"', "'");
      sb.writeln('  subgraph ${g.id} ["$safeName"]');
      for (final n in members) {
        writeNode(n, '    ');
      }
      sb.writeln('  end');
    }

    for (final n in doc.nodes) {
      if (!emittedNodes.contains(n.id)) {
        writeNode(n, '  ');
      }
    }

    for (final e in doc.edges) {
      final lbl = e.label.isNotEmpty ? e.label : (e.condition ?? '');
      final arrow = switch (e.lineStyle) {
        FlowchartEdgeStyle.dotted => '-.->',
        FlowchartEdgeStyle.thick => '==>',
        FlowchartEdgeStyle.solid => '-->',
      };
      if (lbl.isNotEmpty) {
        sb.writeln('  ${e.sourceId} $arrow|$lbl| ${e.targetId}');
      } else {
        sb.writeln('  ${e.sourceId} $arrow ${e.targetId}');
      }
    }
    return sb.toString();
  }

  FlowchartDocument decode(String mermaid, {String name = 'Imported Flowchart'}) {
    final rawLines = mermaid.split('\n');
    var dir = FlowchartDirection.topDown;
    final nodes = <String, FlowchartNode>{};
    final groups = <FlowchartGroup>[];
    final groupStack = <String>[];
    final edges = <FlowchartEdge>[];
    var autoGroupSeq = 0;

    for (var raw in rawLines) {
      var line = raw.trim();
      if (line.isEmpty || line.startsWith('%%')) continue;
      if (line.endsWith(';')) {
        line = line.substring(0, line.length - 1).trim();
      }
      if (line.isEmpty) continue;

      final lower = line.toLowerCase();
      if (lower.startsWith('flowchart ') || lower.startsWith('graph ')) {
        final upper = line.toUpperCase();
        if (upper.contains('LR') || upper.contains('RL')) {
          dir = FlowchartDirection.leftRight;
        } else {
          dir = FlowchartDirection.topDown;
        }
        continue;
      }
      if (lower.startsWith('style ') ||
          lower.startsWith('classdef ') ||
          lower.startsWith('class ') ||
          lower.startsWith('click ') ||
          lower.startsWith('linkstyle ') ||
          lower.startsWith('direction ')) {
        continue;
      }

      if (lower == 'end') {
        if (groupStack.isNotEmpty) groupStack.removeLast();
        continue;
      }

      if (lower.startsWith('subgraph ') || lower == 'subgraph') {
        final rest = line.length > 8 ? line.substring(8).trim() : '';
        final parsed = _parseSubgraphHeader(rest, ++autoGroupSeq);
        if (!groups.any((g) => g.id == parsed.id)) {
          groups.add(FlowchartGroup(id: parsed.id, name: parsed.name));
        }
        groupStack.add(parsed.id);
        continue;
      }

      final activeGroupId = groupStack.isEmpty ? null : groupStack.last;
      _parseStatement(
        line: line,
        nodes: nodes,
        edges: edges,
        activeGroupId: activeGroupId,
      );
    }

    final list = nodes.values.toList();
    _applyDeterministicLayeredLayout(list, edges, dir);
    _fitGroupBounds(groups, list);

    return FlowchartDocument(
      id: 'fc_mermaid',
      name: name,
      direction: dir,
      groups: groups,
      nodes: list,
      edges: edges,
    );
  }

  static ({String id, String name}) _parseSubgraphHeader(String rest, int seq) {
    if (rest.isEmpty) {
      return (id: 'group_$seq', name: 'Group $seq');
    }
    final bracketRe = RegExp(r'^([A-Za-z0-9_-]+)\s*\[\s*(.+?)\s*\]$');
    final bm = bracketRe.firstMatch(rest);
    if (bm != null) {
      final id = bm.group(1)!;
      final label = _unquote(bm.group(2)!.trim());
      return (id: id, name: label.isEmpty ? id : label);
    }
    final quoted = _unquote(rest);
    final sanitized = quoted
        .replaceAll(RegExp(r'[^A-Za-z0-9_]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final id = sanitized.isEmpty ? 'group_$seq' : sanitized;
    return (id: id, name: quoted.isEmpty ? id : quoted);
  }

  static void _parseStatement({
    required String line,
    required Map<String, FlowchartNode> nodes,
    required List<FlowchartEdge> edges,
    required String? activeGroupId,
  }) {
    var pos = 0;
    final first = _readNodeToken(line, pos);
    if (first == null) return;
    _upsertNode(nodes, first, activeGroupId);
    pos = first.nextIndex;

    var prevId = first.id;
    while (pos < line.length) {
      pos = _skipWhitespace(line, pos);
      if (pos >= line.length) break;
      final arrow = _readArrowToken(line, pos);
      if (arrow == null) break;
      pos = _skipWhitespace(line, arrow.nextIndex);
      final next = _readNodeToken(line, pos);
      if (next == null) break;
      _upsertNode(nodes, next, activeGroupId);
      edges.add(
        FlowchartEdge(
          id: 'e_${edges.length + 1}',
          sourceId: prevId,
          targetId: next.id,
          label: arrow.label,
          lineStyle: arrow.lineStyle,
        ),
      );
      prevId = next.id;
      pos = next.nextIndex;
    }
  }

  static void _upsertNode(
    Map<String, FlowchartNode> nodes,
    _ParsedNode tok,
    String? activeGroupId,
  ) {
    final existing = nodes[tok.id];
    if (existing == null) {
      nodes[tok.id] = FlowchartNode(
        id: tok.id,
        label: tok.label ?? tok.id,
        kind: tok.kind ?? FlowchartNodeKind.process,
        groupId: activeGroupId,
        width: tok.kind == FlowchartNodeKind.decision ? 136 : 148,
        height: tok.kind == FlowchartNodeKind.decision ? 88 : 64,
      );
      return;
    }
    if (tok.hasDefinition) {
      if (tok.label != null && tok.label!.isNotEmpty) {
        existing.label = tok.label!;
      }
      if (tok.kind != null) {
        existing.kind = tok.kind!;
        if (tok.kind == FlowchartNodeKind.decision) {
          existing
            ..width = 136
            ..height = 88;
        }
      }
    }
    if (existing.groupId == null && activeGroupId != null) {
      existing.groupId = activeGroupId;
    }
  }

  static int _skipWhitespace(String s, int pos) {
    while (pos < s.length && (s[pos] == ' ' || s[pos] == '\t')) {
      pos++;
    }
    return pos;
  }

  static _ParsedNode? _readNodeToken(String line, int start) {
    var pos = _skipWhitespace(line, start);
    if (pos >= line.length) return null;

    final idStart = pos;
    while (pos < line.length) {
      final ch = line[pos];
      final isIdChar =
          (ch.codeUnitAt(0) >= 65 && ch.codeUnitAt(0) <= 90) ||
          (ch.codeUnitAt(0) >= 97 && ch.codeUnitAt(0) <= 122) ||
          (ch.codeUnitAt(0) >= 48 && ch.codeUnitAt(0) <= 57) ||
          ch == '_';
      if (isIdChar) {
        pos++;
        continue;
      }
      // Allow hyphen inside node IDs only if it does not begin an arrow.
      if (ch == '-' &&
          pos > idStart &&
          pos + 1 < line.length &&
          line[pos + 1] != '-' &&
          line[pos + 1] != '.' &&
          line[pos + 1] != '>') {
        pos++;
        continue;
      }
      break;
    }
    if (pos == idStart) return null;
    final id = line.substring(idStart, pos);

    pos = _skipWhitespace(line, pos);
    if (pos >= line.length) {
      return _ParsedNode(id: id, nextIndex: pos, hasDefinition: false);
    }

    const openers = <({String open, String close, FlowchartNodeKind kind})>[
      (open: '([', close: '])', kind: FlowchartNodeKind.terminator),
      (open: '[(', close: ')]', kind: FlowchartNodeKind.database),
      (open: '[[', close: ']]', kind: FlowchartNodeKind.subprocess),
      (open: '{{', close: '}}', kind: FlowchartNodeKind.preparation),
      (open: '((', close: '))', kind: FlowchartNodeKind.onPageConnector),
      (open: '[/', close: '/]', kind: FlowchartNodeKind.io),
      (open: r'[\', close: r'\]', kind: FlowchartNodeKind.io),
      (open: '[/', close: r'\]', kind: FlowchartNodeKind.manualOperation),
      (open: r'[\', close: '/]', kind: FlowchartNodeKind.manualOperation),
      (open: '{', close: '}', kind: FlowchartNodeKind.decision),
      (open: '[', close: ']', kind: FlowchartNodeKind.process),
      (open: '(', close: ')', kind: FlowchartNodeKind.process),
      (open: '>', close: ']', kind: FlowchartNodeKind.display),
    ];

    for (final spec in openers) {
      if (!line.startsWith(spec.open, pos)) continue;
      final contentStart = pos + spec.open.length;
      final endIdx = _findClosingDelimiter(line, contentStart, spec.close);
      if (endIdx < 0) continue;
      final rawLabel = line.substring(contentStart, endIdx).trim();
      final label = _unquote(rawLabel);
      return _ParsedNode(
        id: id,
        label: label.isEmpty ? id : label,
        kind: spec.kind,
        nextIndex: endIdx + spec.close.length,
        hasDefinition: true,
      );
    }

    return _ParsedNode(id: id, nextIndex: pos, hasDefinition: false);
  }

  static int _findClosingDelimiter(String line, int start, String close) {
    var inQuotes = false;
    for (var i = start; i <= line.length - close.length; i++) {
      final ch = line[i];
      if (ch == '"' && (i == 0 || line[i - 1] != r'\')) {
        inQuotes = !inQuotes;
        continue;
      }
      if (!inQuotes && line.startsWith(close, i)) {
        return i;
      }
    }
    return -1;
  }

  static _ParsedArrow? _readArrowToken(String line, int start) {
    var pos = _skipWhitespace(line, start);
    if (pos >= line.length) return null;

    // 1. Dotted inline label: -. label .-> or -. label .-
    if (line.startsWith('-.', pos) && !line.startsWith('-.->', pos)) {
      final endArrow = line.indexOf('.->', pos + 2);
      if (endArrow >= 0) {
        final lbl = _unquote(line.substring(pos + 2, endArrow).trim());
        return _ParsedArrow(
          lineStyle: FlowchartEdgeStyle.dotted,
          label: lbl,
          nextIndex: endArrow + 3,
        );
      }
    }
    // 2. Thick inline label: == label ==>
    if (line.startsWith('==', pos) && !line.startsWith('==>', pos)) {
      final endArrow = line.indexOf('==>', pos + 2);
      if (endArrow >= 0) {
        final lbl = _unquote(line.substring(pos + 2, endArrow).trim());
        return _ParsedArrow(
          lineStyle: FlowchartEdgeStyle.thick,
          label: lbl,
          nextIndex: endArrow + 3,
        );
      }
    }
    // 3. Solid inline label: -- label --> or -- label ---
    if (line.startsWith('--', pos) &&
        !line.startsWith('-->', pos) &&
        !line.startsWith('---', pos)) {
      final endArrow = line.indexOf('-->', pos + 2);
      if (endArrow >= 0) {
        final lbl = _unquote(line.substring(pos + 2, endArrow).trim());
        return _ParsedArrow(
          lineStyle: FlowchartEdgeStyle.solid,
          label: lbl,
          nextIndex: endArrow + 3,
        );
      }
      final endLine = line.indexOf('---', pos + 2);
      if (endLine >= 0) {
        final lbl = _unquote(line.substring(pos + 2, endLine).trim());
        return _ParsedArrow(
          lineStyle: FlowchartEdgeStyle.solid,
          label: lbl,
          nextIndex: endLine + 3,
        );
      }
    }

    // 4. Standard arrow prefixes optionally followed by |label|
    final match = RegExp(
      r'^(-+\.+-*>|-\.->|=+>|-{2,}>|-{3,}|={3,})',
    ).firstMatch(line.substring(pos));
    if (match == null) return null;
    final token = match.group(1)!;
    pos += token.length;
    final style = token.contains('.')
        ? FlowchartEdgeStyle.dotted
        : token.startsWith('=')
        ? FlowchartEdgeStyle.thick
        : FlowchartEdgeStyle.solid;

    pos = _skipWhitespace(line, pos);
    var label = '';
    if (pos < line.length && line[pos] == '|') {
      final closePipe = line.indexOf('|', pos + 1);
      if (closePipe > pos) {
        label = _unquote(line.substring(pos + 1, closePipe).trim());
        pos = closePipe + 1;
      }
    }

    return _ParsedArrow(lineStyle: style, label: label, nextIndex: pos);
  }

  static String _unquote(String value) {
    final trimmed = value.trim();
    if (trimmed.length >= 2 &&
        trimmed.startsWith('"') &&
        trimmed.endsWith('"')) {
      return trimmed.substring(1, trimmed.length - 1).replaceAll(r'\"', '"');
    }
    return trimmed;
  }

  static void _applyDeterministicLayeredLayout(
    List<FlowchartNode> nodes,
    List<FlowchartEdge> edges,
    FlowchartDirection dir,
  ) {
    if (nodes.isEmpty) return;
    final inDeg = <String, int>{for (final n in nodes) n.id: 0};
    final out = <String, List<String>>{for (final n in nodes) n.id: <String>[]};
    for (final e in edges) {
      if (out.containsKey(e.sourceId) &&
          inDeg.containsKey(e.targetId) &&
          e.sourceId != e.targetId) {
        out[e.sourceId]!.add(e.targetId);
        inDeg[e.targetId] = (inDeg[e.targetId] ?? 0) + 1;
      }
    }

    final layer = <String, int>{for (final n in nodes) n.id: 0};
    final q = Queue<String>.from(
      nodes.where((n) => (inDeg[n.id] ?? 0) == 0).map((n) => n.id),
    );
    final processed = <String>{};
    while (q.isNotEmpty) {
      final u = q.removeFirst();
      if (!processed.add(u)) continue;
      for (final v in out[u] ?? const <String>[]) {
        layer[v] = math.max(layer[v] ?? 0, (layer[u] ?? 0) + 1);
        final nextIn = (inDeg[v] ?? 1) - 1;
        inDeg[v] = nextIn;
        if (nextIn <= 0) q.add(v);
      }
    }

    // Handle cycles deterministically: place unprocessed nodes after their
    // already-assigned predecessors in discovery order.
    if (processed.length < nodes.length) {
      for (final n in nodes) {
        if (processed.contains(n.id)) continue;
        var best = layer[n.id] ?? 0;
        for (final e in edges) {
          if (e.targetId == n.id && processed.contains(e.sourceId)) {
            best = math.max(best, (layer[e.sourceId] ?? 0) + 1);
          }
        }
        layer[n.id] = best;
        processed.add(n.id);
      }
    }

    final byLayer = SplayTreeMap<int, List<FlowchartNode>>();
    for (final n in nodes) {
      byLayer.putIfAbsent(layer[n.id] ?? 0, () => <FlowchartNode>[]).add(n);
    }

    final maxCount = byLayer.values.fold<int>(
      1,
      (acc, list) => math.max(acc, list.length),
    );
    final lr = dir == FlowchartDirection.leftRight;
    const hStep = 212.0;
    const vStep = 128.0;
    const padX = 64.0;
    const padY = 64.0;

    for (final entry in byLayer.entries) {
      final l = entry.key;
      final group = entry.value;
      final crossOffset = ((maxCount - group.length) * (lr ? vStep : hStep)) / 2;
      for (var i = 0; i < group.length; i++) {
        final node = group[i];
        node
          ..x = lr ? (padX + l * hStep) : (padX + crossOffset + i * hStep)
          ..y = lr ? (padY + crossOffset + i * vStep) : (padY + l * vStep);
      }
    }
  }

  static void _fitGroupBounds(
    List<FlowchartGroup> groups,
    List<FlowchartNode> nodes,
  ) {
    const pad = 28.0;
    const header = 32.0;
    for (final g in groups) {
      final members = nodes.where((n) => n.groupId == g.id).toList();
      if (members.isEmpty) continue;
      var minX = members.first.x;
      var minY = members.first.y;
      var maxX = members.first.x + members.first.width;
      var maxY = members.first.y + members.first.height;
      for (final n in members.skip(1)) {
        minX = math.min(minX, n.x);
        minY = math.min(minY, n.y);
        maxX = math.max(maxX, n.x + n.width);
        maxY = math.max(maxY, n.y + n.height);
      }
      g
        ..x = minX - pad
        ..y = minY - header
        ..width = (maxX - minX) + pad * 2
        ..height = (maxY - minY) + header + pad;
    }
  }
}

final class _ParsedNode {
  const _ParsedNode({
    required this.id,
    this.label,
    this.kind,
    required this.nextIndex,
    required this.hasDefinition,
  });

  final String id;
  final String? label;
  final FlowchartNodeKind? kind;
  final int nextIndex;
  final bool hasDefinition;
}

final class _ParsedArrow {
  const _ParsedArrow({
    required this.lineStyle,
    required this.label,
    required this.nextIndex,
  });

  final FlowchartEdgeStyle lineStyle;
  final String label;
  final int nextIndex;
}
