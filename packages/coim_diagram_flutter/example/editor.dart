import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() {
  final diagram = Diagram();
  final root = diagram.elementFactory.createRoot(id: 'root');
  diagram.canvas.addRootElement(root, activate: true);
  runApp(
    MaterialApp(
      home: Scaffold(body: DiagramCanvasWidget(diagram: diagram)),
    ),
  );
}
