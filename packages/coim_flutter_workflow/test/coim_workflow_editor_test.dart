import 'package:coim_flutter_workflow/workflow.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimWorkflowEditor creates nodes from catalog and renders schema inspector', (tester) async {
    final ctrl = CoimWorkflowController()..createBlankWorkflow();
    addTearDown(ctrl.dispose);
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowEditor(controller: ctrl))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('HTTP Request'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodes.length, 1);
    expect(find.text('Node Inspector'), findsOneWidget);
  });
}
