import 'package:coim_flutter_cmmnviewer/cmmnviewer.dart';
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
