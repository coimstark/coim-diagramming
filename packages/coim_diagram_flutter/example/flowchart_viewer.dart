import 'package:coim_diagram_flutter/flowchart_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimFlowchartViewer.document(FlowchartDocument(id: 'fc_1', name: 'Sample')),
    ),
  ),
);
