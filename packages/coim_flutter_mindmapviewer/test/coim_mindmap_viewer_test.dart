import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimMindMapViewer renders markdown mind map', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: CoimMindMapViewer.markdown('# Launch\n- Core\n  - DMN\n- Docs'))),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CoimMindMapViewer), findsOneWidget);
  });
}
