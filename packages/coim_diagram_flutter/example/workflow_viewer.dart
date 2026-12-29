import 'package:coim_diagram_flutter/workflow_viewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimWorkflowViewer.document(WorkflowDocument(id: 'wf_1', name: 'Sample')),
    ),
  ),
);
