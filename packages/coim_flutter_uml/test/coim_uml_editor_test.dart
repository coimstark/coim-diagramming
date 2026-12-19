import 'package:coim_flutter_uml/uml.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimUmlEditor supports diagram switcher and shared model browser', (tester) async {
    final ctrl = CoimUmlController()..createBlankModel(name: 'Platform');
    addTearDown(ctrl.dispose);
    ctrl.modeling.createElement(name: 'User', kind: UmlElementKind.umlClass);

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimUmlEditor(controller: ctrl))));
    await tester.pumpAndSettle();
    expect(find.text('UML Inspector'), findsOneWidget);
    expect(find.text('User'), findsOneWidget);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Inspector'), findsOneWidget);
  });
}
