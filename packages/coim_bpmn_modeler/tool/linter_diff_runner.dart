import 'dart:convert';
import 'dart:io';

import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';

List<Map<String, Object?>> _runLint(BpmnLinter linter, String xml) {
  try {
    final res = linter.lintXml(xml);
    final flat =
        res.issues
            .map(
              (i) => <String, Object?>{
                'rule': i.ruleId,
                'id': i.elementId,
                'category': i.severity.name,
              },
            )
            .toList()
          ..sort(
            (a, b) => '${a['rule']}|${a['id']}|${a['category']}'.compareTo(
              '${b['rule']}|${b['id']}|${b['category']}',
            ),
          );
    return flat;
  } catch (_) {
    return <Map<String, Object?>>[
      <String, Object?>{'rule': '__xml_error', 'id': null, 'category': 'error'},
    ];
  }
}

void main(List<String> args) {
  final repoRoot = args.isNotEmpty ? args.first : Directory.current.path;
  final fixturesFile = File(
    '$repoRoot/tools/differential/phase5b_fixtures.json',
  );
  final fixtures =
      jsonDecode(fixturesFile.readAsStringSync()) as Map<String, Object?>;
  final lintFixtures = fixtures['linterFixtures']! as Map<String, Object?>;

  final recommendedLinter = BpmnLinter(config: BpmnLintConfig.recommended);
  final all29Linter = BpmnLinter(
    config: BpmnLintConfig.recommended.withOverrides(
      const <String, BpmnLintSeverity>{
        'conditional-event': BpmnLintSeverity.warning,
        'standard-size': BpmnLintSeverity.warning,
      },
    ),
  );
  final customSizeLinter = BpmnLinter(
    config: BpmnLintConfig.recommended.withOverrides(
      const <String, BpmnLintSeverity>{
        'conditional-event': BpmnLintSeverity.warning,
        'standard-size': BpmnLintSeverity.warning,
      },
      optionOverrides: const <String, Object?>{
        'standard-size': <String, Object?>{
          'bpmn:Task': <String, Object?>{'width': 120, 'height': 80},
        },
      },
    ),
  );

  final output = <String, Object?>{};
  for (final entry in lintFixtures.entries) {
    output[entry.key] = _runLint(recommendedLinter, entry.value! as String);
  }

  final upstreamRoot = Directory('$repoRoot/.upstream/bpmnlint/test/rules');
  final files =
      upstreamRoot
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.bpmn'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  final prefix = '${upstreamRoot.path}/';
  for (final f in files) {
    final rel = f.path.startsWith(prefix)
        ? f.path.substring(prefix.length)
        : f.path;
    output['upstream/$rel'] = _runLint(all29Linter, f.readAsStringSync());
  }

  output['custom_option/standard-size/valid-config.bpmn'] = _runLint(
    customSizeLinter,
    File('${upstreamRoot.path}/standard-size/valid-config.bpmn')
        .readAsStringSync(),
  );
  output['custom_option/standard-size/valid-elements.bpmn'] = _runLint(
    customSizeLinter,
    File('${upstreamRoot.path}/standard-size/valid-elements.bpmn')
        .readAsStringSync(),
  );

  stdout.write(const JsonEncoder.withIndent('  ').convert(output));
}
