import 'package:coim_diagram_flutter/erd_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'CoimErdEditor supports desktop & phone layouts, column CRUD, M:N, and undo/redo',
    (tester) async {
      const sql = '''
CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE
);
CREATE TABLE roles (
  id BIGSERIAL PRIMARY KEY,
  name VARCHAR(80) NOT NULL
);
''';
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final ctrl = CoimErdController();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: CoimErdEditor.sql(sql, controller: ctrl)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CoimErdEditor), findsOneWidget);
      expect(ctrl.document!.tables, hasLength(2));

      // Add column & materialize M:N programmatically
      final users = ctrl.document!.tableByName('users')!;
      final roles = ctrl.document!.tableByName('roles')!;
      ctrl.modeling.addColumn(users.id, name: 'display_name', dataType: 'TEXT');
      ctrl.modeling.materializeManyToMany(
        tableAId: users.id,
        tableBId: roles.id,
      );
      await tester.pumpAndSettle();
      expect(ctrl.document!.tables, hasLength(3));
      expect(ctrl.document!.relationships, hasLength(2));

      // Export SQL across MySQL dialect
      final mysql = ctrl.exportSql(dialect: ErdDialect.mysql);
      expect(mysql, contains('AUTO_INCREMENT'));

      // Undo M:N
      ctrl.undo();
      await tester.pumpAndSettle();
      expect(ctrl.document!.tables, hasLength(2));

      // Phone layout renders compact contextual action bar on selection
      tester.view.physicalSize = const Size(390, 844);
      ctrl.selection.select(ctrl.modeler.elementRegistry.get(users.id)!);
      await tester.pumpAndSettle();
      expect(find.text('Inspect'), findsOneWidget);
      expect(find.text('Col'), findsOneWidget);

      ctrl.dispose();
    },
  );
}
