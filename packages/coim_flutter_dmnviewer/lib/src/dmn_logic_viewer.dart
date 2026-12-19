import 'package:coim_dmn_core/coim_dmn_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Read-only responsive viewer for DMN decision tables and boxed expressions.
class DmnLogicViewer extends StatelessWidget {
  const DmnLogicViewer({
    super.key,
    required this.decision,
    this.highlightedRuleIndices = const <int>{},
  });

  final DmnDecision decision;
  final Set<int> highlightedRuleIndices;

  @override
  Widget build(BuildContext context) {
    final logic = decision.decisionLogic;
    if (logic == null) {
      return const Center(child: Text('No decision logic defined.'));
    }
    return switch (logic) {
      final DmnDecisionTable dt => _ReadOnlyDecisionTable(
        table: dt,
        highlightedRuleIndices: highlightedRuleIndices,
      ),
      final DmnLiteralExpression le => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Literal Expression (${le.expressionLanguage.toUpperCase()})',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                le.text,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
      ),
      final DmnContext ctx => ListView(
        padding: const EdgeInsets.all(12),
        children: <Widget>[
          for (final entry in ctx.entries)
            Card(
              child: ListTile(
                title: Text(entry.variable?.name ?? '(Result)'),
                subtitle: Text(
                  entry.value is DmnLiteralExpression
                      ? (entry.value! as DmnLiteralExpression).text
                      : entry.value.runtimeType.toString(),
                  style: const TextStyle(fontFamily: 'monospace'),
                ),
              ),
            ),
        ],
      ),
      final DmnRelation rel => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(12),
        child: DataTable(
          columns: [
            for (final c in rel.columns) DataColumn(label: Text(c.name)),
          ],
          rows: [
            for (final r in rel.rows)
              DataRow(
                cells: [
                  for (var i = 0; i < rel.columns.length; i++)
                    DataCell(Text(i < r.length ? r[i] : '')),
                ],
              ),
          ],
        ),
      ),
      _ => Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Boxed expression: ${logic.runtimeType}'),
      ),
    };
  }
}

class _ReadOnlyDecisionTable extends StatelessWidget {
  const _ReadOnlyDecisionTable({
    required this.table,
    required this.highlightedRuleIndices,
  });

  final DmnDecisionTable table;
  final Set<int> highlightedRuleIndices;

  @override
  Widget build(BuildContext context) {
    final isPhone = MediaQuery.sizeOf(context).width < 680;
    final policyLabel =
        '${table.hitPolicy.shortCode}${table.aggregation.symbol}';
    if (isPhone) {
      return ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: table.rules.length + 1,
        itemBuilder: (context, idx) {
          if (idx == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Chip(label: Text('Hit Policy: ${table.hitPolicy.xmlValue} ($policyLabel)')),
            );
          }
          final rIdx = idx - 1;
          final rule = table.rules[rIdx];
          final hit = highlightedRuleIndices.contains(rIdx);
          return Card(
            color: hit ? Theme.of(context).colorScheme.primaryContainer : null,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Rule $idx', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 6),
                  for (var c = 0; c < table.inputs.length; c++)
                    Text(
                      'WHEN ${table.inputs[c].label.isEmpty ? table.inputs[c].expression : table.inputs[c].label}: '
                      '${c < rule.inputEntries.length && rule.inputEntries[c].isNotEmpty ? rule.inputEntries[c] : "-"}',
                    ),
                  const Divider(height: 12),
                  for (var c = 0; c < table.outputs.length; c++)
                    Text(
                      'THEN ${table.outputs[c].label.isEmpty ? table.outputs[c].name : table.outputs[c].label}: '
                      '${c < rule.outputEntries.length ? rule.outputEntries[c] : ""}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ),
          );
        },
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: <DataColumn>[
            DataColumn(label: Text(policyLabel)),
            for (final inp in table.inputs)
              DataColumn(
                label: Text(
                  inp.label.isNotEmpty ? inp.label : inp.expression,
                ),
              ),
            for (final out in table.outputs)
              DataColumn(
                label: Text(
                  '→ ${out.label.isNotEmpty ? out.label : out.name}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
          rows: <DataRow>[
            for (var rIdx = 0; rIdx < table.rules.length; rIdx++)
              DataRow(
                selected: highlightedRuleIndices.contains(rIdx),
                cells: <DataCell>[
                  DataCell(Text('${rIdx + 1}')),
                  for (var c = 0; c < table.inputs.length; c++)
                    DataCell(
                      Text(
                        c < table.rules[rIdx].inputEntries.length
                            ? table.rules[rIdx].inputEntries[c]
                            : '',
                        style: const TextStyle(fontFamily: 'monospace'),
                      ),
                    ),
                  for (var c = 0; c < table.outputs.length; c++)
                    DataCell(
                      Text(
                        c < table.rules[rIdx].outputEntries.length
                            ? table.rules[rIdx].outputEntries[c]
                            : '',
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
