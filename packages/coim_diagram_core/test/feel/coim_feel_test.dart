import 'package:coim_diagram_core/feel.dart';
import 'package:test/test.dart';

void main() {
  test('parses valid FEEL expressions and flags malformed input', () {
    final ok = FeelParser.parse(
      '= orderTotal >= 500 and list contains(["APAC", "EU"], region)',
    );
    expect(ok.isValid, isTrue);
    expect(ok.diagnostics, isEmpty);

    final bad = FeelParser.parse('= (orderTotal + ');
    expect(bad.isValid, isFalse);
    expect(bad.diagnostics, isNotEmpty);
  });

  test('provides built-in and variable completion suggestions', () {
    final items = FeelCompletionEngine.complete(
      '= ord',
      5,
      variables: const <FeelVariableInfo>[
        FeelVariableInfo(name: 'orderTotal', type: 'number'),
        FeelVariableInfo(name: 'region', type: 'string'),
      ],
    );
    expect(items.any((c) => c.label == 'orderTotal'), isTrue);
    final fnItems = FeelCompletionEngine.complete('= str', 5);
    expect(fnItems.any((c) => c.label.startsWith('string')), isTrue);
  });
}
