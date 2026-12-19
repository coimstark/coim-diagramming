import 'package:coim_flutter_umlviewer/umlviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimUmlViewer.document(UmlModel(id: 'M1', name: 'Sample')),
    ),
  ),
);
