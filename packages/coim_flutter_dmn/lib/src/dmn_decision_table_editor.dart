import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'coim_dmn_controller.dart';

/// Adaptive native Flutter editor for DMN decision tables (spreadsheet grid on
/// tablet/desktop, touch-friendly rule cards on smartphone), literal FEEL
/// expressions, boxed context expressions, and BKM encapsulated logic.
class DmnDecisionLogicEditor extends StatelessWidget {
  const DmnDecisionLogicEditor({
    super.key,
    required this.controller,
    this.decision,
    this.bkm,
  }) : assert(decision != null || bkm != null);

  final CoimDmnController controller;
  final DmnDecision? decision;
  final DmnBusinessKnowledgeModel? bkm;

  String get _ownerId => decision?.id ?? bkm!.id;
  DmnDecisionLogic? get _logic =>
      decision != null ? decision!.decisionLogic : bkm!.encapsulatedLogic?.body;

  void _setLogic(DmnDecisionLogic next) {
    if (bkm != null) {
      controller.modeling.updateBkmLogic(bkm!.id, next);
    } else {
      controller.modeling.setDecisionLogic(decision!.id, next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final logic = _logic;
    final trace = decision != null
        ? controller.lastEvaluation?.traces[decision!.id]
        : null;
    final matched = trace?.matchedRuleIndices.toSet() ?? const <int>{};

    return Column(
      children: <Widget>[
        _LogicHeader(
          controller: controller,
          ownerId: _ownerId,
          ownerName: decision != null
              ? (decision!.name.isEmpty ? decision!.id : decision!.name)
              : (bkm!.name.isEmpty ? bkm!.id : bkm!.name),
          bkm: bkm,
          logic: logic,
          onSelectLogic: _setLogic,
        ),
        const Divider(height: 1),
        Expanded(
          child: switch (logic) {
            final DmnDecisionTable dt => _DecisionTableEditor(
              controller: controller,
              ownerId: _ownerId,
              table: dt,
              matchedRuleIndices: matched,
            ),
            final DmnLiteralExpression le => _LiteralExpressionEditor(
              controller: controller,
              ownerId: _ownerId,
              expression: le,
            ),
            final DmnContext ctx => _ContextEditor(
              controller: controller,
              ownerId: _ownerId,
              contextModel: ctx,
            ),
            _ => Center(
              child: TextButton.icon(
                icon: const Icon(Icons.table_chart_outlined),
                label: const Text('Attach Decision Table'),
                onPressed: controller.readOnly
                    ? null
                    : () => _setLogic(
                        DmnDecisionTable(
                          id: 'dt_$_ownerId',
                          inputs: [
                            DmnInputClause(
                              id: 'in_$_ownerId',
                              label: 'Input',
                              expression: 'input',
                            ),
                          ],
                          outputs: [
                            DmnOutputClause(
                              id: 'out_$_ownerId',
                              label: 'Output',
                              name: 'result',
                            ),
                          ],
                          rules: [
                            DmnDecisionRule(
                              id: 'r_${_ownerId}_1',
                              inputEntries: [''],
                              outputEntries: ['""'],
                            ),
                          ],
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
  const _LogicHeader({
    required this.controller,
    required this.ownerId,
    required this.ownerName,
    required this.bkm,
    required this.logic,
    required this.onSelectLogic,
  });

  final CoimDmnController controller;
  final String ownerId;
  final String ownerName;
  final DmnBusinessKnowledgeModel? bkm;
  final DmnDecisionLogic? logic;
  final void Function(DmnDecisionLogic next) onSelectLogic;

  Future<void> _editParam(
    BuildContext context, {
    int? index,
    DmnInformationItem? existing,
  }) async {
    final target = bkm;
    if (target == null || controller.readOnly) return;
    final res = await showDialog<_MultiFieldResult>(
      context: context,
      builder: (_) => _MultiFieldDialog(
        title: existing == null ? 'Add Formal Parameter' : 'Edit Parameter',
        fields: <_DialogFieldSpec>[
          _DialogFieldSpec(
            key: 'name',
            label: 'Parameter Name',
            initialValue: existing?.name ?? '',
          ),
          _DialogFieldSpec(
            key: 'typeRef',
            label: 'Type Ref',
            initialValue: existing?.typeRef ?? 'string',
            hint: 'e.g. number, string, boolean',
          ),
        ],
        showDelete: existing != null,
      ),
    );
    if (res == null) return;
    final params = (target.encapsulatedLogic?.formalParameters ?? const [])
        .map((p) => p.copy())
        .toList();
    if (res.deleted) {
      if (index != null && index >= 0 && index < params.length) {
        params.removeAt(index);
      }
    } else {
      final name = res.values['name']?.trim() ?? '';
      if (name.isEmpty) return;
      final typeRef = res.values['typeRef']?.trim();
      final nextItem = DmnInformationItem(
        id: existing?.id,
        name: name,
        typeRef: typeRef == null || typeRef.isEmpty ? null : typeRef,
      );
      if (index != null && index >= 0 && index < params.length) {
        params[index] = nextItem;
      } else {
        params.add(nextItem);
      }
    }
    controller.modeling.updateBkmLogic(
      target.id,
      logic ?? DmnLiteralExpression(id: 'le_${target.id}', text: ''),
      formalParameters: params,
    );
  }

  @override
  Widget build(BuildContext context) {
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
          if (bkm != null)
            Chip(
              label: const Text('BKM'),
              visualDensity: VisualDensity.compact,
              side: BorderSide(color: Theme.of(context).colorScheme.primary),
            ),
          Text(ownerName, style: Theme.of(context).textTheme.titleMedium),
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
                  onSelectLogic(
                    DmnDecisionTable(
                      id: 'dt_$ownerId',
                      inputs: [
                        DmnInputClause(
                          id: 'in_1',
                          label: 'Input',
                          expression: 'input',
                        ),
                      ],
                      outputs: [
                        DmnOutputClause(
                          id: 'out_1',
                          label: 'Output',
                          name: 'result',
                        ),
                      ],
                      rules: [
                        DmnDecisionRule(
                          id: 'r_1',
                          inputEntries: [''],
                          outputEntries: ['""'],
                        ),
                      ],
                    ),
                  );
                } else if (next == 'literal') {
                  onSelectLogic(
                    DmnLiteralExpression(id: 'le_$ownerId', text: ''),
                  );
                } else if (next == 'context') {
                  onSelectLogic(
                    DmnContext(
                      id: 'ctx_$ownerId',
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
          if (bkm != null) ...<Widget>[
            for (
              var i = 0;
              i < (bkm!.encapsulatedLogic?.formalParameters.length ?? 0);
              i++
            )
              InputChip(
                label: Text(
                  '${bkm!.encapsulatedLogic!.formalParameters[i].name}'
                  '${bkm!.encapsulatedLogic!.formalParameters[i].typeRef != null ? ": ${bkm!.encapsulatedLogic!.formalParameters[i].typeRef}" : ""}',
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
                onPressed: controller.readOnly
                    ? null
                    : () => _editParam(
                        context,
                        index: i,
                        existing: bkm!.encapsulatedLogic!.formalParameters[i],
                      ),
              ),
            if (!controller.readOnly)
              ActionChip(
                avatar: const Icon(Icons.add, size: 16),
                label: const Text('Param'),
                onPressed: () => _editParam(context),
              ),
          ],
        ],
      ),
    );
  }
}

class _DecisionTableEditor extends StatelessWidget {
  const _DecisionTableEditor({
    required this.controller,
    required this.ownerId,
    required this.table,
    required this.matchedRuleIndices,
  });

  final CoimDmnController controller;
  final String ownerId;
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
    final res = await showDialog<_MultiFieldResult>(
      context: context,
      builder: (_) => _MultiFieldDialog(
        title:
            '${isInput ? "Input" : "Output"}: $label (Rule ${ruleIndex + 1})',
        fields: <_DialogFieldSpec>[
          _DialogFieldSpec(
            key: 'expr',
            label: isInput ? 'Unary Test (FEEL)' : 'Expression (FEEL)',
            initialValue: initial,
            monospace: true,
            hint: isInput
                ? 'e.g. >= 100 or "gold"'
                : 'e.g. "approved" or score * 2',
            validator: (value) {
              if (value.trim().isEmpty) return null;
              final parsed = FeelParser.parse(
                value,
                dialect: isInput
                    ? FeelDialect.unaryTests
                    : FeelDialect.expression,
              );
              return parsed.diagnostics
                  .where((d) => d.severity == FeelDiagnosticSeverity.error)
                  .firstOrNull
                  ?.message;
            },
          ),
        ],
      ),
    );
    if (res != null && !res.deleted) {
      controller.modeling.setRuleCell(
        ownerId,
        ruleIndex: ruleIndex,
        isInput: isInput,
        columnIndex: colIndex,
        expression: res.values['expr'] ?? '',
      );
    }
  }

  Future<void> _editInputClause(BuildContext context, int index) async {
    if (controller.readOnly) return;
    final clause = table.inputs[index];
    final res = await showDialog<_MultiFieldResult>(
      context: context,
      builder: (_) => _MultiFieldDialog(
        title: 'Edit Input Clause',
        showDelete: true,
        fields: <_DialogFieldSpec>[
          _DialogFieldSpec(
            key: 'label',
            label: 'Label',
            initialValue: clause.label,
          ),
          _DialogFieldSpec(
            key: 'expression',
            label: 'Expression',
            initialValue: clause.expression,
            monospace: true,
            hint: 'e.g. score',
          ),
          _DialogFieldSpec(
            key: 'typeRef',
            label: 'Type Ref',
            initialValue: clause.typeRef ?? '',
            hint: 'e.g. string, number, boolean',
          ),
        ],
      ),
    );
    if (res == null) return;
    if (res.deleted) {
      controller.modeling.removeInputClause(ownerId, index);
    } else {
      controller.modeling.updateInputClause(
        ownerId,
        index,
        label: res.values['label'] ?? '',
        expression: res.values['expression'] ?? '',
        typeRef: res.values['typeRef'] ?? '',
      );
    }
  }

  Future<void> _editOutputClause(BuildContext context, int index) async {
    if (controller.readOnly) return;
    final clause = table.outputs[index];
    final res = await showDialog<_MultiFieldResult>(
      context: context,
      builder: (_) => _MultiFieldDialog(
        title: 'Edit Output Clause',
        showDelete: true,
        fields: <_DialogFieldSpec>[
          _DialogFieldSpec(
            key: 'label',
            label: 'Label',
            initialValue: clause.label,
          ),
          _DialogFieldSpec(
            key: 'name',
            label: 'Output Name',
            initialValue: clause.name,
            monospace: true,
            hint: 'e.g. result',
          ),
          _DialogFieldSpec(
            key: 'typeRef',
            label: 'Type Ref',
            initialValue: clause.typeRef ?? '',
            hint: 'e.g. string, number, boolean',
          ),
        ],
      ),
    );
    if (res == null) return;
    if (res.deleted) {
      controller.modeling.removeOutputClause(ownerId, index);
    } else {
      controller.modeling.updateOutputClause(
        ownerId,
        index,
        label: res.values['label'] ?? '',
        name: res.values['name'] ?? '',
        typeRef: res.values['typeRef'] ?? '',
      );
    }
  }

  Future<void> _editRuleDescription(BuildContext context, int ruleIndex) async {
    if (controller.readOnly) return;
    final initial = table.rules[ruleIndex].description ?? '';
    final res = await showDialog<_MultiFieldResult>(
      context: context,
      builder: (_) => _MultiFieldDialog(
        title: 'Rule ${ruleIndex + 1} Annotation',
        fields: <_DialogFieldSpec>[
          _DialogFieldSpec(
            key: 'desc',
            label: 'Description / Annotation',
            initialValue: initial,
            maxLines: 3,
            hint: 'Optional explanation for this rule',
          ),
        ],
      ),
    );
    if (res != null && !res.deleted) {
      final raw = res.values['desc']?.trim() ?? '';
      controller.modeling.setRuleDescription(
        ownerId,
        ruleIndex,
        raw.isEmpty ? null : raw,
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
                                controller.modeling.setHitPolicy(ownerId, next);
                              }
                            },
                      items: [
                        for (final p in DmnHitPolicy.values)
                          DropdownMenuItem(
                            value: p,
                            child: Text('${p.shortCode} — ${p.xmlValue}'),
                          ),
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
                                    ownerId,
                                    DmnHitPolicy.collect,
                                    aggregation: next,
                                  );
                                }
                              },
                        items: [
                          for (final a in DmnBuiltinAggregator.values)
                            DropdownMenuItem(
                              value: a,
                              child: Text(
                                a == DmnBuiltinAggregator.none
                                    ? 'LIST'
                                    : '${a.symbol} ${a.xmlValue}',
                              ),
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
                          ownerId,
                          label: 'Input ${table.inputs.length + 1}',
                          expression: 'input${table.inputs.length + 1}',
                        ),
                      ),
                      const SizedBox(width: 6),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Output'),
                        onPressed: () => controller.modeling.addOutputClause(
                          ownerId,
                          label: 'Output ${table.outputs.length + 1}',
                          name: 'output${table.outputs.length + 1}',
                        ),
                      ),
                      const SizedBox(width: 6),
                      FilledButton.icon(
                        icon: const Icon(Icons.playlist_add, size: 16),
                        label: const Text('Rule'),
                        onPressed: () => controller.modeling.addRule(ownerId),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (isPhone &&
                (table.inputs.isNotEmpty || table.outputs.isNotEmpty))
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  children: <Widget>[
                    for (var c = 0; c < table.inputs.length; c++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          avatar: const Icon(Icons.input, size: 14),
                          label: Text(
                            table.inputs[c].label.isNotEmpty
                                ? table.inputs[c].label
                                : table.inputs[c].expression,
                          ),
                          onPressed: controller.readOnly
                              ? null
                              : () => _editInputClause(context, c),
                        ),
                      ),
                    for (var c = 0; c < table.outputs.length; c++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ActionChip(
                          avatar: const Icon(Icons.output, size: 14),
                          label: Text(
                            '→ ${table.outputs[c].label.isNotEmpty ? table.outputs[c].label : table.outputs[c].name}',
                          ),
                          onPressed: controller.readOnly
                              ? null
                              : () => _editOutputClause(context, c),
                        ),
                      ),
                  ],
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
                          color: matched
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    Text(
                                      'Rule ${rIdx + 1}',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.labelLarge,
                                    ),
                                    const Spacer(),
                                    if (!controller.readOnly) ...<Widget>[
                                      IconButton(
                                        tooltip: 'Move rule up',
                                        icon: const Icon(
                                          Icons.arrow_upward,
                                          size: 18,
                                        ),
                                        onPressed: rIdx > 0
                                            ? () => controller.modeling
                                                  .reorderRule(
                                                    ownerId,
                                                    rIdx,
                                                    rIdx - 1,
                                                  )
                                            : null,
                                      ),
                                      IconButton(
                                        tooltip: 'Move rule down',
                                        icon: const Icon(
                                          Icons.arrow_downward,
                                          size: 18,
                                        ),
                                        onPressed: rIdx < table.rules.length - 1
                                            ? () => controller.modeling
                                                  .reorderRule(
                                                    ownerId,
                                                    rIdx,
                                                    rIdx + 1,
                                                  )
                                            : null,
                                      ),
                                      IconButton(
                                        tooltip: 'Delete rule',
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                        ),
                                        onPressed: () => controller.modeling
                                            .removeRule(ownerId, rIdx),
                                      ),
                                    ],
                                  ],
                                ),
                                for (var c = 0; c < table.inputs.length; c++)
                                  ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      'WHEN ${table.inputs[c].label.isEmpty ? table.inputs[c].expression : table.inputs[c].label}',
                                    ),
                                    subtitle: Text(
                                      c < rule.inputEntries.length &&
                                              rule.inputEntries[c].isNotEmpty
                                          ? rule.inputEntries[c]
                                          : '- (any)',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                      ),
                                    ),
                                    onTap: () => _editCell(
                                      context,
                                      ruleIndex: rIdx,
                                      isInput: true,
                                      colIndex: c,
                                      initial: c < rule.inputEntries.length
                                          ? rule.inputEntries[c]
                                          : '',
                                      label: table.inputs[c].label,
                                    ),
                                  ),
                                const Divider(height: 8),
                                for (var c = 0; c < table.outputs.length; c++)
                                  ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      'THEN ${table.outputs[c].label.isEmpty ? table.outputs[c].name : table.outputs[c].label}',
                                    ),
                                    subtitle: Text(
                                      c < rule.outputEntries.length
                                          ? rule.outputEntries[c]
                                          : '',
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onTap: () => _editCell(
                                      context,
                                      ruleIndex: rIdx,
                                      isInput: false,
                                      colIndex: c,
                                      initial: c < rule.outputEntries.length
                                          ? rule.outputEntries[c]
                                          : '',
                                      label: table.outputs[c].label,
                                    ),
                                  ),
                                const Divider(height: 8),
                                ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.notes_outlined,
                                    size: 16,
                                  ),
                                  title: Text(
                                    rule.description?.isNotEmpty == true
                                        ? rule.description!
                                        : 'Add annotation…',
                                    style: TextStyle(
                                      fontStyle:
                                          rule.description?.isNotEmpty == true
                                          ? FontStyle.normal
                                          : FontStyle.italic,
                                    ),
                                  ),
                                  onTap: controller.readOnly
                                      ? null
                                      : () => _editRuleDescription(
                                          context,
                                          rIdx,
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
                            DataColumn(
                              label: Text(
                                '${table.hitPolicy.shortCode}${table.aggregation.symbol}',
                              ),
                            ),
                            for (var c = 0; c < table.inputs.length; c++)
                              DataColumn(
                                label: InkWell(
                                  onTap: controller.readOnly
                                      ? null
                                      : () => _editInputClause(context, c),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                      horizontal: 2,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          table.inputs[c].label.isNotEmpty
                                              ? table.inputs[c].label
                                              : table.inputs[c].expression,
                                        ),
                                        Text(
                                          table.inputs[c].expression,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontFamily: 'monospace',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            for (var c = 0; c < table.outputs.length; c++)
                              DataColumn(
                                label: InkWell(
                                  onTap: controller.readOnly
                                      ? null
                                      : () => _editOutputClause(context, c),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                      horizontal: 2,
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          '→ ${table.outputs[c].label.isNotEmpty ? table.outputs[c].label : table.outputs[c].name}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (table.outputs[c].name.isNotEmpty)
                                          Text(
                                            table.outputs[c].name,
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontFamily: 'monospace',
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            const DataColumn(label: Text('Annotation')),
                            if (!controller.readOnly)
                              const DataColumn(label: Text('Actions')),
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
                                        c < table.rules[rIdx].inputEntries.length &&
                                                table
                                                    .rules[rIdx]
                                                    .inputEntries[c]
                                                    .isNotEmpty
                                            ? table.rules[rIdx].inputEntries[c]
                                            : '-',
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                        ),
                                      ),
                                      onTap: () => _editCell(
                                        context,
                                        ruleIndex: rIdx,
                                        isInput: true,
                                        colIndex: c,
                                        initial:
                                            c <
                                                table
                                                    .rules[rIdx]
                                                    .inputEntries
                                                    .length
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
                                        style: const TextStyle(
                                          fontFamily: 'monospace',
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      onTap: () => _editCell(
                                        context,
                                        ruleIndex: rIdx,
                                        isInput: false,
                                        colIndex: c,
                                        initial:
                                            c <
                                                table
                                                    .rules[rIdx]
                                                    .outputEntries
                                                    .length
                                            ? table.rules[rIdx].outputEntries[c]
                                            : '',
                                        label: table.outputs[c].label,
                                      ),
                                    ),
                                  DataCell(
                                    Text(
                                      table.rules[rIdx].description?.isNotEmpty ==
                                              true
                                          ? table.rules[rIdx].description!
                                          : '-',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onTap: controller.readOnly
                                        ? null
                                        : () => _editRuleDescription(
                                            context,
                                            rIdx,
                                          ),
                                  ),
                                  if (!controller.readOnly)
                                    DataCell(
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          IconButton(
                                            tooltip: 'Move rule up',
                                            icon: const Icon(
                                              Icons.arrow_upward,
                                              size: 16,
                                            ),
                                            onPressed: rIdx > 0
                                                ? () => controller.modeling
                                                      .reorderRule(
                                                        ownerId,
                                                        rIdx,
                                                        rIdx - 1,
                                                      )
                                                : null,
                                          ),
                                          IconButton(
                                            tooltip: 'Move rule down',
                                            icon: const Icon(
                                              Icons.arrow_downward,
                                              size: 16,
                                            ),
                                            onPressed:
                                                rIdx < table.rules.length - 1
                                                ? () => controller.modeling
                                                      .reorderRule(
                                                        ownerId,
                                                        rIdx,
                                                        rIdx + 1,
                                                      )
                                                : null,
                                          ),
                                          IconButton(
                                            tooltip: 'Delete rule',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              size: 16,
                                            ),
                                            onPressed: () => controller.modeling
                                                .removeRule(ownerId, rIdx),
                                          ),
                                        ],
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
    required this.ownerId,
    required this.expression,
  });

  final CoimDmnController controller;
  final String ownerId;
  final DmnLiteralExpression expression;

  @override
  State<_LiteralExpressionEditor> createState() =>
      _LiteralExpressionEditorState();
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
                widget.ownerId,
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
    required this.ownerId,
    required this.contextModel,
  });

  final CoimDmnController controller;
  final String ownerId;
  final DmnContext contextModel;

  Future<void> _editEntry(BuildContext context, int index) async {
    if (controller.readOnly) return;
    final entry = contextModel.entries[index];
    final expr = entry.value is DmnLiteralExpression
        ? (entry.value! as DmnLiteralExpression).text
        : '';
    final res = await showDialog<_MultiFieldResult>(
      context: context,
      builder: (_) => _MultiFieldDialog(
        title: 'Edit Context Entry',
        showDelete: true,
        fields: <_DialogFieldSpec>[
          _DialogFieldSpec(
            key: 'name',
            label: 'Variable Name',
            initialValue: entry.variable?.name ?? '',
            hint: 'Leave empty for final result expression',
          ),
          _DialogFieldSpec(
            key: 'expr',
            label: 'FEEL Expression',
            initialValue: expr,
            monospace: true,
            maxLines: 3,
            validator: (value) {
              if (value.trim().isEmpty) return null;
              final parsed = FeelParser.parse(value);
              return parsed.diagnostics
                  .where((d) => d.severity == FeelDiagnosticSeverity.error)
                  .firstOrNull
                  ?.message;
            },
          ),
        ],
      ),
    );
    if (res == null) return;
    if (res.deleted) {
      controller.modeling.removeContextEntry(ownerId, index);
    } else {
      controller.modeling.setContextEntry(
        ownerId,
        index: index,
        name: res.values['name']?.trim() ?? '',
        expression: res.values['expr'] ?? '',
      );
    }
  }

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
                    ? (contextModel.entries[i].value! as DmnLiteralExpression)
                          .text
                    : '',
                style: const TextStyle(fontFamily: 'monospace'),
              ),
              onTap: controller.readOnly ? null : () => _editEntry(context, i),
              trailing: controller.readOnly
                  ? null
                  : IconButton(
                      tooltip: 'Delete entry',
                      icon: const Icon(Icons.delete_outline, size: 18),
                      onPressed: () =>
                          controller.modeling.removeContextEntry(ownerId, i),
                    ),
            ),
          ),
        if (!controller.readOnly)
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add Context Entry'),
            onPressed: () => controller.modeling.setContextEntry(
              ownerId,
              index: contextModel.entries.length,
              name: 'entry_${contextModel.entries.length + 1}',
              expression: '0',
            ),
          ),
      ],
    );
  }
}

final class _DialogFieldSpec {
  const _DialogFieldSpec({
    required this.key,
    required this.label,
    required this.initialValue,
    this.hint,
    this.monospace = false,
    this.maxLines = 1,
    this.validator,
  });

  final String key;
  final String label;
  final String initialValue;
  final String? hint;
  final bool monospace;
  final int maxLines;
  final String? Function(String value)? validator;
}

final class _MultiFieldResult {
  const _MultiFieldResult({
    this.values = const <String, String>{},
    this.deleted = false,
  });

  final Map<String, String> values;
  final bool deleted;
}

class _MultiFieldDialog extends StatefulWidget {
  const _MultiFieldDialog({
    required this.title,
    required this.fields,
    this.showDelete = false,
  });

  final String title;
  final List<_DialogFieldSpec> fields;
  final bool showDelete;

  @override
  State<_MultiFieldDialog> createState() => _MultiFieldDialogState();
}

class _MultiFieldDialogState extends State<_MultiFieldDialog> {
  late final Map<String, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = <String, TextEditingController>{
      for (final f in widget.fields)
        f.key: TextEditingController(text: f.initialValue),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < widget.fields.length; i++) ...<Widget>[
              if (i > 0) const SizedBox(height: 12),
              TextField(
                controller: _controllers[widget.fields[i].key],
                autofocus: i == 0,
                maxLines: widget.fields[i].maxLines,
                style: widget.fields[i].monospace
                    ? const TextStyle(fontFamily: 'monospace')
                    : null,
                onChanged: widget.fields[i].validator != null
                    ? (_) => setState(() {})
                    : null,
                decoration: InputDecoration(
                  labelText: widget.fields[i].label,
                  hintText: widget.fields[i].hint,
                  border: const OutlineInputBorder(),
                  errorText: widget.fields[i].validator?.call(
                    _controllers[widget.fields[i].key]!.text,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        if (widget.showDelete)
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () =>
                Navigator.pop(context, const _MultiFieldResult(deleted: true)),
            child: const Text('Delete'),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            _MultiFieldResult(
              values: <String, String>{
                for (final f in widget.fields) f.key: _controllers[f.key]!.text,
              },
            ),
          ),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
