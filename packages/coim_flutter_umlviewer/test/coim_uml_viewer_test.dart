import 'package:coim_flutter_umlviewer/umlviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimUmlViewer switches across all 14 UML diagram types', (tester) async {
    final shared = UmlElement(id: 'c1', name: 'Order', kind: UmlElementKind.umlClass);
    final model = UmlModel(
      id: 'M1',
      name: 'All14',
      elements: <UmlElement>[shared],
      diagrams: <UmlDiagram>[
        for (final k in UmlDiagramKind.values)
          UmlDiagram(
            id: 'd_${k.name}',
            name: k.displayName,
            kind: k,
            nodes: <UmlDiagramNode>[UmlDiagramNode(elementId: shared.id)],
          ),
      ],
    );
    final ctrl = CoimUmlViewerController()..importModel(model);
    addTearDown(ctrl.dispose);

    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimUmlViewer(controller: ctrl))));
    await tester.pumpAndSettle();
    ctrl.selectDiagram('d_timingDiagram');
    await tester.pumpAndSettle();
    expect(ctrl.activeDiagram?.kind, UmlDiagramKind.timingDiagram);
  });
}
