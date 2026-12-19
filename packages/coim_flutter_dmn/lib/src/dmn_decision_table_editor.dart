import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_dmn_controller.dart';

/// Adaptive native Flutter editor for DMN decision tables (spreadsheet grid on
/// tablet/desktop, touch-friendly rule cards on smartphone), literal FEEL
/// expressions, and boxed context expressions.
class DmnDecisionLogicEditor extends StatelessWidget {
  const DmnDecisionLogicEditor({
    super.key,
    required this.controller,
    required this.decision,
  });

  final CoimDmnController controller;
  final DmnDecision decision;

  @override
  Widget build(BuildContext context) {
    final logic = decision.decisionLogic;
    final trace = controller.lastEvaluation?.traces[decision.id];
    final matched = trace?.matchedRuleIndices.toSet() ?? const <int>{};

    return Column(
      children: <Widget>[
        _LogicHeader(controller: controller, decision: decision),
        const Divider(height: 1),
        Expanded(
          child: switch (logic) {
            final DmnDecisionTable dt => _DecisionTableEditor(
              controller: controller,
              decisionId: decision.id,
              table: dt,
              matchedRuleIndices: matched,
            ),
            final DmnLiteralExpression le => _LiteralExpressionEditor(
              controller: controller,
              decisionId: decision.id,
              expression: le,
            ),
            final DmnContext ctx => _ContextEditor(
              controller: controller,
              decisionId: decision.id,
              contextModel: ctx,
            ),
            _ => Center(
              child: TextButton.icon(
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Attach Decision Table'),
                onPressed: () => controller.modeling.setDecisionLogic(
                  decision.id,
                  DmnDecisionTable(
                    id: 'dt_${decision.id}',
                    inputs: [DmnInputClause(id: 'in_${decision.id}', label: 'Input', expression: 'input')],
                    outputs: [DmnOutputClause(id: 'out_${decision.id}', label: 'Output', name: 'result')],
                    rules: [DmnDecisionRule(id: 'r_${decision.id}_1', inputEntries: [''], outputEntries: ['""'])],
                  ),
                ),
              ),
            ),
          },
        ),
      ],
    );
  }
}

class _LogicHeader extends StatelessWidget {
  const _LogicHeader({required this.controller, required this.decision});
  final CoimDmnController controller;
  final DmnDecision decision;

  @override
  Widget build(BuildContext context) {
    final logic = decision.decisionLogic;
    final kind = switch (logic) {
      DmnDecisionTable() => 'table',
      DmnLiteralExpression() => 'literal',
      DmnContext() => 'context',
      _ => 'none',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Wrap(
        spacing: 12,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          IconButton(
            tooltip: 'Back to DRD',
            icon: const Icon(Icons.arrow_back),
            onPressed: controller.showDrd,
          ),
          Text(
            decision.name.isEmpty ? decision.id : decision.name,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          if (!controller.readOnly)
            DropdownButton<String>(
              value: kind == 'none' ? 'table' : kind,
              underline: const SizedBox.shrink(),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(value: 'table', child: Text('Decision Table')),
                DropdownMenuItem(value: 'literal', child: Text('Literal FEEL')),
                DropdownMenuItem(value: 'context', child: Text('Boxed Context')),
              ],
              onChanged: (next) {
                if (next == null || next == kind) return;
                if (next == 'table') {
                  controller.modeling.setDecisionLogic(
                    decision.id,
                    DmnDecisionTable(
                      id: 'dt_${decision.id}',
                      inputs: [DmnInputClause(id: 'in_1', label: 'Input', expression: 'input')],
                      outputs: [DmnOutputClause(id: 'out_1', label: 'Output', name: 'result')],
                      rules: [DmnDecisionRule(id: 'r_1', inputEntries: [''], outputEntries: ['""'])],
                    ),
                  );
                } else if (next == 'literal') {
                  controller.modeling.setDecisionLogic(
                    decision.id,
                    DmnLiteralExpression(id: 'le_${decision.id}', text: ''),
                  );
                } else if (next == 'context') {
                  controller.modeling.setDecisionLogic(
                    decision.id,
                    DmnContext(
                      id: 'ctx_${decision.id}',
                      entries: [
                        DmnContextEntry(
                          variable: DmnInformationItem(name: 'value'),
                          value: DmnLiteralExpression(id: 'ce_1', text: '0'),
                        ),
                      ],
                    ),
                  );
                }
              },
            ),
        ],
      ),
    );
  }
}

class _DecisionTableEditor extends StatelessWidget {
  const _DecisionTableEditor({
    required this.controller,
    required this.decisionId,
    required this.table,
    required this.matchedRuleIndices,
  });

  final CoimDmnController controller;
  final String decisionId;
  final DmnDecisionTable table;
  final Set<int> matchedRuleIndices;

  Future<void> _editCell(
    BuildContext context, {
    required int ruleIndex,
    required bool isInput,
    required int colIndex,
    required String initial,
    required String label,
  }) async {
    if (controller.readOnly) return;
    final ctrl = TextEditingController(text: initial);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final parsed = FeelParser.parse(
            ctrl.text,
            dialect: isInput ? FeelDialect.unaryTests : FeelDialect.expression,
          );
          final err = parsed.diagnostics
              .where((d) => d.severity == FeelDiagnosticSeverity.error)
              .firstOrNull;
          return AlertDialog(
            title: Text('${isInput ? "Input" : "Output"}: $label (Rule ${ruleIndex + 1})'),
            content: TextField(
              controller: ctrl,
              autofocus: true,
              style: const TextStyle(fontFamily: 'monospace'),
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: isInput ? 'e.g. >= 100 or "gold"' : 'e.g. "approved" or score * 2',
                errorText: ctrl.text.trim().isEmpty ? null : err?.message,
              ),
            ),
            actions: <Widget>[
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, ctrl.text),
                child: const Text('Apply'),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();
    if (res != null) {
      controller.modeling.setRuleCell(
        decisionId,
        ruleIndex: ruleIndex,
        isInput: isInput,
        columnIndex: colIndex,
        expression: res,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isPhone = constraints.maxWidth < 680;
        return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: <Widget>[
                const Text('Hit Policy: '),
                DropdownButton<DmnHitPolicy>(
                  value: table.hitPolicy,
                  onChanged: controller.readOnly
                      ? null
                      : (next) {
                          if (next != null) {
                            controller.modeling.setHitPolicy(decisionId, next);
                          }
                        },
                  items: [
                    for (final p in DmnHitPolicy.values)
                      DropdownMenuItem(value: p, child: Text('${p.shortCode} — ${p.xmlValue}')),
                  ],
                ),
                if (table.hitPolicy == DmnHitPolicy.collect) ...<Widget>[
                  const SizedBox(width: 8),
                  DropdownButton<DmnBuiltinAggregator>(
                    value: table.aggregation,
                    onChanged: controller.readOnly
                        ? null
                        : (next) {
                            if (next != null) {
                              controller.modeling.setHitPolicy(
                                decisionId,
                                DmnHitPolicy.collect,
                                aggregation: next,
                              );
                            }
                          },
                    items: [
                      for (final a in DmnBuiltinAggregator.values)
                        DropdownMenuItem(
                          value: a,
                          child: Text(a == DmnBuiltinAggregator.none ? 'LIST' : '${a.symbol} ${a.xmlValue}'),
                        ),
                    ],
                  ),
                ],
                if (!controller.readOnly) ...<Widget>[
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Input'),
                    onPressed: () => controller.modeling.addInputClause(
                      decisionId,
                      label: 'Input ${table.inputs.length + 1}',
                      expression: 'input${table.inputs.length + 1}',
                    ),
                  ),
                  const SizedBox(width: 6),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Output'),
                    onPressed: () => controller.modeling.addOutputClause(
                      decisionId,
                      label: 'Output ${table.outputs.length + 1}',
                      name: 'output${table.outputs.length + 1}',
                    ),
                  ),
                  const SizedBox(width: 6),
                  FilledButton.icon(
                    icon: const Icon(Icons.playlist_add, size: 16),
                    label: const Text('Rule'),
                    onPressed: () => controller.modeling.addRule(decisionId),
                  ),
                ],
              ],
            ),
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: isPhone
              ? ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: table.rules.length,
                  itemBuilder: (context, rIdx) {
                    final rule = table.rules[rIdx];
                    final matched = matchedRuleIndices.contains(rIdx);
                    return Card(
                      color: matched ? Theme.of(context).colorScheme.primaryContainer : null,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Text('Rule ${rIdx + 1}', style: Theme.of(context).textTheme.labelLarge),
                                const Spacer(),
                                if (!controller.readOnly)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18),
                                    onPressed: () => controller.modeling.removeRule(decisionId, rIdx),
                                  ),
                              ],
                            ),
                            for (var c = 0; c < table.inputs.length; c++)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text('WHEN ${table.inputs[c].label.isEmpty ? table.inputs[c].expression : table.inputs[c].label}'),
                                subtitle: Text(
                                  c < rule.inputEntries.length && rule.inputEntries[c].isNotEmpty ? rule.inputEntries[c] : '- (any)',
                                  style: const TextStyle(fontFamily: 'monospace'),
                                ),
                                onTap: () => _editCell(
                                  context,
                                  ruleIndex: rIdx,
                                  isInput: true,
                                  colIndex: c,
                                  initial: c < rule.inputEntries.length ? rule.inputEntries[c] : '',
                                  label: table.inputs[c].label,
                                ),
                              ),
                            const Divider(height: 8),
                            for (var c = 0; c < table.outputs.length; c++)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text('THEN ${table.outputs[c].label.isEmpty ? table.outputs[c].name : table.outputs[c].label}'),
                                subtitle: Text(
                                  c < rule.outputEntries.length ? rule.outputEntries[c] : '',
                                  style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
                                ),
                                onTap: () => _editCell(
                                  context,
                                  ruleIndex: rIdx,
                                  isInput: false,
                                  colIndex: c,
                                  initial: c < rule.outputEntries.length ? rule.outputEntries[c] : '',
                                  label: table.outputs[c].label,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      columns: <DataColumn>[
                        DataColumn(label: Text('${table.hitPolicy.shortCode}${table.aggregation.symbol}')),
                        for (final inp in table.inputs)
                          DataColumn(
                            label: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(inp.label.isNotEmpty ? inp.label : inp.expression),
                                Text(
                                  inp.expression,
                                  style: const TextStyle(fontSize: 10, fontFamily: 'monospace'),
                                ),
                              ],
                            ),
                          ),
                        for (final out in table.outputs)
                          DataColumn(
                            label: Text(
                              '→ ${out.label.isNotEmpty ? out.label : out.name}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        if (!controller.readOnly) const DataColumn(label: Text('')),
                      ],
                      rows: <DataRow>[
                        for (var rIdx = 0; rIdx < table.rules.length; rIdx++)
                          DataRow(
                            selected: matchedRuleIndices.contains(rIdx),
                            cells: <DataCell>[
                              DataCell(Text('${rIdx + 1}')),
                              for (var c = 0; c < table.inputs.length; c++)
                                DataCell(
                                  Text(
                                    c < table.rules[rIdx].inputEntries.length && table.rules[rIdx].inputEntries[c].isNotEmpty
                                        ? table.rules[rIdx].inputEntries[c]
                                        : '-',
                                    style: const TextStyle(fontFamily: 'monospace'),
                                  ),
                                  onTap: () => _editCell(
                                    context,
                                    ruleIndex: rIdx,
                                    isInput: true,
                                    colIndex: c,
                                    initial: c < table.rules[rIdx].inputEntries.length
                                        ? table.rules[rIdx].inputEntries[c]
                                        : '',
                                    label: table.inputs[c].label,
                                  ),
                                ),
                              for (var c = 0; c < table.outputs.length; c++)
                                DataCell(
                                  Text(
                                    c < table.rules[rIdx].outputEntries.length
                                        ? table.rules[rIdx].outputEntries[c]
                                        : '',
                                    style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w600),
                                  ),
                                  onTap: () => _editCell(
                                    context,
                                    ruleIndex: rIdx,
                                    isInput: false,
                                    colIndex: c,
                                    initial: c < table.rules[rIdx].outputEntries.length
                                        ? table.rules[rIdx].outputEntries[c]
                                        : '',
                                    label: table.outputs[c].label,
                                  ),
                                ),
                              if (!controller.readOnly)
                                DataCell(
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 16),
                                    onPressed: () => controller.modeling.removeRule(decisionId, rIdx),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
      },
    );
  }
}

class _LiteralExpressionEditor extends StatefulWidget {
  const _LiteralExpressionEditor({
    required this.controller,
    required this.decisionId,
    required this.expression,
  });

  final CoimDmnController controller;
  final String decisionId;
  final DmnLiteralExpression expression;

  @override
  State<_LiteralExpressionEditor> createState() => _LiteralExpressionEditorState();
}

class _LiteralExpressionEditorState extends State<_LiteralExpressionEditor> {
  late TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.expression.text);
  }

  @override
  void didUpdateWidget(covariant _LiteralExpressionEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.expression.text != widget.expression.text &&
        _textCtrl.text != widget.expression.text) {
      _textCtrl.text = widget.expression.text;
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parsed = FeelParser.parse(_textCtrl.text);
    final err = parsed.diagnostics
        .where((d) => d.severity == FeelDiagnosticSeverity.error)
        .firstOrNull;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('FEEL Expression', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          TextField(
            controller: _textCtrl,
            readOnly: widget.controller.readOnly,
            maxLines: 6,
            style: const TextStyle(fontFamily: 'monospace'),
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: 'e.g. if score >= 700 then "approve" else "review"',
              errorText: _textCtrl.text.trim().isEmpty ? null : err?.message,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          if (!widget.controller.readOnly)
            FilledButton.icon(
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Apply Expression'),
              onPressed: () => widget.controller.modeling.setLiteralExpression(
                widget.decisionId,
                _textCtrl.text,
              ),
            ),
        ],
      ),
    );
  }
}

class _ContextEditor extends StatelessWidget {
  const _ContextEditor({
    required this.controller,
    required this.decisionId,
    required this.contextModel,
  });

  final CoimDmnController controller;
  final String decisionId;
  final DmnContext contextModel;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        for (var i = 0; i < contextModel.entries.length; i++)
          Card(
            child: ListTile(
              title: Text(contextModel.entries[i].variable?.name ?? '(Result)'),
              subtitle: Text(
                contextModel.entries[i].value is DmnLiteralExpression
                    ? (contextModel.entries[i].value! as DmnLiteralExpression).text
                    : '',
                style: const TextStyle(fontFamily: 'monospace'),
              ),
            ),
          ),
        if (!controller.readOnly)
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Context Entry'),
            onPressed: () => controller.modeling.setContextEntry(
              decisionId,
              index: contextModel.entries.length,
              name: 'entry_${contextModel.entries.length + 1}',
              expression: '0',
            ),
          ),
      ],
    );
  }
}
