import 'package:coim_diagram_flutter/erd_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimErdEditor supports custom toolbar/inspector builders and readOnly', (
    tester,
  ) async {
    final ctrl = CoimErdController(readOnly: true)..createBlankSchema();
    addTearDown(ctrl.dispose);
    final tbl = ctrl.addTable(name: 'customers');

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimErdEditor(
            controller: ctrl,
            readOnly: true,
            toolbarBuilder: (_, _) => const Text('ERD_CUSTOM_TOOLBAR'),
            inspectorBuilder: (_, _) => const Text('ERD_CUSTOM_INSPECTOR'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ERD_CUSTOM_TOOLBAR'), findsOneWidget);
    expect(find.text('ERD_CUSTOM_INSPECTOR'), findsOneWidget);
    expect(ctrl.hasDocument, isTrue);

    ctrl.setTableBadge(tbl.id, 'PK');
    await tester.pumpAndSettle();
    expect(find.text('PK'), findsOneWidget);
    ctrl.clearAllBadges();
    await tester.pumpAndSettle();
    expect(find.text('PK'), findsNothing);
  });
}
