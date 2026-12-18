import 'package:diagram_core/diagram_core.dart';
import 'package:diagram_flutter/diagram_flutter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DiagramViewportController', () {
    test('round-trips coordinate transforms and preserves zoom focal point',
        () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'Root_1');
      diagram.canvas.setRootElement(root);

      final viewport = DiagramViewportController(
        canvas: diagram.canvas,
        eventBus: diagram.eventBus,
      );
      viewport.setViewportSize(const Size(800, 600));

      const screenFocal = Offset(320, 240);
      final diagramBefore = viewport.screenToDiagram(screenFocal);

      viewport.zoomAt(2.0, screenFocal);
      expect(viewport.zoom, 2.0);
      final screenAfter = viewport.diagramToScreen(diagramBefore);
      expect(screenAfter.dx, closeTo(screenFocal.dx, 0.001));
      expect(screenAfter.dy, closeTo(screenFocal.dy, 0.001));

      viewport.panBy(const Offset(50, -30));
      final p = viewport.diagramToScreen(const DiagramPoint(100, 50));
      final back = viewport.screenToDiagram(p);
      expect(back.x, closeTo(100, 0.001));
      expect(back.y, closeTo(50, 0.001));

      // Bidirectional sync from DiagramCanvas
      diagram.canvas.zoom(1.25);
      expect(viewport.zoom, closeTo(1.25, 0.001));

      viewport.dispose();
      diagram.dispose();
    });

    test('zoomToFit frames all elements inside viewport cleanly', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'Root_1');
      diagram.canvas.setRootElement(root);
      diagram.modeling.createShape(
        diagram.elementFactory.createShape(id: 'A', width: 100, height: 80),
        const DiagramPoint(500, 500),
        root,
      );
      diagram.modeling.createShape(
        diagram.elementFactory.createShape(id: 'B', width: 100, height: 80),
        const DiagramPoint(900, 700),
        root,
      );

      final viewport = DiagramViewportController(
        canvas: diagram.canvas,
        eventBus: diagram.eventBus,
      );
      viewport.setViewportSize(const Size(800, 600));
      final scale = viewport.zoomToFit();

      expect(scale, greaterThan(0));
      final visible = viewport.visibleDiagramRect;
      expect(visible.containsRect(const DiagramRect(450, 460, 100, 80)), isTrue);
      expect(visible.containsRect(const DiagramRect(850, 660, 100, 80)), isTrue);

      viewport.dispose();
      diagram.dispose();
    });
  });

  group('DiagramRenderCache & DiagramSceneController', () {
    test('evicts LRU entries beyond max capacity and resolves LOD tiers', () {
      expect(resolveDiagramLod(0.25), DiagramLodLevel.overview);
      expect(resolveDiagramLod(0.8), DiagramLodLevel.normal);
      expect(resolveDiagramLod(1.5), DiagramLodLevel.detailed);

      final cache = DiagramRenderCache(maxPaths: 3, maxTextPainters: 2);
      cache.getOrCreatePath('p1', Path.new);
      cache.getOrCreatePath('p2', Path.new);
      cache.getOrCreatePath('p3', Path.new);
      // Touch p1 so p2 becomes LRU
      cache.getOrCreatePath('p1', Path.new);
      cache.getOrCreatePath('p4', Path.new);
      expect(cache.pathCount, 3);

      for (var i = 0; i < 4; i++) {
        cache.getOrCreateTextPainter(
          'el$i::lbl',
          () => TextPainter(
            text: TextSpan(text: 'Text $i'),
            textDirection: TextDirection.ltr,
          )..layout(),
        );
      }
      expect(cache.textPainterCount, 2);

      cache.evictByPrefix('el3::');
      expect(cache.textPainterCount, 1);
      cache.clear();
      expect(cache.pathCount, 0);
      expect(cache.textPainterCount, 0);
    });

    test('SpatialIndex viewport culling skips hidden & offscreen elements', () {
      final diagram = Diagram();
      final root = diagram.elementFactory.createRoot(id: 'Root_1');
      diagram.canvas.setRootElement(root);

      final scene = DiagramSceneController(diagram);
      final sNear = diagram.modeling.createShape(
        diagram.elementFactory.createShape(id: 'Near', width: 100, height: 80),
        const DiagramPoint(100, 100),
        root,
      );
      final sFar = diagram.modeling.createShape(
        diagram.elementFactory.createShape(id: 'Far', width: 100, height: 80),
        const DiagramPoint(2500, 2500),
        root,
      );
      final sHidden = diagram.modeling.createShape(
        diagram.elementFactory.createShape(id: 'Hidden', width: 80, height: 60),
        const DiagramPoint(120, 120),
        root,
      );
      sHidden.hidden = true;
      scene.rebuildScene();

      final hits = scene.queryVisible(const DiagramRect(0, 0, 400, 400));
      expect(hits, contains(sNear));
      expect(hits, isNot(contains(sFar)));
      expect(hits, isNot(contains(sHidden)));

      scene.dispose();
      diagram.dispose();
    });
  });
}
