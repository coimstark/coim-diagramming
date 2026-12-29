import 'package:coim_diagram_flutter/mindmap_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimMindMapViewer.document(
        MindMapDocument(id: 'mm_1', root: MindMapTopic(id: 'root', title: 'Idea')),
      ),
    ),
  ),
);
