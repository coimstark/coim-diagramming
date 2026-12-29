import 'package:coim_diagram_flutter/cmmn_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimCmmnEditor.document(
        CmmnDefinitions(id: 'Defs_1', name: 'Sample Case'),
      ),
    ),
  ),
);
