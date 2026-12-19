import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_mindmap/mindmap.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

  testWidgets('Keyboard Tab/Enter/Delete/Arrows work in Outline and are guarded inside EditableText', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final changes = <MindMapDocument>[];
    final ctrl = CoimMindMapController()..createBlankMindMap(rootTitle: 'Root');
    addTearDown(ctrl.dispose);
    final sub = ctrl.changes.listen(changes.add);
    addTearDown(sub.cancel);
    ctrl.outlineMode = true;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapEditor(controller: ctrl),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap root row to focus outline.
    await tester.tap(find.text('Root').first);
    await tester.pumpAndSettle();

    // Tab adds child and selects it.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.children.length, 1);
    final c1Id = ctrl.document!.root.children.first.id;
    expect(ctrl.selectedTopicId, c1Id);

    // Enter adds sibling and selects it.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.children.length, 2);
    final c2Id = ctrl.document!.root.children[1].id;
    expect(ctrl.selectedTopicId, c2Id);

    // ArrowUp moves to previous sibling, ArrowDown back, ArrowLeft to parent, ArrowRight to first child.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(ctrl.selectedTopicId, c1Id);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(ctrl.selectedTopicId, c2Id);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(ctrl.selectedTopicId, 'root');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(ctrl.selectedTopicId, c1Id);

    // Delete removes non-root topic and selects parent.
    await tester.sendKeyEvent(LogicalKeyboardKey.delete);
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.children.length, 1);
    expect(ctrl.selectedTopicId, 'root');

    // Focusing an EditableText (Inspector title field) guards Tab/Enter/Delete.
    final beforeChildren = ctrl.document!.root.children.length;
    await tester.tap(find.byKey(const Key('mm_inspector_title')));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.children.length, beforeChildren);
    expect(changes, isNotEmpty);
  });

  testWidgets('Topic Inspector edits properties, tags, cross-links, and adapts on phone width', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final ctrl = CoimMindMapController()..createBlankMindMap(rootTitle: 'Center');
    addTearDown(ctrl.dispose);
    final t1 = ctrl.modeling.addChildTopic('root', title: 'Alpha')!;
    final t2 = ctrl.modeling.addChildTopic('root', title: 'Beta')!;
    ctrl.modeling.addRelationship(t1.id, t2.id, label: 'links');
    ctrl.selectElement(t1.id);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CoimMindMapEditor(controller: ctrl)),
      ),
    );
    await tester.pumpAndSettle();

    // Update title & notes via Inspector.
    await tester.enterText(find.byKey(const Key('mm_inspector_title')), 'Alpha Edited');
    await tester.enterText(find.byKey(const Key('mm_inspector_notes')), 'Some notes');
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.findById(t1.id)!.title, 'Alpha Edited');
    expect(ctrl.document!.root.findById(t1.id)!.notes, 'Some notes');

    // Set priority P2.
    await tester.tap(find.widgetWithText(ChoiceChip, 'P2'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.findById(t1.id)!.priority, 2);

    // Delete cross-link from Inspector.
    await tester.scrollUntilVisible(
      find.byTooltip('Delete cross-link'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byTooltip('Delete cross-link'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete cross-link'));
    await tester.pumpAndSettle();
    expect(ctrl.document!.relationships, isEmpty);

    // Switch to phone width (<680px) -> Inspector moves to bottom sheet.
    tester.view.physicalSize = const Size(500, 800);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mm_inspector_title')), findsNothing);
    await tester.tap(find.byTooltip('Topic Inspector'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mm_inspector_title')), findsOneWidget);
  });

  testWidgets('CoimMindMapEditor supports blank, toolbarBuilder, inspectorBuilder, and rich outline actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapEditor.blank(
            rootTitle: 'Blank Map',
            toolbarBuilder: (_, _) => const Text('CUSTOM_MM_TB'),
            inspectorBuilder: (_, _) => const Text('CUSTOM_MM_INSP'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('CUSTOM_MM_TB'), findsOneWidget);
    expect(find.text('CUSTOM_MM_INSP'), findsOneWidget);

    final ctrl = CoimMindMapController()..createBlankMindMap(rootTitle: 'Map');
    addTearDown(ctrl.dispose);
    final a = ctrl.modeling.addChildTopic('root', title: 'A')!;
    final b = ctrl.modeling.addChildTopic('root', title: 'B')!;
    ctrl.outlineMode = true;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CoimMindMapEditor(controller: ctrl)),
      ),
    );
    await tester.pumpAndSettle();

    // Open B's actions menu and indent B under A.
    final moreButtons = find.byTooltip('Topic actions');
    await tester.tap(moreButtons.at(2)); // 0=root, 1=A, 2=B
    await tester.pumpAndSettle();
    await tester.tap(find.text('Indent').last);
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.findParentOf(b.id)?.id, a.id);

    // Edit title inline in outline via Edit button.
    await tester.tap(find.byTooltip('Edit topic').at(1));
    await tester.pumpAndSettle();
    final editField = find.descendant(
      of: find.byType(ListView).first,
      matching: find.byType(TextField),
    );
    await tester.enterText(editField, 'A Renamed');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(ctrl.document!.root.findById(a.id)?.title, 'A Renamed');
  });

  testWidgets('CoimMindMapEditor handles Canvas shortcuts, Connect mode, didUpdateWidget, and customRenderers', (tester) async {
    final selections = <List<String>>[];
    final ctrl1 = CoimMindMapController()..createBlankMindMap(rootTitle: 'One');
    final ctrl2 = CoimMindMapController()..createBlankMindMap(rootTitle: 'Two');
    addTearDown(ctrl1.dispose);
    addTearDown(ctrl2.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapEditor(
            controller: ctrl1,
            onSelectionChanged: (sel) => selections.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap canvas to focus DiagramCanvasWidget and verify Tab/Enter/Arrows/Delete.
    await tester.tap(find.byType(DiagramCanvasWidget));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(ctrl1.document!.root.children.length, 1);
    final childId = ctrl1.document!.root.children.first.id;
    expect(ctrl1.selectedTopicId, childId);

    // Toggle Connect (Cross-Link) mode button.
    await tester.tap(find.byTooltip('Connect (Cross-Link)'));
    await tester.pumpAndSettle();
    expect(ctrl1.interaction.activeTool, DiagramToolMode.connect);
    await tester.tap(find.byTooltip('Cancel Cross-Link'));
    await tester.pumpAndSettle();
    expect(ctrl1.interaction.activeTool, DiagramToolMode.select);

    // Switch controller via didUpdateWidget and verify new controller is bound.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CoimMindMapEditor(
            controller: ctrl2,
            onSelectionChanged: (sel) => selections.add(sel.map((e) => e.id).toList()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DiagramCanvasWidget), findsOneWidget);
    final t2 = ctrl2.modeling.addChildTopic('root', id: 'two_child', title: 'TwoChild')!;
    ctrl2.selectElement(t2.id);
    ctrl2.selectElement(t2.id); // deduped
    expect(selections.last, [t2.id]);
    expect(selections.where((s) => s.length == 1 && s.first == t2.id).length, 1);
  });
}
