import 'dart:io';

import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_erd_modeler/coim_erd_modeler.dart';

String _extractTripleQuotedConst(String source, String constName) {
  final re = RegExp(
    "const String $constName\\s*=\\s*'''([\\s\\S]*?)''';",
    multiLine: true,
  );
  final m = re.firstMatch(source);
  if (m == null) {
    throw StateError('Could not locate constant $constName');
  }
  return m.group(1)!.trim();
}

String _extractSqlById(String source, String id) {
  final marker = "id: '$id'";
  final start = source.indexOf(marker);
  if (start < 0) throw StateError('Could not locate SQL id $id');
  final sqlStart = source.indexOf("sql: '''", start);
  if (sqlStart < 0) throw StateError('Could not locate sql block for $id');
  final bodyStart = sqlStart + "sql: '''".length;
  final bodyEnd = source.indexOf("'''", bodyStart);
  if (bodyEnd < 0) throw StateError('Unterminated sql block for $id');
  return source.substring(bodyStart, bodyEnd).trim();
}

void main() {
  final outDir = Directory('docs/assets/svgs')..createSync(recursive: true);
  final bpmnSrc = File('example/lib/sample_diagrams.dart').readAsStringSync();
  final sqlSrc = File('example/lib/sample_sql_schemas.dart').readAsStringSync();

  const bpmnExporter = BpmnSvgExporter();
  const bpmnLight = BpmnSvgExportOptions(
    padding: 24,
    backgroundColor: '#f8fafc',
    defaultStroke: '#1e293b',
    defaultFill: '#ffffff',
  );
  const bpmnDark = BpmnSvgExportOptions(
    padding: 24,
    backgroundColor: '#0f172a',
    defaultStroke: '#e2e8f0',
    defaultFill: '#1e293b',
  );

  final bpmnSamples = <String, String>{
    'bpmn_order_fulfillment': '_orderFulfillmentXml',
    'bpmn_incident_escalation': '_incidentEscalationXml',
    'bpmn_choreography': '_choreographyOrderXml',
    'bpmn_conversation': '_conversationArchXml',
  };

  for (final entry in bpmnSamples.entries) {
    final xml = _extractTripleQuotedConst(bpmnSrc, entry.value);
    final viewer = HeadlessBpmnViewer()..importXmlSync(xml);
    final lightSvg = bpmnExporter.exportViewer(viewer, options: bpmnLight);
    final darkSvg = bpmnExporter.exportViewer(viewer, options: bpmnDark);
    File('${outDir.path}/${entry.key}_light.svg').writeAsStringSync(lightSvg);
    File('${outDir.path}/${entry.key}_dark.svg').writeAsStringSync(darkSvg);
    viewer.dispose();
    stdout.writeln(
      'Exported ${entry.key} (light=${lightSvg.length}B, dark=${darkSvg.length}B)',
    );
  }

  const erdExporter = ErdSvgExporter();
  const erdLight = ErdSvgExportOptions(
    padding: 28,
    backgroundColor: '#f8fafc',
    cardFill: '#ffffff',
    headerFill: '#0f172a',
    headerTextColor: '#f8fafc',
    strokeColor: '#334155',
    textColor: '#0f172a',
    mutedColor: '#64748b',
  );
  const erdDark = ErdSvgExportOptions(
    padding: 28,
    backgroundColor: '#0f172a',
    cardFill: '#1e293b',
    headerFill: '#0b4f6c',
    headerTextColor: '#f8fafc',
    strokeColor: '#94a3b8',
    textColor: '#f1f5f9',
    mutedColor: '#94a3b8',
  );

  final erdSamples = <(String, String, ErdDialect)>[
    ('erd_ecommerce', 'pg_ecommerce', ErdDialect.postgresql),
    ('erd_saas_mysql', 'mysql_saas', ErdDialect.mysql),
  ];

  for (final (outName, sampleId, dialect) in erdSamples) {
    final sql = _extractSqlById(sqlSrc, sampleId);
    final parsed = const ErdSqlParser().parse(sql, dialect: dialect);
    const ErdAutoLayout().layout(parsed.document);
    final lightSvg = erdExporter.export(parsed.document, options: erdLight);
    final darkSvg = erdExporter.export(parsed.document, options: erdDark);
    File('${outDir.path}/${outName}_light.svg').writeAsStringSync(lightSvg);
    File('${outDir.path}/${outName}_dark.svg').writeAsStringSync(darkSvg);
    stdout.writeln(
      'Exported $outName (light=${lightSvg.length}B, dark=${darkSvg.length}B)',
    );
  }
}
