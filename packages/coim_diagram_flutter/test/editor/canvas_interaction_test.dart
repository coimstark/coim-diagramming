import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingRenderer extends DiagramElementRenderer {
  _RecordingRenderer();

  final Set<String> paintedShapeIds = <String>{};

  @override
  int get priority => 2000;

  @override
  bool canRender(DiagramElement element) => element.id == 'Shape_A';

  @override
  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {
    paintedShapeIds.add(shape.id);
    canvas.drawRect(
      Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height),
      Paint()..color = const Color(0xFFDBEAFE),
    );
  }
}

Diagram _buildSampleDiagram() {
  final diagram = Diagram();
  final root = diagram.elementFactory.createRoot(id: 'Root_1');
  diagram.canvas.setRootElement(root);

  diagram.modeling.createShape(
    diagram.elementFactory.createShape(
      id: 'Shape_A',
      width: 100,
      height: 80,
      metadata: <String, Object?>{'name': 'Task Alpha'},
    ),
    const DiagramPoint(150, 140),
    root,
  );
  diagram.modeling.createShape(
    diagram.elementFactory.createShape(
      id: 'Shape_B',
      width: 100,
      height: 80,
      metadata: <String, Object?>{'name': 'Task Beta'},
    ),
    const DiagramPoint(370, 140),
    root,
  );

  return diagram;
}

Widget _wrapCanvas(Widget child) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: SizedBox(width: 800, height: 600, child: child),
  );
}

void main() {
  testWidgets(
    'tap selects, Shift+tap multi-selects, empty tap clears, custom renderer & overlays work',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final recorder = _RecordingRenderer();
      final registry = DiagramRendererRegistry(initialRenderers: [recorder]);
      final overlayCtrl = DiagramOverlayController();
      overlayCtrl.add(
        DiagramOverlayEntry(
          id: 'badge_1',
          elementId: 'Shape_A',
          builder: (_, id) => Text('Badge-$id'),
        ),
      );

      final tapped = <String>[];
      await tester.pumpWidget(
        _wrapCanvas(
          DiagramCanvasWidget(
            diagram: diagram,
            rendererRegistry: registry,
            overlayController: overlayCtrl,
            onElementTap: (el) => tapped.add(el.id),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(recorder.paintedShapeIds, contains('Shape_A'));
      expect(find.text('Badge-Shape_A'), findsOneWidget);

      // Tap Shape_A center (150, 140)
      await tester.tapAt(const Offset(150, 140));
      await tester.pump();
      expect(diagram.selection.selectedElements.map((e) => e.id), ['Shape_A']);
      expect(tapped, ['Shape_A']);

      // Hold Shift and tap Shape_B (370, 140)
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tapAt(const Offset(370, 140));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(diagram.selection.selectedElements.map((e) => e.id), [
        'Shape_A',
        'Shape_B',
      ]);

      // Tap empty canvas (20, 20)
      await tester.tapAt(const Offset(20, 20));
      await tester.pump();
      expect(diagram.selection.selectedElements, isEmpty);

      // Semantics node present
      expect(find.bySemanticsLabel('Task Alpha'), findsOneWidget);

      overlayCtrl.dispose();
      diagram.dispose();
    },
  );

  testWidgets(
    'mouse drag moves shape cleanly and undo restores original bounds',
    (tester) async {
      final diagram = _buildSampleDiagram();
      await tester.pumpWidget(
        _wrapCanvas(DiagramCanvasWidget(diagram: diagram)),
      );
      await tester.pumpAndSettle();

      final shapeA = diagram.elementRegistry.get('Shape_A')! as DiagramShape;
      final initialBounds = shapeA.bounds;

      final g = await tester.startGesture(
        const Offset(150, 140),
        kind: PointerDeviceKind.mouse,
      );
      await g.moveBy(const Offset(60, 40));
      await g.up();
      await tester.pump();

      expect(shapeA.bounds.x, greaterThan(initialBounds.x + 40));
      expect(shapeA.bounds.y, greaterThan(initialBounds.y + 20));

      diagram.commandStack.undo();
      await tester.pump();
      expect(shapeA.bounds, initialBounds);

      diagram.dispose();
    },
  );

  testWidgets(
    'touch drag pans unselected canvas, drags selected shape, and two-finger pinch zooms',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final viewport = DiagramViewportController(
        canvas: diagram.canvas,
        eventBus: diagram.eventBus,
      );
      await tester.pumpWidget(
        _wrapCanvas(
          DiagramCanvasWidget(diagram: diagram, viewportController: viewport),
        ),
      );
      await tester.pumpAndSettle();

      final shapeA = diagram.elementRegistry.get('Shape_A')! as DiagramShape;
      final startBounds = shapeA.bounds;

      // Dragging an unselected shape via touch pans the canvas instead of mutating graph
      final panTouch = await tester.startGesture(
        const Offset(150, 140),
        kind: PointerDeviceKind.touch,
      );
      await panTouch.moveBy(const Offset(45, 25));
      await panTouch.up();
      await tester.pump();

      expect(viewport.pan.dx, closeTo(45, 1.0));
      expect(shapeA.bounds, startBounds);

      viewport.reset();
      await tester.pump();

      // Select via touch tap, then drag moves shape!
      await tester.tapAt(const Offset(150, 140));
      await tester.pump(const Duration(milliseconds: 500));
      expect(diagram.selection.isSelected(shapeA), isTrue);

      final moveTouch = await tester.startGesture(
        const Offset(150, 140),
        kind: PointerDeviceKind.touch,
      );
      await moveTouch.moveBy(const Offset(50, 30));
      await moveTouch.up();
      await tester.pump();
      expect(shapeA.bounds.x, greaterThan(startBounds.x + 30));

      // Two-finger pinch out zooms in without moving shapes
      final beforePinchZoom = viewport.zoom;
      final boundsBeforePinch = shapeA.bounds;
      final f1 = await tester.startGesture(
        const Offset(300, 300),
        kind: PointerDeviceKind.touch,
      );
      final f2 = await tester.startGesture(
        const Offset(400, 300),
        kind: PointerDeviceKind.touch,
      );
      await f1.moveBy(const Offset(-40, 0));
      await f2.moveBy(const Offset(40, 0));
      await f1.up();
      await f2.up();
      await tester.pump();

      expect(viewport.zoom, greaterThan(beforePinchZoom));
      expect(shapeA.bounds, boundsBeforePinch);

      viewport.dispose();
      diagram.dispose();
    },
  );

  testWidgets('zoom-independent resize handle works even at 0.25x zoom', (
    tester,
  ) async {
    final diagram = _buildSampleDiagram();
    final viewport = DiagramViewportController(
      canvas: diagram.canvas,
      eventBus: diagram.eventBus,
      initialZoom: 0.25,
    );
    await tester.pumpWidget(
      _wrapCanvas(
        DiagramCanvasWidget(diagram: diagram, viewportController: viewport),
      ),
    );
    await tester.pumpAndSettle();

    final shapeA = diagram.elementRegistry.get('Shape_A')! as DiagramShape;
    diagram.selection.select(shapeA);
    await tester.pump();

    // Bottom-right corner of Shape_A in screen coords at zoom=0.25:
    // Shape_A bounds = (100, 100, 100, 80) -> bottomRight = (200, 180) * 0.25 = (50, 45)
    final handleScreen = viewport.diagramToScreen(shapeA.bounds.bottomRight);
    final g = await tester.startGesture(
      handleScreen,
      kind: PointerDeviceKind.touch,
    );
    await g.moveBy(const Offset(25, 20)); // +100x80 diagram units at 0.25 zoom!
    await g.up();
    await tester.pump();

    expect(shapeA.bounds.width, closeTo(200, 15));
    expect(shapeA.bounds.height, closeTo(160, 15));

    viewport.dispose();
    diagram.dispose();
  });

  testWidgets(
    'double-tap launches direct edit, long-press fires context menu, lasso/connect/keyboard work',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final interaction = DiagramInteractionController(
        diagram: diagram,
        scene: DiagramSceneController(diagram),
        viewport: DiagramViewportController(
          canvas: diagram.canvas,
          eventBus: diagram.eventBus,
        ),
      );

      String? contextMenuId;
      String? committedText;
      await tester.pumpWidget(
        _wrapCanvas(
          DiagramCanvasWidget(
            diagram: diagram,
            sceneController: interaction.scene,
            viewportController: interaction.viewport,
            interactionController: interaction,
            onElementContextMenu: (el, _) => contextMenuId = el.id,
            onCommitDirectEdit: (el, next) {
              committedText = '${el.id}:$next';
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Double-tap Shape_A opens inline EditableText and commits on Enter
      await tester.tapAt(const Offset(150, 140));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(150, 140));
      await tester.pump();
      expect(find.byType(EditableText), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Updated Name');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(committedText, 'Shape_A:Updated Name');

      // Long-press on Shape_B triggers context menu callback
      final lp = await tester.startGesture(
        const Offset(370, 140),
        kind: PointerDeviceKind.touch,
      );
      await tester.pump(const Duration(milliseconds: 500));
      await lp.up();
      await tester.pump();
      expect(contextMenuId, 'Shape_B');

      // Connect tool connects Shape_A -> Shape_B
      interaction.setTool(DiagramToolMode.connect);
      final cg = await tester.startGesture(
        const Offset(150, 140),
        kind: PointerDeviceKind.mouse,
      );
      await cg.moveTo(const Offset(370, 140));
      await cg.up();
      await tester.pump();
      expect(
        diagram.elementRegistry.getAll().whereType<DiagramConnection>(),
        hasLength(1),
      );

      // Lasso selects both shapes
      interaction.setTool(DiagramToolMode.lasso);
      final lg = await tester.startGesture(
        const Offset(50, 50),
        kind: PointerDeviceKind.mouse,
      );
      await lg.moveTo(const Offset(500, 300));
      await lg.up();
      await tester.pump();
      expect(
        diagram.selection.selectedElements.whereType<DiagramShape>(),
        hasLength(2),
      );

      // Delete key deletes selection, Ctrl+Z restores it!
      await tester.sendKeyDownEvent(LogicalKeyboardKey.delete);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.delete);
      await tester.pump();
      expect(
        diagram.elementRegistry.getAll().whereType<DiagramShape>().where(
          (s) => !s.isRoot,
        ),
        isEmpty,
      );

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(
        diagram.elementRegistry.getAll().whereType<DiagramShape>().where(
          (s) => !s.isRoot,
        ),
        hasLength(2),
      );

      interaction.viewport.dispose();
      interaction.scene.dispose();
      interaction.dispose();
      diagram.dispose();
    },
  );

  testWidgets(
    'selection change bumps interactionRevision without rebuilding scene',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final scene = DiagramSceneController(diagram);
      await tester.pumpWidget(
        _wrapCanvas(
          DiagramCanvasWidget(diagram: diagram, sceneController: scene),
        ),
      );
      await tester.pumpAndSettle();

      final sceneRevBefore = scene.sceneRevision.value;
      final interRevBefore = scene.interactionRevision.value;

      diagram.selection.select(diagram.elementRegistry.get('Shape_A')!);
      await tester.pump();

      expect(scene.sceneRevision.value, sceneRevBefore);
      expect(scene.interactionRevision.value, greaterThan(interRevBefore));

      scene.dispose();
      diagram.dispose();
    },
  );

  testWidgets(
    'edge AutoScroll pans viewport during shape drag near viewport boundary',
    (tester) async {
      final diagram = _buildSampleDiagram();
      diagram.autoScroll.config = const AutoScrollConfig(
        thresholdIn: 30.0,
        step: 15.0,
        interval: Duration(milliseconds: 20),
      );
      final viewport = DiagramViewportController(
        canvas: diagram.canvas,
        eventBus: diagram.eventBus,
      );
      await tester.pumpWidget(
        _wrapCanvas(
          DiagramCanvasWidget(diagram: diagram, viewportController: viewport),
        ),
      );
      await tester.pumpAndSettle();

      final panBefore = viewport.pan;
      final g = await tester.startGesture(
        const Offset(150, 140),
        kind: PointerDeviceKind.mouse,
      );
      // Drag near right edge (x=790 out of 800) to trigger edge auto-scroll.
      await g.moveTo(const Offset(790, 140));
      await tester.pump(const Duration(milliseconds: 90));
      await g.up();
      await tester.pump();

      expect(diagram.autoScroll.isScrolling, isFalse);
      expect(viewport.pan.dx, lessThan(panBefore.dx));

      viewport.dispose();
      diagram.dispose();
    },
  );

  testWidgets(
    'KeepSelectionVisible scrolls to keep selected shape visible on viewport shrink',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final shapeB = diagram.elementRegistry.get('Shape_B')! as DiagramShape;
      final viewport = DiagramViewportController(
        canvas: diagram.canvas,
        eventBus: diagram.eventBus,
      );
      final scene = DiagramSceneController(diagram);

      var boxSize = const Size(800, 560);
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: <Widget>[
                  SizedBox(
                    width: boxSize.width,
                    height: boxSize.height,
                    child: DiagramCanvasWidget(
                      diagram: diagram,
                      sceneController: scene,
                      viewportController: viewport,
                    ),
                  ),
                  GestureDetector(
                    key: const ValueKey<String>('shrink_btn'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => boxSize = const Size(140, 140)),
                    child: const SizedBox(width: 40, height: 24),
                  ),
                ],
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      // Select Shape_B at (320..420, 100..180), wait past 300ms debounce.
      diagram.selection.select(shapeB);
      await tester.pump(const Duration(milliseconds: 350));
      expect(diagram.keepSelectionVisible.selectionWasVisible, isTrue);

      // Shrink viewport to 140x140 so Shape_B falls outside without scrolling.
      await tester.tap(find.byKey(const ValueKey<String>('shrink_btn')));
      await tester.pumpAndSettle();

      expect(viewport.visibleDiagramRect.intersects(shapeB.bounds), isTrue);

      scene.dispose();
      viewport.dispose();
      diagram.dispose();
    },
  );

  testWidgets(
    'drag reparents shape into container and undo restores previous parent',
    (tester) async {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'Root_1');
      diagram.canvas.setRootElement(root);

      final container = diagram.modeling.createShape(
        diagram.elementFactory.createShape(
          id: 'Box_1',
          width: 240,
          height: 200,
        ),
        const DiagramPoint(480, 200),
        root,
      );
      final leaf = diagram.modeling.createShape(
        diagram.elementFactory.createShape(id: 'Leaf_1', width: 80, height: 60),
        const DiagramPoint(100, 120),
        root,
      );

      await tester.pumpWidget(
        _wrapCanvas(DiagramCanvasWidget(diagram: diagram)),
      );
      await tester.pumpAndSettle();

      expect(leaf.parent, root);

      final g = await tester.startGesture(
        const Offset(100, 120),
        kind: PointerDeviceKind.mouse,
      );
      await g.moveTo(const Offset(480, 200));
      await g.up();
      await tester.pump();

      expect(leaf.parent, container);

      diagram.commandStack.undo();
      await tester.pump();
      expect(leaf.parent, root);

      diagram.dispose();
    },
  );

  testWidgets(
    'dragging connection endpoint reconnects target and dragging midpoint adds bendpoint',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final root = diagram.canvas.rootElement!;
      final shapeC = diagram.modeling.createShape(
        diagram.elementFactory.createShape(
          id: 'Shape_C',
          width: 100,
          height: 80,
        ),
        const DiagramPoint(370, 320),
        root,
      );
      final shapeA = diagram.elementRegistry.get('Shape_A')! as DiagramShape;
      final shapeB = diagram.elementRegistry.get('Shape_B')! as DiagramShape;
      final conn = diagram.modeling.connect(shapeA, shapeB);

      await tester.pumpWidget(
        _wrapCanvas(DiagramCanvasWidget(diagram: diagram)),
      );
      await tester.pumpAndSettle();

      diagram.selection.select(conn);
      await tester.pump();

      // Drag midpoint to insert a new bendpoint
      final beforeCount = conn.waypoints.length;
      final wp0 = conn.waypoints.first;
      final wp1 = conn.waypoints[1];
      final midScreen = Offset((wp0.x + wp1.x) / 2, (wp0.y + wp1.y) / 2);
      final midDrag = await tester.startGesture(
        midScreen,
        kind: PointerDeviceKind.mouse,
      );
      await midDrag.moveBy(const Offset(0, -40));
      await midDrag.up();
      await tester.pump();
      expect(conn.waypoints.length, beforeCount + 1);

      // Drag last waypoint onto Shape_C center (370, 320) to reconnect target
      final lastWp = conn.waypoints.last;
      final endDrag = await tester.startGesture(
        Offset(lastWp.x, lastWp.y),
        kind: PointerDeviceKind.mouse,
      );
      await endDrag.moveTo(const Offset(370, 320));
      await endDrag.up();
      await tester.pump();
      expect(conn.target, shapeC);

      diagram.dispose();
    },
  );

  testWidgets(
    'F2 direct edits, Ctrl+D duplicates, Tab cycles selection & Semantics exposes connections',
    (tester) async {
      final diagram = _buildSampleDiagram();
      final shapeA = diagram.elementRegistry.get('Shape_A')! as DiagramShape;
      final shapeB = diagram.elementRegistry.get('Shape_B')! as DiagramShape;
      diagram.modeling.connect(shapeA, shapeB);

      String? edited;
      await tester.pumpWidget(
        _wrapCanvas(
          DiagramCanvasWidget(
            diagram: diagram,
            onCommitDirectEdit: (el, v) => edited = '${el.id}:$v',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Focus canvas and Tab through elements
      await tester.tapAt(const Offset(20, 20));
      await tester.pump();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(diagram.selection.selectedElements, hasLength(1));

      // Select Shape_A, press F2 to launch direct editor and press Enter to commit
      diagram.selection.select(shapeA);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.f2);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.f2);
      await tester.pump();
      expect(find.byType(EditableText), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'Renamed Alpha');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(edited, 'Shape_A:Renamed Alpha');

      // Ctrl+D duplicates Shape_A
      diagram.selection.select(shapeA);
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(
        diagram.elementRegistry.getAll().whereType<DiagramShape>().where(
          (s) => !s.isRoot,
        ),
        hasLength(3),
      );

      // Semantics exposes straight horizontal connection
      expect(find.bySemanticsLabel(RegExp('connection')), findsOneWidget);

      diagram.dispose();
    },
  );

  testWidgets('Ctrl+D and Ctrl+C/Ctrl+V preserve nested container parent', (
    tester,
  ) async {
    final diagram = Diagram();
    final root = diagram.elementFactory.createRoot(id: 'Root_Nested');
    diagram.canvas.setRootElement(root);

    final container = diagram.modeling.createShape(
      diagram.elementFactory.createShape(id: 'Lane_1', width: 420, height: 260),
      const DiagramPoint(260, 180),
      root,
    );
    final child = diagram.modeling.createShape(
      diagram.elementFactory.createShape(
        id: 'Task_InLane',
        width: 100,
        height: 80,
      ),
      const DiagramPoint(180, 160),
      container,
    );

    await tester.pumpWidget(_wrapCanvas(DiagramCanvasWidget(diagram: diagram)));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(180, 160));
    await tester.pump();
    diagram.selection.select(child);
    await tester.pump();

    // Ctrl+D duplicates inside container (not root)
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyD);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(diagram.selection.selectedElements, hasLength(1));
    final dup = diagram.selection.selectedElements.single;
    expect(dup.id, isNot(child.id));
    expect(dup.parent, equals(container));

    // Ctrl+C / Ctrl+V also pastes inside container
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyC);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyV);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();

    expect(diagram.selection.selectedElements, hasLength(1));
    final pasted = diagram.selection.selectedElements.single;
    expect(pasted.id, isNot(dup.id));
    expect(pasted.parent, equals(container));

    diagram.dispose();
  });
}
