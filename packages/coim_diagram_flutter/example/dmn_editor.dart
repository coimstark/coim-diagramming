import 'package:coim_diagram_flutter/dmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() {
  final controller = CoimDmnController()..createBlankDiagram();
  runApp(
    MaterialApp(
      home: Scaffold(body: CoimDmnEditor(controller: controller)),
    ),
  );
}
