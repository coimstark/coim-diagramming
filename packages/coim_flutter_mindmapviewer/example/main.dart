import 'package:coim_flutter_mindmapviewer/mindmapviewer.dart';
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
