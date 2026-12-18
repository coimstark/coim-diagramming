import 'dart:math';

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:test/test.dart';

void main() {
  group('Geometry & SpatialIndex', () {
    test('computes orientation and midpoints accurately', () {
      const a = DiagramRect(100, 100, 100, 80);
      const b = DiagramRect(300, 100, 100, 80);
      expect(getOrientation(a, b), RelativeOrientation.left);
      expect(getOrientation(b, a), RelativeOrientation.right);

      const above = DiagramRect(100, 0, 100, 50);
      expect(getOrientation(above, a), RelativeOrientation.top);
      expect(getOrientation(a, above), RelativeOrientation.bottom);

      expect(a.mid, const DiagramPoint(150, 140));
      expect(
        getConnectionMid(const [
          DiagramPoint(0, 0),
          DiagramPoint(100, 0),
          DiagramPoint(100, 100),
        ]),
        const DiagramPoint(100, 0),
      );
    });

    test('computes segment intersections for rect, roundedRect, circle, diamond, polygon', () {
      const rect = DiagramRect(100, 100, 100, 80);
      final rectHits = intersectSegmentWithRect(
        const DiagramPoint(150, 140),
        const DiagramPoint(300, 140),
        rect,
      );
      expect(rectHits.single, const DiagramPoint(200, 140));

      final roundedHits = intersectSegmentWithRoundedRect(
        const DiagramPoint(150, 140),
        const DiagramPoint(300, 140),
        rect,
        10,
      );
      expect(roundedHits.single, const DiagramPoint(200, 140));

      const circleBounds = DiagramRect(100, 100, 36, 36);
      final circleHits = intersectSegmentWithCircle(
        const DiagramPoint(118, 118),
        const DiagramPoint(200, 118),
        circleBounds,
      );
      expect(circleHits.single.x, closeTo(136, 0.01));
      expect(circleHits.single.y, closeTo(118, 0.01));

      const gwBounds = DiagramRect(100, 100, 50, 50);
      final gwHits = intersectSegmentWithDiamond(
        const DiagramPoint(125, 125),
        const DiagramPoint(125, 0),
        gwBounds,
      );
      expect(gwHits.single, const DiagramPoint(125, 100));

      final polyHits = intersectSegmentWithPolygon(
        const DiagramPoint(10, 10),
        const DiagramPoint(50, 10),
        const [
          DiagramPoint(0, 0),
          DiagramPoint(30, 0),
          DiagramPoint(30, 30),
          DiagramPoint(0, 30),
        ],
      );
      expect(polyHits.single, const DiagramPoint(30, 10));
    });

    test(
      'SpatialIndex matches brute-force queries across 1,000 randomized shapes',
      () {
        final rng = Random(42);
        final index = SpatialIndex<String>();
        final items = <String, DiagramRect>{};

        for (var i = 0; i < 1000; i++) {
          final rect = DiagramRect(
            rng.nextDouble() * 30000 - 15000,
            rng.nextDouble() * 30000 - 15000,
            20 + rng.nextDouble() * 200,
            20 + rng.nextDouble() * 200,
          );
          final id = 'item_$i';
          items[id] = rect;
          index.insert(id, rect);
        }

        // Mutate and remove a subset
        for (var i = 0; i < 200; i++) {
          final id = 'item_$i';
          if (i % 2 == 0) {
            items.remove(id);
            index.remove(id);
          } else {
            final updated = DiagramRect(
              rng.nextDouble() * 20000 - 10000,
              rng.nextDouble() * 20000 - 10000,
              40,
              40,
            );
            items[id] = updated;
            index.update(id, updated);
          }
        }

        expect(index.length, items.length);

        for (var q = 0; q < 50; q++) {
          final viewport = DiagramRect(
            rng.nextDouble() * 20000 - 10000,
            rng.nextDouble() * 20000 - 10000,
            500 + rng.nextDouble() * 2000,
            500 + rng.nextDouble() * 2000,
          );
          final actual = index.queryRect(viewport).toSet();
          final expected = items.entries
              .where((e) => e.value.intersects(viewport))
              .map((e) => e.key)
              .toSet();
          expect(actual, expected);
        }
      },
    );
  });
}
