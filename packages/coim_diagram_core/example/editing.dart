import 'package:coim_diagram_core/coim_diagram_core.dart';

void main() {
  final diagram = Diagram();
  final root = diagram.elementFactory.createRoot(id: 'root');
  diagram.canvas.addRootElement(root, activate: true);
  final a = diagram.modeling.createShape(
    diagram.elementFactory.createShape(id: 'a', width: 100, height: 60),
    const DiagramPoint(100, 100),
    root,
  );
  final b = diagram.modeling.createShape(
    diagram.elementFactory.createShape(id: 'b', width: 100, height: 60),
    const DiagramPoint(320, 100),
    root,
  );
  diagram.modeling.connect(a, b);
  print(
    'Coim Diagram elements: ${diagram.elementRegistry.length}, canUndo=${diagram.commandStack.canUndo}',
  );
  diagram.dispose();
}
