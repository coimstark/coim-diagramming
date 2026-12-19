import 'package:bpmn_example/main.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:coim_flutter_cmmn/cmmn.dart';
import 'package:coim_flutter_dmn/dmn.dart';
import 'package:coim_flutter_erd/erd.dart';
import 'package:coim_flutter_flowchart/flowchart.dart';
import 'package:coim_flutter_mindmap/mindmap.dart';
import 'package:coim_flutter_uml/uml.dart';
import 'package:coim_flutter_workflow/workflow.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Coim Studio switches cleanly across all 8 domains and standalone viewers', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    // Standalone BPMN Viewer
    await tester.tap(find.text('BPMN Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);

    // Standalone ERD Viewer + SQL dialect switch
    await tester.tap(find.text('ERD Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimErdViewer), findsOneWidget);
    await tester.tap(find.text('MySQL SaaS Multi-Tenant'));
    await tester.pumpAndSettle();
    expect(find.text('SQLite Event Analytics'), findsOneWidget);

    // Full ERD Editor
    await tester.tap(find.text('ERD Editor'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimErdEditor), findsOneWidget);

    // DMN 1.3 Studio
    await tester.tap(find.text('DMN'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimDmnEditor), findsOneWidget);

    // CMMN 1.1 Studio
    await tester.tap(find.text('CMMN'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimCmmnEditor), findsOneWidget);

    // UML 2.5 Studio (14 types)
    await tester.tap(find.text('UML (14)'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimUmlEditor), findsOneWidget);

    // Flowchart Studio
    await tester.tap(find.text('Flowchart'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimFlowchartEditor), findsOneWidget);

    // Mind Map Studio
    await tester.tap(find.text('Mind Map'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimMindMapEditor), findsOneWidget);

    // Workflow Studio
    await tester.tap(find.text('Workflow'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimWorkflowEditor), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
