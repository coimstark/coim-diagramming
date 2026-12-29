import 'package:coim_diagram_flutter/workflow_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() => runApp(
  MaterialApp(
    home: Scaffold(
      body: CoimWorkflowEditor.document(WorkflowDocument(id: 'wf_1', name: 'Sample')),
    ),
  ),
);
