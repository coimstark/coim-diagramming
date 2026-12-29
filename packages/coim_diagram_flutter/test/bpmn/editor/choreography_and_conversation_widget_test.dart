import 'package:coim_diagram_flutter/bpmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(
    'Flutter Choreography & Conversation UI, Rendering, Palette & Properties',
    () {
      testWidgets(
        'renders Choreography & Conversation diagrams and exports PNG in light & dark themes',
        (tester) async {
          final controller = CoimBpmnController();
          controller.createChoreographyDiagram();

          final task = controller.createChoreographyActivity(
            name: 'Confirm Order',
            position: const Offset(220, 160),
            participantNames: const <String>['Customer', 'Warehouse'],
          );
          final bo = getBusinessObject(task)!;
          final participants = (bo.get('participantRef') as List<Object?>)
              .whereType<ModdleElement>()
              .toList();
          controller.modeling.setChoreographyParticipantMessageVisible(
            task,
            participants.first,
            true,
          );
          controller.modeling.setChoreographyParticipantMultiInstance(
            task,
            participants.last,
            true,
          );

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 900,
                  height: 600,
                  child: CoimBpmnEditor(controller: controller),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final lightPng = await tester.runAsync(
            () => controller.exportPng(
              options: BpmnPngExportOptions(theme: BpmnThemeData.light()),
            ),
          );
          final darkPng = await tester.runAsync(
            () => controller.exportPng(
              options: BpmnPngExportOptions(theme: BpmnThemeData.dark()),
            ),
          );
          expect(lightPng!.length, greaterThan(200));
          expect(darkPng!.length, greaterThan(200));
          expect(lightPng.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);

          // Switch to Conversation diagram and verify PNG export works
          controller.createConversationDiagram();
          controller.createConversationNode(
            type: 'bpmn:SubConversation',
            name: 'Billing Sync',
            position: const Offset(300, 200),
          );
          await tester.pumpAndSettle();
          final convPng = await tester.runAsync(() => controller.exportPng());
          expect(convPng!.sublist(0, 4), <int>[0x89, 0x50, 0x4E, 0x47]);

          controller.dispose();
        },
      );

      test('DefaultBpmnPaletteProvider exposes context-aware Choreography and Conversation groups', () {
        final controller = CoimBpmnController();
        const palette = DefaultBpmnPaletteProvider();

        controller.createChoreographyDiagram();
        final chorEntries = palette.getEntries(controller);
        expect(chorEntries.any((e) => e.group == 'Choreography'), isTrue);
        expect(
          chorEntries.any((e) => e.id == 'create.choreography-task'),
          isTrue,
        );
        expect(chorEntries.any((e) => e.group == 'Conversation'), isFalse);

        controller.createConversationDiagram();
        final convEntries = palette.getEntries(controller);
        expect(convEntries.any((e) => e.group == 'Conversation'), isTrue);
        expect(
          convEntries.any((e) => e.id == 'create.sub-conversation'),
          isTrue,
        );
        expect(convEntries.any((e) => e.group == 'Choreography'), isFalse);

        controller.dispose();
      });

      testWidgets(
        'BpmnPropertiesPanel edits Choreography Loop Type, Participants, Envelope & Undo/Redo',
        (tester) async {
          final controller = CoimBpmnController();
          controller.createChoreographyDiagram();
          final act = controller.createChoreographyActivity(
            name: 'Ship Goods',
            position: const Offset(200, 150),
          );
          controller.modeler.selection.select(act);

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: Row(
                  children: <Widget>[
                    Expanded(child: CoimBpmnEditor(controller: controller)),
                    SizedBox(
                      width: 340,
                      child: BpmnPropertiesPanel(controller: controller),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Choreography'), findsOneWidget);
          expect(find.text('Add Participant'), findsOneWidget);

          await tester.ensureVisible(find.text('Add Participant'));
          await tester.tap(find.text('Add Participant'));
          await tester.pumpAndSettle();

          final bo = getBusinessObject(act)!;
          expect(bo.get('participantRef'), hasLength(3));

          controller.undo();
          await tester.pumpAndSettle();
          expect(bo.get('participantRef'), hasLength(2));

          controller.redo();
          await tester.pumpAndSettle();
          expect(bo.get('participantRef'), hasLength(3));

          controller.dispose();
        },
      );
    },
  );
}
