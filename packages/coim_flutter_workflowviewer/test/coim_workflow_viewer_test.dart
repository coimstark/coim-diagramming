import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimWorkflowViewer applies execution states', (tester) async {
    final doc = WorkflowDocument(
      id: 'wf_1',
      nodes: [WorkflowNode(id: 'n1', definitionId: 'trigger.webhook', title: 'Webhook')],
    );
    final ctrl = CoimWorkflowViewerController()..importDocument(doc);
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimWorkflowViewer(controller: ctrl))));
    await tester.pumpAndSettle();
    ctrl.applyExecutionState({'n1': const WorkflowExecutionState(status: WorkflowExecutionStatus.succeeded, durationMs: 42)});
    await tester.pumpAndSettle();
    expect(find.text('succeeded (42ms)'), findsOneWidget);
  });
}
