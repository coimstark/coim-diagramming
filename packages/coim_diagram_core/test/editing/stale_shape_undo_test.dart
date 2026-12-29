import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';

void main() {
  test('MoveShapeHandler and ResizeShapeHandler resolve live shape after rebuild', () {
    final diagram = Diagram();
    final root = DiagramRoot(id: 'root');
    diagram.canvas.setRootElement(root);

    final s1 = DiagramShape(id: 's_1', x: 10, y: 20, width: 100, height: 60);
    diagram.canvas.addShape(s1, root);

    // Move s1 by (+40, +50) -> (50, 70)
    diagram.modeling.moveShape(s1, const DiagramPoint(40, 50));
    expect(s1.x, 50);
    expect(s1.y, 70);

    // Simulate a domain scene rebuild replacing s1 with a brand-new instance s2 at (50, 70)
    diagram.canvas.clear();
    final root2 = DiagramRoot(id: 'root');
    diagram.canvas.setRootElement(root2);
    final s2 = DiagramShape(id: 's_1', x: 50, y: 70, width: 100, height: 60);
    diagram.canvas.addShape(s2, root2);

    // Undo move should update the live shape s2, not detached s1!
    diagram.commandStack.undo();
    expect(s2.x, 10);
    expect(s2.y, 20);
    expect(s1.x, 50);

    // Resize s2 -> (10, 20, 180, 90), rebuild with s3, undo resize -> updates s3!
    diagram.modeling.resizeShape(s2, const DiagramRect(10, 20, 180, 90));
    expect(s2.width, 180);

    diagram.canvas.clear();
    final root3 = DiagramRoot(id: 'root');
    diagram.canvas.setRootElement(root3);
    final s3 = DiagramShape(id: 's_1', x: 10, y: 20, width: 180, height: 90);
    diagram.canvas.addShape(s3, root3);

    diagram.commandStack.undo();
    expect(s3.width, 100);
    expect(s3.height, 60);
    expect(s2.width, 180);
  });
}
