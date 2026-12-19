import 'dart:io';

import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _sampleSql = '''
CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE
);
CREATE TABLE orders (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id)
);
''';

void main() {
  testWidgets('CoimErdViewer supports emptyBuilder, focusColumn, and table badges', (
    tester,
  ) async {
    final ctrl = CoimErdViewerController();
    addTearDown(ctrl.dispose);
    List<DiagramElement> lastSel = const [];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 600,
            child: CoimErdViewer.controller(
              controller: ctrl,
              emptyBuilder: (_) => const Text('EMPTY_ERD'),
              onSelectionChanged: (sel) => lastSel = sel,
            ),
          ),
        ),
      ),
    );
    expect(find.text('EMPTY_ERD'), findsOneWidget);

    ctrl.importSql(_sampleSql);
    await tester.pumpAndSettle();
    expect(ctrl.hasDocument, isTrue);

    final usersTable = ctrl.document!.tables.firstWhere((t) => t.name == 'users');
    final emailCol = usersTable.columns.firstWhere((c) => c.name == 'email');
    ctrl.focusColumn(usersTable.id, emailCol.id, zoom: 1.2);
    ctrl.setTableBadge(usersTable.id, '1.2M rows');
    await tester.pumpAndSettle();

    expect(ctrl.selectedColumnKey, '${usersTable.id}::${emailCol.id}');
    expect(lastSel.map((e) => e.id), [usersTable.id]);
    expect(find.text('1.2M rows'), findsOneWidget);

    ctrl.removeTableBadge(usersTable.id);
    ctrl.clearHighlightedTables();
    ctrl.clearSelection();
    await tester.pumpAndSettle();
    expect(find.text('1.2M rows'), findsNothing);
    expect(ctrl.selectedColumnKey, isNull);
  });

  test('CoimErdViewerController.importFile loads SQL from disk', () async {
    final dir = await Directory.systemTemp.createTemp('coim_erd_v_');
    try {
      final f = File('${dir.path}/schema.sql');
      await f.writeAsString(_sampleSql);
      final ctrl = CoimErdViewerController();
      await ctrl.importFile(f);
      expect(ctrl.hasDocument, isTrue);
      expect(ctrl.document!.tables.length, 2);
      ctrl.dispose();
    } finally {
      await dir.delete(recursive: true);
    }
  });
}
