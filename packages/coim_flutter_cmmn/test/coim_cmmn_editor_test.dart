import 'package:coim_flutter_cmmn/cmmn.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimCmmnEditor supports desktop and phone editing', (tester) async {
    final ctrl = CoimCmmnController()..createBlankCase(name: 'Support Case');
    addTearDown(ctrl.dispose);
    final stg = ctrl.modeling.createStage(name: 'Triage');
    ctrl.modeling.createTask(name: 'Investigate', parentStageId: stg.id);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimCmmnEditor(controller: ctrl))));
    await tester.pumpAndSettle();
    expect(find.text('Case Inspector'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Inspector'), findsOneWidget);
  });
}
