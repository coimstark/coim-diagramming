import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'FeelTextEditingController builds styled light/dark TextSpans and error underlines',
    (tester) async {
      late TextSpan lightSpan;
      late TextSpan darkSpan;
      late TextSpan errSpan;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              final lightCtrl = FeelTextEditingController(
                text:
                    '= if order.total >= 100 then "vip" else upper case("ok")',
                mode: BpmnFeelMode.optional,
                colorScheme: FeelEditorColorScheme.light(),
              );
              lightSpan = lightCtrl.buildTextSpan(
                context: context,
                style: const TextStyle(fontSize: 13),
                withComposing: false,
              );

              final darkCtrl = FeelTextEditingController(
                text: '= customer.active = true',
                mode: BpmnFeelMode.optional,
                colorScheme: FeelEditorColorScheme.dark(),
              );
              darkSpan = darkCtrl.buildTextSpan(
                context: context,
                style: const TextStyle(fontSize: 13),
                withComposing: false,
              );

              final errCtrl = FeelTextEditingController(
                text: 'if x > 0 then 1',
                mode: BpmnFeelMode.always,
                colorScheme: FeelEditorColorScheme.light(),
              );
              errSpan = errCtrl.buildTextSpan(
                context: context,
                style: const TextStyle(fontSize: 13),
                withComposing: false,
              );

              lightCtrl.dispose();
              darkCtrl.dispose();
              errCtrl.dispose();
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(lightSpan.children, isNotEmpty);
      expect(
        lightSpan.children!.whereType<TextSpan>().any(
          (s) => s.style?.color == FeelEditorColorScheme.light().keyword,
        ),
        isTrue,
      );
      expect(
        darkSpan.children!.whereType<TextSpan>().any(
          (s) => s.style?.color == FeelEditorColorScheme.dark().booleanLiteral,
        ),
        isTrue,
      );
      expect(
        errSpan.children!.whereType<TextSpan>().any(
          (s) => s.style?.decoration == TextDecoration.underline,
        ),
        isTrue,
      );
    },
  );

  testWidgets(
    'BpmnFeelEditor shows live diagnostics, cursor-aware autocomplete, mobile quick-keys, and commits cleanly',
    (tester) async {
      String? committed;
      const vars = <FeelVariableInfo>[
        FeelVariableInfo(
          name: 'order',
          type: 'Context',
          children: <FeelVariableInfo>[
            FeelVariableInfo(name: 'total', type: 'Number'),
            FeelVariableInfo(name: 'priority', type: 'String'),
          ],
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: BpmnFeelEditor(
                label: 'Condition Expression',
                initialValue: '',
                mode: BpmnFeelMode.optional,
                variables: vars,
                onCommit: (val) => committed = val,
              ),
            ),
          ),
        ),
      );

      // Toggle '=' mode via optional suffix chip
      await tester.tap(find.text('='));
      await tester.pumpAndSettle();
      expect(find.text('!='), findsOneWidget);

      // Type invalid partial expression -> shows diagnostic strip + autocomplete for 'order'
      await tester.enterText(find.byType(TextField), '= ord');
      await tester.pumpAndSettle();
      expect(find.text('order'), findsWidgets);

      // Tap autocomplete item 'order' -> replaces 'ord' with 'order' cleanly
      await tester.tap(find.text('order').last);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '= order',
      );

      // Type dot path '.tot' -> autocomplete 'total' and press Tab to accept
      await tester.enterText(find.byType(TextField), '= order.tot');
      await tester.pumpAndSettle();
      expect(find.text('total'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '= order.total',
      );

      // Tap mobile quick-key '!=' and finish expression -> invalid diagnostic disappears
      await tester.tap(find.text('!='));
      await tester.pumpAndSettle();
      final tf = tester.widget<TextField>(find.byType(TextField));
      await tester.enterText(find.byType(TextField), '${tf.controller!.text}0');
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.error_outline), findsNothing);

      // Submit commits once cleanly
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(committed, '= order.total!= 0');
    },
  );

  testWidgets(
    'BpmnPropertiesPanel renders FEEL condition editor with extracted process variables & undo',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const xml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  id="D_FeelProp" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="P_FeelProp" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:scriptTask id="Scr_1" name="Calc">
      <bpmn:extensionElements>
        <zeebe:script expression="=base * 2" resultVariable="riskScore" />
      </bpmn:extensionElements>
      <bpmn:incoming>F1</bpmn:incoming>
      <bpmn:outgoing>F2</bpmn:outgoing>
    </bpmn:scriptTask>
    <bpmn:endEvent id="E1"><bpmn:incoming>F2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="Scr_1" />
    <bpmn:sequenceFlow id="F2" sourceRef="Scr_1" targetRef="E1" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="D1">
    <bpmndi:BPMNPlane id="P1" bpmnElement="P_FeelProp">
      <bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="80" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Scr_1_di" bpmnElement="Scr_1"><dc:Bounds x="180" y="78" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="E1_di" bpmnElement="E1"><dc:Bounds x="340" y="100" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="F1_di" bpmnElement="F1"><di:waypoint x="116" y="118" /><di:waypoint x="180" y="118" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="F2_di" bpmnElement="F2"><di:waypoint x="280" y="118" /><di:waypoint x="340" y="118" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

      final ctrl = CoimBpmnController(profile: BpmnModdleProfile.zeebe);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CoimBpmnEditor(controller: ctrl, initialXml: xml),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Select SequenceFlow F2 -> expand Condition -> BpmnFeelEditor opens and suggests extracted 'riskScore' variable
      final f2 = ctrl.modeler.elementRegistry.get('F2')!;
      ctrl.modeler.selection.select(f2);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Condition'));
      await tester.tap(find.text('Condition'));
      await tester.pumpAndSettle();
      expect(find.byType(BpmnFeelEditor), findsOneWidget);

      final feelTf = find.descendant(
        of: find.byType(BpmnFeelEditor),
        matching: find.byType(TextField),
      );
      await tester.tap(feelTf);
      await tester.enterText(feelTf, '= risk');
      await tester.pumpAndSettle();
      expect(find.text('riskScore'), findsOneWidget);

      await tester.enterText(feelTf, '= riskScore >= 80');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      final bo = getBusinessObject(f2)!;
      final cond = bo.get('conditionExpression') as ModdleElement?;
      expect(cond?.get('body'), '= riskScore >= 80');
      expect(ctrl.canUndo, isTrue);

      ctrl.undo();
      await tester.pumpAndSettle();
      expect(bo.get('conditionExpression'), isNull);

      ctrl.dispose();
    },
  );
}
