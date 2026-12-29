import '../model/dmn_model.dart';

/// Pure-Dart standalone SVG exporter for DMN 1.3 DRD diagrams.
final class DmnSvgExporter {
  const DmnSvgExporter();

  String export(DmnDefinitions defs, {bool dark = false, double padding = 32}) {
    final bg = dark ? '#0f172a' : '#ffffff';
    final stroke = dark ? '#cbd5e1' : '#1e293b';
    final fill = dark ? '#1e293b' : '#ffffff';
    final text = dark ? '#f1f5f9' : '#0f172a';
    final accent = dark ? '#38bdf8' : '#0284c7';

    final allBounds = <DmnBounds>[
      for (final s in defs.decisionServices)
        if (s.bounds != null) s.bounds!,
      for (final d in defs.decisions)
        if (d.bounds != null) d.bounds!,
      for (final i in defs.inputData)
        if (i.bounds != null) i.bounds!,
      for (final b in defs.businessKnowledgeModels)
        if (b.bounds != null) b.bounds!,
      for (final k in defs.knowledgeSources)
        if (k.bounds != null) k.bounds!,
      for (final a in defs.textAnnotations)
        if (a.bounds != null) a.bounds!,
    ];

    var minX = 0.0;
    var minY = 0.0;
    var maxX = 640.0;
    var maxY = 420.0;
    if (allBounds.isNotEmpty) {
      minX = allBounds.map((b) => b.x).reduce((a, b) => a < b ? a : b);
      minY = allBounds.map((b) => b.y).reduce((a, b) => a < b ? a : b);
      maxX = allBounds
          .map((b) => b.x + b.width)
          .reduce((a, b) => a > b ? a : b);
      maxY = allBounds
          .map((b) => b.y + b.height)
          .reduce((a, b) => a > b ? a : b);
    }
    final vx = minX - padding;
    final vy = minY - padding;
    final vw = (maxX - minX) + padding * 2;
    final vh = (maxY - minY) + padding * 2;

    final sb = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="$vx $vy $vw $vh" width="$vw" height="$vh">',
      )
      ..writeln(
        '  <defs>'
        '<marker id="dmn-arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M 0 0 L 10 5 L 0 10 z" fill="$stroke"/></marker>'
        '<marker id="dmn-dot" viewBox="0 0 10 10" refX="5" refY="5" markerWidth="7" markerHeight="7" orient="auto"><circle cx="5" cy="5" r="4" fill="$stroke"/></marker>'
        '</defs>',
      )
      ..writeln('  <rect x="$vx" y="$vy" width="$vw" height="$vh" fill="$bg"/>');

    for (final ds in defs.decisionServices) {
      final b = ds.bounds;
      if (b == null) continue;
      final divY = ds.dividerY ?? (b.y + b.height / 2);
      sb.writeln(
        '  <rect x="${b.x}" y="${b.y}" width="${b.width}" height="${b.height}" rx="12" fill="none" stroke="$accent" stroke-width="2"/>',
      );
      sb.writeln(
        '  <line x1="${b.x}" y1="$divY" x2="${b.x + b.width}" y2="$divY" stroke="$accent" stroke-width="1.5"/>',
      );
      sb.writeln(
        '  <text x="${b.x + 12}" y="${b.y + 18}" fill="$text" font-family="sans-serif" font-size="12" font-weight="600">${_esc(ds.name)}</text>',
      );
    }

    for (final req in defs.requirements) {
      final s = defs.boundsOf(req.sourceId);
      final t = defs.boundsOf(req.targetId);
      if (s == null || t == null) continue;
      final pts = req.waypoints.isNotEmpty
          ? req.waypoints.map((w) => '${w.x},${w.y}').join(' ')
          : '${s.x + s.width / 2},${s.y + s.height / 2} ${t.x + t.width / 2},${t.y + t.height / 2}';
      final dash = switch (req.kind) {
        DmnRequirementKind.information => '',
        DmnRequirementKind.knowledge => ' stroke-dasharray="6,4"',
        DmnRequirementKind.authority => ' stroke-dasharray="6,4"',
        DmnRequirementKind.association => ' stroke-dasharray="3,4"',
      };
      final marker = switch (req.kind) {
        DmnRequirementKind.information => ' marker-end="url(#dmn-arrow)"',
        DmnRequirementKind.knowledge => ' marker-end="url(#dmn-arrow)"',
        DmnRequirementKind.authority => ' marker-end="url(#dmn-dot)"',
        DmnRequirementKind.association => '',
      };
      sb.writeln(
        '  <polyline points="$pts" fill="none" stroke="$stroke" stroke-width="1.5"$dash$marker/>',
      );
    }

    for (final d in defs.decisions) {
      final b = d.bounds;
      if (b == null) continue;
      sb.writeln(
        '  <rect x="${b.x}" y="${b.y}" width="${b.width}" height="${b.height}" rx="6" fill="$fill" stroke="$stroke" stroke-width="1.8"/>',
      );
      sb.writeln(
        '  <text x="${b.x + b.width / 2}" y="${b.y + b.height / 2 + 4}" text-anchor="middle" fill="$text" font-family="sans-serif" font-size="13">${_esc(d.name)}</text>',
      );
    }

    for (final i in defs.inputData) {
      final b = i.bounds;
      if (b == null) continue;
      final rx = b.height / 2;
      sb.writeln(
        '  <rect x="${b.x}" y="${b.y}" width="${b.width}" height="${b.height}" rx="$rx" fill="$fill" stroke="$stroke" stroke-width="1.6"/>',
      );
      sb.writeln(
        '  <text x="${b.x + b.width / 2}" y="${b.y + b.height / 2 + 4}" text-anchor="middle" fill="$text" font-family="sans-serif" font-size="12">${_esc(i.name)}</text>',
      );
    }

    for (final k in defs.businessKnowledgeModels) {
      final b = k.bounds;
      if (b == null) continue;
      const c = 12.0;
      final pts =
          '${b.x + c},${b.y} ${b.x + b.width},${b.y} ${b.x + b.width},${b.y + b.height - c} '
          '${b.x + b.width - c},${b.y + b.height} ${b.x},${b.y + b.height} ${b.x},${b.y + c}';
      sb.writeln(
        '  <polygon points="$pts" fill="$fill" stroke="$stroke" stroke-width="1.6"/>',
      );
      sb.writeln(
        '  <text x="${b.x + b.width / 2}" y="${b.y + b.height / 2 + 4}" text-anchor="middle" fill="$text" font-family="sans-serif" font-size="12">${_esc(k.name)}</text>',
      );
    }

    for (final ks in defs.knowledgeSources) {
      final b = ks.bounds;
      if (b == null) continue;
      final x = b.x;
      final y = b.y;
      final w = b.width;
      final h = b.height;
      final dPath =
          'M $x $y L ${x + w} $y L ${x + w} ${y + h - 8} '
          'Q ${x + w * 0.75} ${y + h + 4} ${x + w * 0.5} ${y + h - 8} '
          'Q ${x + w * 0.25} ${y + h - 18} $x ${y + h - 8} Z';
      sb.writeln(
        '  <path d="$dPath" fill="$fill" stroke="$stroke" stroke-width="1.6"/>',
      );
      sb.writeln(
        '  <text x="${x + w / 2}" y="${y + h / 2}" text-anchor="middle" fill="$text" font-family="sans-serif" font-size="12">${_esc(ks.name)}</text>',
      );
    }

    for (final a in defs.textAnnotations) {
      final b = a.bounds;
      if (b == null) continue;
      sb.writeln(
        '  <path d="M ${b.x + 12} ${b.y} L ${b.x} ${b.y} L ${b.x} ${b.y + b.height} L ${b.x + 12} ${b.y + b.height}" fill="none" stroke="$stroke" stroke-width="1.4"/>',
      );
      sb.writeln(
        '  <text x="${b.x + 8}" y="${b.y + 20}" fill="$text" font-family="sans-serif" font-size="11">${_esc(a.text)}</text>',
      );
    }

    sb.writeln('</svg>');
    return sb.toString();
  }

  String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
