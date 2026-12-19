import 'package:coim_flutter_workflowviewer/workflowviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimWorkflowViewer.document(WorkflowDocument(id: 'wf_1', name: 'Sample')),
    ),
  ),
);
