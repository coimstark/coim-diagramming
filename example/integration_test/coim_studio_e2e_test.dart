import 'package:bpmn_example/main.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';
import 'package:coim_diagram_flutter/collab.dart';
import 'package:coim_diagram_flutter/erd_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

Future<void> _selectMode(WidgetTester tester, String label) async {
  final finder = find.text(label);
  if (finder.evaluate().isEmpty) {
    final scrollable = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.right,
    );
    if (scrollable.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(
        finder,
        120,
        scrollable: scrollable.first,
      );
    }
  } else {
    await tester.ensureVisible(finder.first);
  }
  await tester.pumpAndSettle();
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Coim Studio exercises all 7 modes live without exceptions', (tester) async {
    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    // 1. Default: Full BPMN Editor
    expect(find.byType(CoimBpmnEditor), findsOneWidget);

    // 2. Standalone BPMN Viewer
    await _selectMode(tester, 'BPMN Viewer');
    expect(find.byType(CoimBpmnViewer), findsOneWidget);

    // 3. Standalone ERD Viewer + dialect switch + Physical/Logical toggle
    await _selectMode(tester, 'ERD Viewer');
    expect(find.byType(CoimErdViewer), findsOneWidget);
    final mysql = find.text('MySQL SaaS Multi-Tenant');
    await tester.ensureVisible(mysql);
    await tester.tap(mysql);
    await tester.pumpAndSettle();
    final logical = find.text('Logical');
    if (logical.evaluate().isNotEmpty) {
      await tester.ensureVisible(logical);
      await tester.tap(logical);
      await tester.pumpAndSettle();
    }

    // 4. Full ERD Editor + Add Table + Undo/Redo
    await _selectMode(tester, 'ERD Editor');
    expect(find.byType(CoimErdEditor), findsOneWidget);
    final addTable = find.text('Add Table');
    if (addTable.evaluate().isNotEmpty) {
      await tester.tap(addTable);
      await tester.pumpAndSettle();
      final undoBtn = find.byTooltip('Undo');
      if (undoBtn.evaluate().isNotEmpty) {
        await tester.tap(undoBtn);
        await tester.pumpAndSettle();
      }
      final redoBtn = find.byTooltip('Redo');
      if (redoBtn.evaluate().isNotEmpty) {
        await tester.tap(redoBtn);
        await tester.pumpAndSettle();
      }
    }

    // 5. Live Collaborative BPMN (embedded loopback CollabServer)
    await _selectMode(tester, 'Collab BPMN');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byType(CoimCollabParticipantBar), findsWidgets);
    expect(find.textContaining('connected'), findsWidgets);

    // 6. Live Collaborative ERD (embedded loopback CollabServer)
    await _selectMode(tester, 'Collab ERD');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byType(CoimCollabParticipantBar), findsWidgets);
    expect(find.textContaining('connected'), findsWidgets);

    // 7. Live Read-Only Monitor receiving pushed remote edit
    await _selectMode(tester, 'Live Monitor');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);
    final pushBtn = find.text('Push Remote Edit');
    expect(pushBtn, findsOneWidget);
    await tester.tap(pushBtn);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.textContaining('r1'), findsWidgets);

    expect(tester.takeException(), isNull);
  });
}
