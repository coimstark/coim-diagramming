import 'package:diagram_core/diagram_core.dart';

/// Use Case: Framework-independent pure-Dart generic diagram engine.
void main() {
  final diagram = Diagram();
  final root = DiagramRoot(id: 'root');
  diagram.canvas.setRootElement(root);

  final n1 = diagram.modeling.createShape(
    DiagramShape(
      id: 'node_a',
      type: 'custom:box',
      width: 120,
      height: 60,
      metadata: <String, Object?>{'label': 'Ingest'},
    ),
    const DiagramPoint(120, 120),
    root,
  );
  final n2 = diagram.modeling.createShape(
    DiagramShape(
      id: 'node_b',
      type: 'custom:box',
      width: 120,
      height: 60,
      metadata: <String, Object?>{'label': 'Transform'},
    ),
    const DiagramPoint(360, 120),
    root,
  );

  final edge = diagram.modeling.connect(n1, n2);
  diagram.modeling.moveElements(<DiagramElement>[n2], const DiagramPoint(0, 80));
  diagram.commandStack.undo();
  diagram.commandStack.redo();

  final spatial = SpatialIndex<DiagramElement>();
  for (final el in diagram.elementRegistry.getAll()) {
    if (!el.isRoot) spatial.insert(el, el.bounds);
  }
  final hits = spatial.queryRect(const DiagramRect(0, 0, 500, 300));
  // ignore: avoid_print
  print(
    'diagram_core: ${diagram.elementRegistry.getAll().length} elements, '
    'edge=${edge.waypoints.length} pts, hits=${hits.length}',
  );
  diagram.dispose();
}
