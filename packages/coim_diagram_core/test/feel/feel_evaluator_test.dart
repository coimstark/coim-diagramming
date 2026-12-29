import 'package:coim_diagram_core/feel.dart';
import 'package:test/test.dart';

void main() {
  group('FeelEvaluator expressions', () {
    test('evaluates arithmetic, strings, comparisons, and leading equals', () {
      expect(FeelEvaluator.evaluate('= 2 + 3 * 4').value, 14);
      expect(FeelEvaluator.evaluate('2 ** 5').value, 32);
      expect(FeelEvaluator.evaluate('"Hello, " + name', context: {'name': 'Coim'}).value, 'Hello, Coim');
      expect(FeelEvaluator.evaluate('amount >= 100 and vip', context: {'amount': 150, 'vip': true}).value, isTrue);
      expect(FeelEvaluator.evaluate('price between 10 and 20', context: {'price': 15}).value, isTrue);
    });

    test('implements DMN 3-valued null logic', () {
      expect(FeelEvaluator.evaluate('false and null').value, isFalse);
      expect(FeelEvaluator.evaluate('true and null').value, isNull);
      expect(FeelEvaluator.evaluate('true or null').value, isTrue);
      expect(FeelEvaluator.evaluate('false or null').value, isNull);
      expect(FeelEvaluator.evaluate('not(null)').value, isNull);
    });

    test('evaluates if/for/some/every, contexts, paths, and list filters', () {
      expect(
        FeelEvaluator.evaluate('if score >= 80 then "pass" else "retry"', context: {'score': 85}).value,
        'pass',
      );
      expect(
        FeelEvaluator.evaluate('for x in [1, 2, 3] return x * x').value,
        [1, 4, 9],
      );
      expect(
        FeelEvaluator.evaluate('some x in [1, 5, 9] satisfies x > 7').value,
        isTrue,
      );
      expect(
        FeelEvaluator.evaluate('every x in [2, 4, 6] satisfies even(x)').value,
        isTrue,
      );
      expect(
        FeelEvaluator.evaluate('{a: 10, b: a * 2, c: a + b}.c').value,
        30,
      );
      final items = [
        {'name': 'pen', 'price': 5},
        {'name': 'laptop', 'price': 1200},
        {'name': 'book', 'price': 25},
      ];
      expect(
        FeelEvaluator.evaluate('items[price > 10].name', context: {'items': items}).value,
        ['laptop', 'book'],
      );
      expect(
        FeelEvaluator.evaluate('items[1].name', context: {'items': items}).value,
        'pen',
      );
      expect(
        FeelEvaluator.evaluate('items[-1].name', context: {'items': items}).value,
        'book',
      );
    });

    test('evaluates closures, named arguments, and custom functions', () {
      expect(
        FeelEvaluator.evaluate('((function(a, b) a * b)(b: 6, a: 7))').value,
        42,
      );
      expect(
        FeelEvaluator.evaluate(
          'tax(amount: 100)',
          customFunctions: {
            'tax': (pos, named) => ((named['amount'] ?? pos.first) as num) * 0.11,
          },
        ).value,
        closeTo(11.0, 1e-9),
      );
    });

    test('evaluates core built-in functions', () {
      expect(FeelEvaluator.evaluate('sum([1, 2, 3, 4])').value, 10);
      expect(FeelEvaluator.evaluate('mean([10, 20, 30])').value, 20);
      expect(FeelEvaluator.evaluate('median([1, 10, 2, 9])').value, 5.5);
      expect(FeelEvaluator.evaluate('min(5, 2, 9)').value, 2);
      expect(FeelEvaluator.evaluate('max([5, 2, 9])').value, 9);
      expect(FeelEvaluator.evaluate('abs(-7)').value, 7);
      expect(FeelEvaluator.evaluate('floor(3.9)').value, 3);
      expect(FeelEvaluator.evaluate('ceiling(3.1)').value, 4);
      expect(FeelEvaluator.evaluate('modulo(10, 3)').value, 1);
      expect(FeelEvaluator.evaluate('upper case("coim")').value, 'COIM');
      expect(FeelEvaluator.evaluate('substring("diagram", 1, 4)').value, 'diag');
      expect(FeelEvaluator.evaluate('distinct values([1, 2, 1, 3])').value, [1, 2, 3]);
      expect(FeelEvaluator.evaluate('flatten([[1, 2], [3]])').value, [1, 2, 3]);
      expect(FeelEvaluator.evaluate('starts with("hello", "he")').value, isTrue);
      expect(FeelEvaluator.evaluate('contains("bpmn-dart", "dart")').value, isTrue);
      expect(FeelEvaluator.evaluate('matches("ABC-123", "^[A-Z]+-\\\\d+\$")').value, isTrue);
      expect(FeelEvaluator.evaluate('date("2026-12-19")').value, DateTime.utc(2026, 12, 19));
      expect(
        FeelEvaluator.evaluate('@"2026-01-01" + @"P10D"').value,
        DateTime.utc(2026, 1, 11),
      );
    });

    test('reports division by zero and unknown function diagnostics', () {
      final div0 = FeelEvaluator.evaluate('10 / 0');
      expect(div0.isSuccess, isFalse);
      expect(div0.diagnostics.first.code, 'DIVISION_BY_ZERO');

      final unk = FeelEvaluator.evaluate('noSuchFn(1)');
      expect(unk.isSuccess, isFalse);
      expect(unk.diagnostics.first.code, 'UNKNOWN_FUNCTION');
    });
  });

  group('FeelEvaluator unary tests', () {
    test('handles wildcards, comparisons, ranges, negation, lists, and ?', () {
      expect(FeelEvaluator.evaluateUnaryTests('', 42).value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('-', 'any').value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('< 10', 5).value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('< 10', 10).value, isFalse);
      expect(FeelEvaluator.evaluateUnaryTests('[10..20]', 10).value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('(10..20)', 10).value, isFalse);
      expect(FeelEvaluator.evaluateUnaryTests('"gold", "platinum"', 'gold').value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('not("bronze", "silver")', 'gold').value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('not("bronze")', 'bronze').value, isFalse);
      expect(FeelEvaluator.evaluateUnaryTests('? > 100', 150).value, isTrue);
      expect(FeelEvaluator.evaluateUnaryTests('? > 100', 50).value, isFalse);
    });
  });
}
