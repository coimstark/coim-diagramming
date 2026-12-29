import 'package:coim_diagram_flutter/mindmap_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimMindMapEditor.document(
        MindMapDocument(id: 'mm_1', root: MindMapTopic(id: 'root', title: 'Idea')),
      ),
    ),
  ),
);
