import 'package:bpmn_example/main.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:coim_flutter_erd/erd.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Coim Studio switches cleanly across standalone viewers and ERD editor', (tester) async {
    tester.view.physicalSize = const Size(1280, 820);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const BpmnExampleApp());
    await tester.pumpAndSettle();

    // Standalone BPMN Viewer mode
    await tester.tap(find.text('BPMN Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);

    // Standalone ERD Viewer mode + SQL dialect switch
    await tester.tap(find.text('ERD Viewer'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimErdViewer), findsOneWidget);
    await tester.tap(find.text('MySQL SaaS Multi-Tenant'));
    await tester.pumpAndSettle();
    expect(find.text('SQLite Event Analytics'), findsOneWidget);

    // Full ERD Editor mode
    await tester.tap(find.text('ERD Editor'));
    await tester.pumpAndSettle();
    expect(find.byType(CoimErdEditor), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
