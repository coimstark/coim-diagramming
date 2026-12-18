import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Minimal runnable verification entry point demonstrating that
/// `coim_flutter_collab` resolves without domain or editor dependencies.
void main() {
  runApp(
    MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Coim Live Collaboration UI')),
        body: Center(
          child: Text(
            'Ready: $CoimCollabPresencePainter + $CollabSessionController '
            '(roles: ${CollabRole.values.map((r) => r.name).join(', ')})',
          ),
        ),
      ),
    ),
  );
}
