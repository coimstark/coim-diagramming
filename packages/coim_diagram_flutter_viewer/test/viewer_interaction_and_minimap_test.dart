import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DiagramScene buildScene(String prefix) {
    final scene = DiagramScene();
    final root = scene.elementFactory.createRoot(id: '${prefix}_root');
    scene.canvas.addRootElement(root, activate: true);
    scene.canvas.addShape(
      scene.elementFactory.createShape(
        id: '${prefix}_s1',
        x: 60,
        y: 60,
        width: 120,
        height: 60,
        metadata: <String, Object?>{'name': '$prefix One'},
      ),
      root,
    );
    return scene;
  }

  testWidgets(
    'supports multiple independent viewers and noninteractive previews',
    (tester) async {
      final s1 = buildScene('V1');
      final s2 = buildScene('V2');
      DiagramElement? tapped;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: <Widget>[
                Expanded(
                  child: DiagramViewerCanvasWidget(
                    diagramScene: s1,
                    interactive: true,
                    enableSelection: true,
                    onElementTap: (el, _, _) => tapped = el,
                  ),
                ),
                Expanded(
                  child: DiagramViewerCanvasWidget(
                    diagramScene: s2,
                    interactive: false,
                    enableSelection: false,
                    onElementTap: (el, _, _) => tapped = el,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap inside interactive V1 shape
      await tester.tapAt(const Offset(120, 90));
      await tester.pumpAndSettle();
      expect(tapped?.id, 'V1_s1');
      expect(s1.selection.selectedElements.map((e) => e.id), <String>['V1_s1']);
      expect(s2.selection.selectedElements, isEmpty);

      // Tap inside noninteractive V2 preview does not select or fire callback
      tapped = null;
      await tester.tapAt(const Offset(520, 90));
      await tester.pumpAndSettle();
      expect(tapped, isNull);
      expect(s2.selection.selectedElements, isEmpty);

      s1.dispose();
      s2.dispose();
    },
  );

  testWidgets('renders DiagramMinimap and exports PNG off-screen', (
    tester,
  ) async {
    final scene = buildScene('M1');
    final sceneCtrl = DiagramSceneController(scene);
    final viewportCtrl = DiagramViewportController(
      canvas: scene.canvas,
      eventBus: scene.eventBus,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DiagramMinimap(scene: sceneCtrl, viewport: viewportCtrl),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DiagramMinimap), findsOneWidget);

    final bytes = await tester.runAsync(
      () => const DiagramPngExporter().export(
        scene,
        rendererRegistry: DiagramRendererRegistry(),
      ),
    );
    expect(bytes, isNotNull);
    expect(bytes!.length, greaterThan(100));

    viewportCtrl.dispose();
    sceneCtrl.dispose();
    scene.dispose();
  });
}
