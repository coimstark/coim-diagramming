import 'package:coim_diagram_scene/coim_diagram_scene.dart';

void main() {
  final scene = DiagramScene();
  final root = scene.elementFactory.createRoot(id: 'root');
  scene.canvas.addRootElement(root, activate: true);
  scene.canvas.addShape(
    scene.elementFactory.createShape(
      id: 'node_1',
      x: 40,
      y: 40,
      width: 120,
      height: 60,
    ),
    root,
  );
  print('Coim DiagramScene elements: ${scene.elementRegistry.length}');
  scene.dispose();
}
