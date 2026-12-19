import 'package:coim_flutter_uml/uml.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimUmlEditor.document(UmlModel(id: 'M1', name: 'Sample')),
    ),
  ),
);
