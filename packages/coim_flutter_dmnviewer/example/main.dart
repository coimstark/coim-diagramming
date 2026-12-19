import 'package:coim_flutter_dmnviewer/dmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

void main() {
  runApp(
    MaterialApp(
      home: Scaffold(
        body: CoimDmnViewer.document(
          DmnDefinitions(
            id: 'd1',
            decisions: [DmnDecision(id: 'dec_1', name: 'Eligibility')],
          ),
        ),
      ),
    ),
  );
}
