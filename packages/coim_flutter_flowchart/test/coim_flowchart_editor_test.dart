import 'package:coim_flutter_flowchart/flowchart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimFlowchartEditor adds nodes and supports undo', (tester) async {
    final ctrl = CoimFlowchartController()..createBlankFlowchart();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimFlowchartEditor(controller: ctrl))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decision'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.nodes.length, 1);
    ctrl.undo();
    expect(ctrl.document!.nodes, isEmpty);
  });
}
