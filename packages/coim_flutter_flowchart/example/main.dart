import 'package:coim_flutter_flowchart/flowchart.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimFlowchartEditor.document(FlowchartDocument(id: 'fc_1', name: 'Sample')),
    ),
  ),
);
