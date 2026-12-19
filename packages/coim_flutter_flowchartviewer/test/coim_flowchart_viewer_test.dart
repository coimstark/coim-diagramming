import 'package:coim_flutter_flowchartviewer/flowchartviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimFlowchartViewer renders Mermaid diagram', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoimFlowchartViewer.mermaid('flowchart TD\n  A(["Start"]) --> B{"OK?"}\n  B -->|Yes| C["Done"]'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CoimFlowchartViewer), findsOneWidget);
  });
}
