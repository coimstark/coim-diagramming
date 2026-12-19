import 'package:coim_flutter_mindmap/mindmap.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimMindMapEditor toggles between canvas and outline views', (tester) async {
    final ctrl = CoimMindMapController()..createBlankMindMap(rootTitle: 'Product');
    addTearDown(ctrl.dispose);
    ctrl.modeling.addChildTopic('root', title: 'Growth');
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimMindMapEditor(controller: ctrl))));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Outline View'));
    await tester.pumpAndSettle();
    expect(find.text('Growth'), findsOneWidget);
  });
}
