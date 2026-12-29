import 'package:coim_diagram_flutter/cmmn_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimCmmnViewer.document(
        CmmnDefinitions(id: 'Defs_1', name: 'Sample Case'),
      ),
    ),
  ),
);
