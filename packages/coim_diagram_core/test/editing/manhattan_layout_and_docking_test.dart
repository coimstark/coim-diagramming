import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

void main() {
  group('ManhattanLayout & GeometricConnectionDocking', () {
    test('connectRectangles routes orthogonally for horizontal, vertical, and diagonal pairs', () {
      const source = DiagramRect(100, 100, 100, 80);
      const rightTarget = DiagramRect(300, 100, 100, 80);

      final horiz = connectRectangles(source, rightTarget);
      expect(horiz, const [DiagramPoint(200, 140), DiagramPoint(300, 140)]);

      const bottomTarget = DiagramRect(100, 260, 100, 80);
      final vert = connectRectangles(source, bottomTarget);
      expect(vert, const [DiagramPoint(150, 180), DiagramPoint(150, 260)]);

      const diagTarget = DiagramRect(320, 260, 100, 80);
      final diag = connectRectangles(source, diagTarget);
      expect(diag.length, greaterThanOrEqualTo(3));
      for (var i = 1; i < diag.length; i++) {
        final aligned = pointsAligned([diag[i - 1], diag[i]]);
        expect(aligned, isNotNull);
      }
    });

    test(
      'repairConnection preserves bendpoints and straightens when aligned',
      () {
        const source = DiagramRect(100, 100, 100, 80);
        const target = DiagramRect(300, 200, 100, 80);
        final initial = connectRectangles(source, target);

        final movedTarget = const DiagramRect(300, 220, 100, 80);
        final repaired = repairConnection(
          source,
          movedTarget,
          waypoints: initial,
          connectionEnd: true,
        );
        expect(repaired.last, const DiagramPoint(350, 260));

        final dockedRepaired = repairConnection(
          source,
          movedTarget,
          end: const DiagramPoint(300, 260),
          waypoints: initial,
          connectionEnd: true,
        );
        expect(dockedRepaired.last, const DiagramPoint(300, 260));

        const alignedTarget = DiagramRect(300, 100, 100, 80);
        final straight = repairConnection(
          source,
          alignedTarget,
          waypoints: initial,
          preferredLayouts: const ['straight'],
        );
        expect(straight, hasLength(2));
      },
    );

    test('GeometricConnectionDocking crops onto rectangle, circle, and diamond outlines', () {
      final docking = GeometricConnectionDocking(
        outlineResolver: (el) => switch (el.type) {
          'event' => const ShapeOutlineDescriptor.circle(),
          'gateway' => const ShapeOutlineDescriptor.diamond(),
          _ => const ShapeOutlineDescriptor.roundedRectangle(10),
        },
      );

      final event = DiagramShape(
        id: 'start',
        type: 'event',
        x: 100,
        y: 122,
        width: 36,
        height: 36,
      );
      final gw = DiagramShape(
        id: 'gw',
        type: 'gateway',
        x: 240,
        y: 115,
        width: 50,
        height: 50,
      );
      final conn = DiagramConnection(
        id: 'flow',
        source: event,
        target: gw,
        waypoints: const [DiagramPoint(118, 140), DiagramPoint(265, 140)],
      );

      final cropped = docking.getCroppedWaypoints(conn);
      expect(cropped.first, const DiagramPoint(136, 140));
      expect(cropped.last, const DiagramPoint(240, 140));
      expect(cropped.first.original, const DiagramPoint(118, 140));
    });
  });
}
