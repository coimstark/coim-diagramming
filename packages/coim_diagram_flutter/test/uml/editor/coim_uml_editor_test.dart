import 'dart:convert';
import 'dart:typed_data';

import 'package:coim_diagram_flutter/uml_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CoimUmlEditor supports diagram switcher, uncapped palette, search filter, and adaptive inspector', (tester) async {
    final ctrl = CoimUmlController()..createBlankModel(name: 'Platform', initialKind: UmlDiagramKind.activityDiagram);
    addTearDown(ctrl.dispose);
    final events = <UmlDocumentChangeEvent>[];
    final sub = ctrl.changes.listen(events.add);
    addTearDown(sub.cancel);

    for (var i = 1; i <= 25; i++) {
      ctrl.modeling.createElement(name: i == 1 ? 'User' : 'Item$i', kind: UmlElementKind.action);
    }

    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimUmlEditor(controller: ctrl))));
    await tester.pumpAndSettle();

    expect(find.text('UML Inspector'), findsOneWidget);
    expect(find.text('User'), findsOneWidget);
    expect(events, isNotEmpty);

    // Activity diagram has 11 allowed element kinds — verify untruncated palette.
    for (final k in ctrl.rules.allowedElementKinds(UmlDiagramKind.activityDiagram)) {
      expect(find.widgetWithText(OutlinedButton, k.name), findsOneWidget);
    }

    // Model Browser is uncapped (>20 elements).
    expect(find.text('Model Browser (25/25)'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'Item25');
    await tester.pumpAndSettle();
    expect(find.text('Model Browser (1/25)'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Item25'), findsOneWidget);

    // Phone layout shows Inspector button.
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Inspector'), findsOneWidget);
  });

  testWidgets('CoimUmlEditor renders domain-specific inspectors for classifier, non-classifier, sequence, and timing', (tester) async {
    final ctrl = CoimUmlController()..createBlankModel(name: 'Domains');
    addTearDown(ctrl.dispose);
    final cls = ctrl.modeling.createElement(name: 'Order', kind: UmlElementKind.umlClass);
    final actor = ctrl.modeling.createElement(name: 'Customer', kind: UmlElementKind.actor);

    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: CoimUmlEditor(controller: ctrl))));
    await tester.pumpAndSettle();

    // Classifier shows + Attr and + Op.
    ctrl.selectElement(cls.id);
    await tester.pumpAndSettle();
    expect(find.text('+ Attr'), findsOneWidget);
    expect(find.text('+ Op'), findsOneWidget);
    expect(find.text('Remove from diagram'), findsOneWidget);
    expect(find.text('Delete from model'), findsOneWidget);

    // Non-classifier (actor) hides + Attr and + Op.
    ctrl.selectElement(actor.id);
    await tester.pumpAndSettle();
    expect(find.text('+ Attr'), findsNothing);
    expect(find.text('+ Op'), findsNothing);

    // Sequence diagram shows quick + Message creator and combinedFragment operator selector.
    final seqDiag = ctrl.modeling.createDiagram(name: 'Seq', kind: UmlDiagramKind.sequenceDiagram);
    ctrl.modeling.createElement(name: ':Client', kind: UmlElementKind.lifeline, diagramId: seqDiag.id);
    ctrl.modeling.createElement(name: ':API', kind: UmlElementKind.lifeline, diagramId: seqDiag.id);
    final frag = ctrl.modeling.createElement(name: 'Frag', kind: UmlElementKind.combinedFragment, diagramId: seqDiag.id);
    ctrl.selectElement(frag.id);
    await tester.pumpAndSettle();
    expect(find.text('Add Message'), findsOneWidget);
    expect(find.text('Operator'), findsOneWidget);

    await tester.tap(find.text('Add Message'));
    await tester.pumpAndSettle();
    expect(ctrl.model!.diagramById(seqDiag.id)!.edges.length, 1);

    // Timing diagram shows + Interval button and creates interval row.
    final timeDiag = ctrl.modeling.createDiagram(name: 'Timing', kind: UmlDiagramKind.timingDiagram);
    final tl = ctrl.modeling.createElement(name: 'Pump', kind: UmlElementKind.timingTimeline, diagramId: timeDiag.id);
    ctrl.selectElement(tl.id);
    await tester.pumpAndSettle();
    expect(find.text('+ Interval'), findsOneWidget);
    await tester.tap(find.text('+ Interval'));
    await tester.pumpAndSettle();
    expect(ctrl.model!.elementById(tl.id)!.timingIntervals.length, 1);
  });

  testWidgets('CoimUmlEditor supports .blank, .memory, .json, badges clear on reload, and guarded dispose', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: CoimUmlEditor.blank(modelName: 'Fresh', initialKind: UmlDiagramKind.useCaseDiagram)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Use Case (Use Case)'), findsOneWidget);

    final model = UmlModel(
      id: 'm_mem',
      elements: <UmlElement>[UmlElement(id: 'c1', name: 'MemClass', kind: UmlElementKind.umlClass)],
      diagrams: <UmlDiagram>[
        UmlDiagram(id: 'd1', name: 'D1', kind: UmlDiagramKind.classDiagram, nodes: <UmlDiagramNode>[UmlDiagramNode(elementId: 'c1')]),
      ],
    );
    final bytes = Uint8List.fromList(utf8.encode(const UmlJsonCodec().encode(model)));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CoimUmlEditor.memory(bytes)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('MemClass'), findsOneWidget);

    final ctrl = CoimUmlController()..createBlankModel();
    ctrl.modeling.createElement(id: 'x1', name: 'X', kind: UmlElementKind.umlClass);
    ctrl.setBadge('x1', 'NEW');
    expect(ctrl.overlays.entries.length, 1);
    ctrl.importBytes(bytes);
    expect(ctrl.overlays.entries, isEmpty);
    ctrl.dispose();
    ctrl.dispose();
  });
}
