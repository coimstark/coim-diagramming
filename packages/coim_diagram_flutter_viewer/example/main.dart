import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() {
  final scene = DiagramScene();
  final root = scene.elementFactory.createRoot(id: 'root');
  scene.canvas.addRootElement(root, activate: true);
  scene.canvas.addShape(
    scene.elementFactory.createShape(
      id: 'n1',
      x: 60,
      y: 60,
      width: 120,
      height: 60,
    ),
    root,
  );
  runApp(
    MaterialApp(
      home: Scaffold(body: DiagramViewerCanvasWidget(diagramScene: scene)),
    ),
  );
}
