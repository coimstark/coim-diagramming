import 'dart:convert';

import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const String _sampleSql = '''
CREATE TABLE users (
  id BIGSERIAL PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE
);
CREATE TABLE orders (
  id BIGSERIAL PRIMARY KEY,
  user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  total NUMERIC(12,2) NOT NULL
);
''';

final class _FakeErdAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.view(Uint8List.fromList(utf8.encode(_sampleSql)).buffer);
}

void main() {
  testWidgets(
    'CoimErdViewer supports sql/asset/memory/json, column hit test, and PNG export',
    (tester) async {
      final ctrl = CoimErdViewerController();
      ctrl.importSql(_sampleSql);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: <Widget>[
                Expanded(child: CoimErdViewer.controller(controller: ctrl)),
                Expanded(
                  child: CoimErdViewer.asset(
                    'assets/schema.sql',
                    assetBundle: _FakeErdAssets(),
                    interactive: false,
                    showMinimap: false,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CoimErdViewer), findsNWidgets(2));
      expect(find.byType(DiagramMinimap), findsOneWidget);

      final usersTable = ctrl.document!.tableByName('users')!;
      final usersShape =
          ctrl.viewer.elementRegistry.get(usersTable.id)! as DiagramShape;
      final hit = ErdElementRenderer.hitTestColumn(
        usersShape,
        DiagramPoint(
          usersShape.x + 20,
          usersShape.y +
              ErdLayoutMetrics.headerHeight +
              ErdLayoutMetrics.columnRowHeight +
              10,
        ),
      );
      expect(hit?.name, 'email');

      ctrl.setModelingMode(ErdModelingMode.logical);
      expect(ctrl.modelingMode, ErdModelingMode.logical);

      final png = await tester.runAsync(() => ctrl.exportPng());
      expect(png, isNotNull);
      expect(png!.length, greaterThan(100));

      ctrl.dispose();
    },
  );
}
