import 'dart:math';

import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

String _snapshotGraph(Diagram diagram) {
  final root = diagram.canvas.rootElement!;
  final shapes =
      root.children
          .whereType<DiagramShape>()
          .where((s) => s is! DiagramLabel)
          .map((s) => '${s.id}@(${s.x},${s.y},${s.width},${s.height})')
          .toList()
        ..sort();
  final conns =
      root.children
          .whereType<DiagramConnection>()
          .map(
            (c) =>
                '${c.id}:${c.source?.id}->${c.target?.id}[${c.waypoints.map((w) => '(${w.x},${w.y})').join(',')}]',
          )
          .toList()
        ..sort();
  return '${shapes.join('|')}#${conns.join('|')}';
}

void main() {
  test(
    'property-based: 200 randomized commands undo and redo with exact symmetry',
    () {
      final rng = Random(1337);
      final diagram = Diagram(maxHistoryLength: 1000);
      final root = diagram.elementFactory.createRoot(id: 'Root_Prop');
      diagram.canvas.setRootElement(root);

      final snapshots = <String>[_snapshotGraph(diagram)];
      var counter = 0;

      for (var step = 0; step < 200; step++) {
        final shapes = root.children
            .whereType<DiagramShape>()
            .where((s) => s is! DiagramLabel)
            .toList();
        final conns = root.children.whereType<DiagramConnection>().toList();

        final op = shapes.length < 3 ? 0 : rng.nextInt(5);
        switch (op) {
          case 0:
            // Create shape
            final id = 'S_${counter++}';
            final s = diagram.elementFactory.createShape(
              id: id,
              width: 100,
              height: 80,
            );
            diagram.modeling.createShape(
              s,
              DiagramPoint(
                (100 + rng.nextInt(800)).toDouble(),
                (100 + rng.nextInt(500)).toDouble(),
              ),
              root,
            );
          case 1:
            // Move random shape
            final s = shapes[rng.nextInt(shapes.length)];
            diagram.modeling.moveElements(
              <DiagramElement>[s],
              DiagramPoint(
                (rng.nextInt(80) - 40).toDouble(),
                (rng.nextInt(80) - 40).toDouble(),
              ),
            );
          case 2:
            // Resize random shape
            final s = shapes[rng.nextInt(shapes.length)];
            diagram.modeling.resizeShape(
              s,
              DiagramRect(
                s.x,
                s.y,
                (60 + rng.nextInt(120)).toDouble(),
                (50 + rng.nextInt(90)).toDouble(),
              ),
            );
          case 3:
            // Connect two shapes
            final a = shapes[rng.nextInt(shapes.length)];
            final b = shapes[rng.nextInt(shapes.length)];
            if (!identical(a, b)) {
              diagram.modeling.connect(a, b);
            } else {
              continue;
            }
          case 4:
            // Update waypoints if connection exists, otherwise remove random shape
            if (conns.isNotEmpty) {
              final c = conns[rng.nextInt(conns.length)];
              diagram.modeling.updateWaypoints(c, <DiagramPoint>[
                c.source!.bounds.exactMid,
                DiagramPoint(
                  (c.source!.bounds.x + c.target!.bounds.x) / 2,
                  c.source!.bounds.y + 40,
                ),
                c.target!.bounds.exactMid,
              ]);
            } else {
              final s = shapes[rng.nextInt(shapes.length)];
              diagram.modeling.removeElements(<DiagramElement>[s]);
            }
        }
        snapshots.add(_snapshotGraph(diagram));
      }

      // Undo every step backwards verifying exact state at every intermediate step
      for (var i = snapshots.length - 2; i >= 0; i--) {
        expect(diagram.commandStack.canUndo, isTrue);
        diagram.commandStack.undo();
        expect(_snapshotGraph(diagram), snapshots[i]);
      }
      expect(diagram.commandStack.canUndo, isFalse);
      expect(root.children, isEmpty);

      // Redo every step forward back to the exact final snapshot
      for (var i = 1; i < snapshots.length; i++) {
        expect(diagram.commandStack.canRedo, isTrue);
        diagram.commandStack.redo();
        expect(_snapshotGraph(diagram), snapshots[i]);
      }
      expect(diagram.commandStack.canRedo, isFalse);
      diagram.dispose();
    },
  );
}
