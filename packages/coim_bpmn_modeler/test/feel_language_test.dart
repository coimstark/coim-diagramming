import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:test/test.dart';

void main() {
  group('FEEL Lexer & Parser', () {
    test(
      'parses valid arithmetic, precedence, paths, filters & comparisons',
      () {
        const expr = '= (order.total + 15) * 2 >= 100 and customer.vip = true';
        final res = FeelParser.parse(expr);
        expect(res.isValid, isTrue, reason: '${res.diagnostics}');
        expect(res.hadLeadingEquals, isTrue);
        expect(res.ast, isA<FeelBinaryNode>());
      },
    );

    test('parses control flow: if/then/else, for/in/return, some/every/satisfies & function defs', () {
      final resIf = FeelParser.parse(
        'if score between 70 and 100 then "pass" else "retry"',
      );
      expect(resIf.isValid, isTrue, reason: '${resIf.diagnostics}');
      expect(resIf.ast, isA<FeelIfNode>());

      final resFor = FeelParser.parse(
        'for x in 1..5, y in items[price > 10] return x + y.amount',
      );
      expect(resFor.isValid, isTrue, reason: '${resFor.diagnostics}');
      expect(resFor.ast, isA<FeelForNode>());

      final resSome = FeelParser.parse(
        'some item in order.items satisfies item.qty > 0 and not(item.cancelled)',
      );
      expect(resSome.isValid, isTrue, reason: '${resSome.diagnostics}');
      expect(resSome.ast, isA<FeelQuantifiedNode>());

      final resFn = FeelParser.parse(
        'function(a: number, b: number) a ** 2 + b',
      );
      expect(resFn.isValid, isTrue, reason: '${resFn.diagnostics}');
      expect(resFn.ast, isA<FeelFunctionDefNode>());
    });

    test('parses lists, nested contexts, ranges, multi-word builtins & temporal literals', () {
      final resCtx = FeelParser.parse('''
{
  "first name": upper case(customer.first),
  len: string length(customer.last),
  elapsed: days and time duration(@"2026-12-01T10:00:00Z", @"2026-12-18T12:30:00+02:00"),
  ttl: @"P2DT4H30M",
  due: @"2026-12-31",
  alarm: @"08:15:00@Europe/Berlin",
  bucket: [1..10),
  tags: ["urgent", "vip"] // trailing comment
}
''');
      expect(resCtx.isValid, isTrue, reason: '${resCtx.diagnostics}');
      expect(resCtx.ast, isA<FeelContextNode>());
      expect(
        resCtx.tokens.any(
          (t) =>
              t.kind == FeelTokenKind.builtinFunction && t.text == 'duration',
        ),
        isTrue,
      );
      expect(resCtx.tokens.any((t) => t.kind == FeelTokenKind.comment), isTrue);
      expect(
        resCtx.tokens
            .where((t) => t.kind == FeelTokenKind.temporalLiteral)
            .length,
        5,
      );

      final openRange = FeelParser.parse('(0..100]');
      expect(openRange.isValid, isTrue, reason: '${openRange.diagnostics}');
      expect(openRange.ast, isA<FeelRangeNode>());
    });

    test('parses unary tests dialect cleanly', () {
      expect(
        FeelParser.parse('-', dialect: FeelDialect.unaryTests).isValid,
        isTrue,
      );
      expect(
        FeelParser.parse(
          'not("blocked", "suspended")',
          dialect: FeelDialect.unaryTests,
        ).isValid,
        isTrue,
      );
      expect(
        FeelParser.parse(
          '< 10, [20..50], "vip"',
          dialect: FeelDialect.unaryTests,
        ).isValid,
        isTrue,
      );
    });

    test('reports accurate diagnostics with offsets for malformed inputs', () {
      final unterminatedStr = FeelParser.parse('= "hello');
      expect(unterminatedStr.isValid, isFalse);
      expect(unterminatedStr.diagnostics.first.code, 'UNTERMINATED_STRING');

      final unterminatedBlock = FeelParser.parse('a /* unclosed comment');
      expect(unterminatedBlock.isValid, isFalse);
      expect(unterminatedBlock.diagnostics.first.code, 'UNTERMINATED_COMMENT');

      final missingElse = FeelParser.parse('if x > 0 then 1');
      expect(missingElse.isValid, isFalse);
      expect(
        missingElse.diagnostics.any((d) => d.code == 'MISSING_ELSE'),
        isTrue,
      );

      final dupKey = FeelParser.parse('{ a: 1, a: 2 }');
      expect(dupKey.isValid, isFalse);
      expect(
        dupKey.diagnostics.any((d) => d.code == 'DUPLICATE_CONTEXT_KEY'),
        isTrue,
      );

      final badTemporal = FeelParser.parse('@"not-a-valid-date"');
      expect(badTemporal.isValid, isFalse);
      expect(
        badTemporal.diagnostics.any(
          (d) => d.code == 'INVALID_TEMPORAL_LITERAL',
        ),
        isTrue,
      );

      final unclosedBracket = FeelParser.parse('[1, 2, 3');
      expect(unclosedBracket.isValid, isFalse);
      expect(
        unclosedBracket.diagnostics.any(
          (d) => d.code == 'MISSING_CLOSING_BRACKET',
        ),
        isTrue,
      );

      final onlyEquals = FeelParser.parse('=   ');
      expect(onlyEquals.isValid, isFalse);
      expect(
        onlyEquals.diagnostics.any((d) => d.code == 'EMPTY_EXPRESSION'),
        isTrue,
      );
    });
  });

  group('FEEL Variable Extraction & Autocomplete', () {
    test('extracts Camunda 7 and Zeebe variables cleanly', () async {
      const zeebeXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  id="D_Var" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_Var" isExecutable="true">
    <bpmn:serviceTask id="T1" name="Check">
      <bpmn:extensionElements>
        <zeebe:ioMapping>
          <zeebe:input source="=order.id" target="localOrderId" />
          <zeebe:output source="=response.body.approved" target="isApproved" />
        </zeebe:ioMapping>
        <zeebe:script expression="=total * 1.1" resultVariable="grossTotal" />
      </bpmn:extensionElements>
      <bpmn:multiInstanceLoopCharacteristics>
        <bpmn:extensionElements>
          <zeebe:loopCharacteristics inputCollection="=items" inputElement="lineItem" outputCollection="results" outputElement="=lineItem.total" />
        </bpmn:extensionElements>
      </bpmn:multiInstanceLoopCharacteristics>
    </bpmn:serviceTask>
  </bpmn:process>
</bpmn:definitions>
''';
      final zResult = await BpmnModdle.withZeebe().fromXml(zeebeXml);
      final defs = zResult.rootElement as BpmnDefinitions;
      final proc = defs.rootElements.first as BpmnProcess;
      final t1 = proc.flowElements.first;
      final extracted = FeelProcessVariableExtractor.extract(
        defs,
        scopeElement: t1,
      );
      final names = extracted.map((v) => v.name).toSet();
      expect(
        names,
        containsAll(<String>{
          'isApproved',
          'grossTotal',
          'lineItem',
          'results',
          'localOrderId',
        }),
      );
    });

    test(
      'completes variables, nested dot paths, multi-word builtins & operators',
      () {
        const vars = <FeelVariableInfo>[
          FeelVariableInfo(
            name: 'order',
            type: 'Context',
            children: <FeelVariableInfo>[
              FeelVariableInfo(name: 'total', type: 'Number'),
              FeelVariableInfo(
                name: 'customer',
                type: 'Context',
                children: <FeelVariableInfo>[
                  FeelVariableInfo(name: 'tier', type: 'String'),
                ],
              ),
            ],
          ),
        ];

        // Dot-path completion
        const pathExpr = '= order.customer.ti';
        final pathCompletions = FeelCompletionEngine.complete(
          pathExpr,
          pathExpr.length,
          variables: vars,
        );
        expect(pathCompletions.map((c) => c.insertText), contains('tier'));
        expect(pathCompletions.first.replaceStart, pathExpr.length - 2);

        // Multi-word builtin completion
        const fnExpr = '= string len';
        final fnCompletions = FeelCompletionEngine.complete(
          fnExpr,
          fnExpr.length,
          variables: vars,
        );
        expect(
          fnCompletions.any((c) => c.insertText == 'string length('),
          isTrue,
        );

        // Post-value operator completion
        const opExpr = '= order.total ';
        final opCompletions = FeelCompletionEngine.complete(
          opExpr,
          opExpr.length,
          variables: vars,
        );
        expect(
          opCompletions
              .where((c) => c.kind == FeelCompletionKind.operator)
              .map((c) => c.label),
          containsAll(<String>['and', 'or', '>', 'between']),
        );

        // Cursor-aware mid-expression completion
        const midExpr = '= order.tot + 1';
        final midCompletions = FeelCompletionEngine.complete(
          midExpr,
          '= order.tot'.length,
          variables: vars,
        );
        expect(midCompletions.map((c) => c.insertText), contains('total'));
      },
    );
  });
}
