import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_dmn_controller.dart';

/// Interactive DMN test-input runner displaying outputs, matched rules, and
/// human-readable explanations.
class DmnEvaluatorPanel extends StatefulWidget {
  const DmnEvaluatorPanel({super.key, required this.controller});
  final CoimDmnController controller;

  @override
  State<DmnEvaluatorPanel> createState() => _DmnEvaluatorPanelState();
}

class _DmnEvaluatorPanelState extends State<DmnEvaluatorPanel> {
  final TextEditingController _jsonCtrl = TextEditingController(text: '{}');
  String? _parseError;

  @override
  void dispose() {
    _jsonCtrl.dispose();
    super.dispose();
  }

  void _run() {
    try {
      final decoded = jsonDecode(_jsonCtrl.text);
      if (decoded is! Map) {
        setState(() => _parseError = 'Enter a JSON object of input values.');
        return;
      }
      setState(() => _parseError = null);
      widget.controller.evaluate(decoded.cast<String, Object?>());
    } catch (err) {
      setState(() => _parseError = '$err');
    }
  }

  @override
  Widget build(BuildContext context) {
    final res = widget.controller.lastEvaluation;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Text('Test Inputs (JSON)', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        TextField(
          controller: _jsonCtrl,
          maxLines: 4,
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: '{"season": "Winter", "guestCount": 4}',
            errorText: _parseError,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            FilledButton.icon(
              icon: const Icon(Icons.play_arrow, size: 16),
              label: const Text('Evaluate'),
              onPressed: _run,
            ),
            TextButton(
              onPressed: () {
                widget.controller.clearEvaluationHighlights();
                setState(() {});
              },
              child: const Text('Clear'),
            ),
          ],
        ),
        if (res != null) ...<Widget>[
          const Divider(height: 20),
          Text('Outputs', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          SelectableText(
            const JsonEncoder.withIndent('  ').convert(res.outputs),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
          const SizedBox(height: 12),
          Text('Trace & Explanations', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 6),
          for (final t in res.traces.values)
            Card(
              child: ListTile(
                dense: true,
                title: Text('${t.decisionName}: ${t.output}'),
                subtitle: Text(t.explanation),
                trailing: t.diagnostics.isEmpty
                    ? const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 18)
                    : const Icon(Icons.error, color: Color(0xFFDC2626), size: 18),
              ),
            ),
          if (res.diagnostics.isNotEmpty)
            for (final d in res.diagnostics)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(d, style: const TextStyle(color: Color(0xFFDC2626), fontSize: 12)),
              ),
        ],
      ],
    );
  }
}
