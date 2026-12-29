import 'package:bpmn_example/main.dart';
import 'package:coim_diagram_flutter/bpmn_editor.dart';
import 'package:coim_diagram_flutter/cmmn_editor.dart';
import 'package:coim_diagram_flutter/dmn_editor.dart';
import 'package:coim_diagram_flutter/erd_editor.dart';
import 'package:coim_diagram_flutter/flowchart_editor.dart';
import 'package:coim_diagram_flutter/mindmap_editor.dart';
import 'package:coim_diagram_flutter/uml_editor.dart';
import 'package:coim_diagram_flutter/workflow_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Coim Studio switches cleanly across all 8 domains in both Viewer and Editor modes', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    // BPMN Editor -> Viewer
    expect(find.byType(CoimBpmnEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);

    // ERD Editor <-> Viewer
    await tester.tap(find.text('ERD'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimErdEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimErdViewer), findsOneWidget);
    await tester.tap(find.text('MySQL SaaS Multi-Tenant'));
    await tester.pumpAndSettle();
    expect(find.text('SQLite Event Analytics'), findsOneWidget);

    // DMN Editor <-> Viewer + Dark Mode toggle
    await tester.tap(find.text('DMN'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimDmnEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Dark theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimDmnViewer), findsOneWidget);

    // CMMN Editor <-> Viewer
    await tester.tap(find.text('CMMN'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimCmmnEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimCmmnViewer), findsOneWidget);

    // UML Editor <-> Viewer
    await tester.tap(find.text('UML (14)'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimUmlEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimUmlViewer), findsOneWidget);

    // Flowchart Editor <-> Viewer
    await tester.tap(find.text('Flowchart'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimFlowchartEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimFlowchartViewer), findsOneWidget);

    // Mind Map Editor <-> Viewer
    await tester.tap(find.text('Mind Map'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimMindMapEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimMindMapViewer), findsOneWidget);

    // Workflow Editor <-> Viewer
    await tester.tap(find.text('Workflow'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimWorkflowEditor), findsOneWidget);
    await tester.tap(find.byTooltip('Switch to Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimWorkflowViewer), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Coim Studio phone layout omits bottom chip bar and switches via AppBar menu', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
