import 'package:coim_diagram_core/erd_editing.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../viewer.dart';
import 'coim_erd_controller.dart';

/// Adaptive inspector panel editing tables, columns (PK/FK/UK/NN/type/reorder),
/// indexes, check constraints, relationships (cardinality, referential actions,
/// M:N junction materialization), notes, and validation diagnostics.
class ErdInspectorPanel extends StatelessWidget {
  const ErdInspectorPanel({
    super.key,
    required this.controller,
    this.showValidation = false,
  });

  final CoimErdController controller;
  final bool showValidation;

  @override
  Widget build(BuildContext context) {
    final l10n = ErdLocalizations.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (showValidation) {
          return _ValidationList(controller: controller);
        }
        final sel = controller.primarySelection;
        final bo = sel?.businessObject;
        if (bo is ErdTable) {
          return _TableInspector(controller: controller, table: bo);
        }
        if (bo is ErdRelationship) {
          return _RelationshipInspector(controller: controller, rel: bo);
        }
        if (bo is ErdNote) {
          return _NoteInspector(controller: controller, note: bo);
        }
        return _SchemaSummary(controller: controller, l10n: l10n);
      },
    );
  }
}

class _SchemaSummary extends StatelessWidget {
  const _SchemaSummary({required this.controller, required this.l10n});

  final CoimErdController controller;
  final ErdLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final doc = controller.document;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        Text(
          doc?.name ?? 'Schema',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 6),
        Text(
          '${doc?.tables.length ?? 0} ${l10n.tables.toLowerCase()} • '
          '${doc?.relationships.length ?? 0} ${l10n.relationships.toLowerCase()} • '
          '${doc?.dialect.name ?? ''}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        SegmentedButton<ErdModelingMode>(
          segments: <ButtonSegment<ErdModelingMode>>[
            ButtonSegment<ErdModelingMode>(
              value: ErdModelingMode.physical,
              label: Text(l10n.physicalMode),
            ),
            ButtonSegment<ErdModelingMode>(
              value: ErdModelingMode.logical,
              label: Text(l10n.logicalMode),
            ),
          ],
          selected: <ErdModelingMode>{controller.modelingMode},
          onSelectionChanged: (s) => controller.setModelingMode(s.first),
        ),
        const SizedBox(height: 16),
        Text(
          'Select a table, column, relationship, or note to edit its properties.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _TableInspector extends StatefulWidget {
  const _TableInspector({required this.controller, required this.table});

  final CoimErdController controller;
  final ErdTable table;

  @override
  State<_TableInspector> createState() => _TableInspectorState();
}

class _TableInspectorState extends State<_TableInspector> {
  late TextEditingController _nameCtrl;
  late TextEditingController _logicalCtrl;
  late TextEditingController _schemaCtrl;

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  void _syncControllers() {
    _nameCtrl = TextEditingController(text: widget.table.name);
    _logicalCtrl = TextEditingController(text: widget.table.logicalName);
    _schemaCtrl = TextEditingController(text: widget.table.schema ?? '');
  }

  @override
  void didUpdateWidget(covariant _TableInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.table.id != widget.table.id) {
      _nameCtrl.dispose();
      _logicalCtrl.dispose();
      _schemaCtrl.dispose();
      _syncControllers();
    } else {
      if (_nameCtrl.text != widget.table.name) {
        _nameCtrl.text = widget.table.name;
      }
      if (_logicalCtrl.text != widget.table.logicalName) {
        _logicalCtrl.text = widget.table.logicalName;
      }
      if (_schemaCtrl.text != (widget.table.schema ?? '')) {
        _schemaCtrl.text = widget.table.schema ?? '';
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _logicalCtrl.dispose();
    _schemaCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.table;
    final ctrl = widget.controller;
    final otherTables = (ctrl.document?.tables ?? const <ErdTable>[])
        .where((other) => other.id != t.id)
        .toList();

    return ListView(
      padding: const EdgeInsets.all(12),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                t.qualifiedName,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            IconButton(
              tooltip: t.collapsed ? 'Expand table' : 'Collapse table',
              icon: Icon(
                t.collapsed ? Icons.unfold_more : Icons.unfold_less,
                size: 18,
              ),
              onPressed: ctrl.readOnly
                  ? null
                  : () => ctrl.modeling.updateTable(
                      t.id,
                      collapsed: !t.collapsed,
                    ),
            ),
            IconButton(
              tooltip: 'Delete table',
              icon: const Icon(Icons.delete_outline, size: 18),
              onPressed: ctrl.readOnly
                  ? null
                  : () => ctrl.modeling.deleteTable(t.id),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameCtrl,
          readOnly: ctrl.readOnly,
          decoration: const InputDecoration(
            labelText: 'Physical Name',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          onSubmitted: (v) => ctrl.modeling.updateTable(t.id, name: v.trim()),
          onEditingComplete: () =>
              ctrl.modeling.updateTable(t.id, name: _nameCtrl.text.trim()),
        ),
        const SizedBox(height: 8),
        Row(
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: _logicalCtrl,
                readOnly: ctrl.readOnly,
                decoration: const InputDecoration(
                  labelText: 'Logical Name',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (v) =>
                    ctrl.modeling.updateTable(t.id, logicalName: v.trim()),
                onEditingComplete: () => ctrl.modeling.updateTable(
                  t.id,
                  logicalName: _logicalCtrl.text.trim(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 96,
              child: TextField(
                controller: _schemaCtrl,
                readOnly: ctrl.readOnly,
                decoration: const InputDecoration(
                  labelText: 'Schema',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (v) =>
                    ctrl.modeling.updateTable(t.id, schema: v.trim()),
                onEditingComplete: () => ctrl.modeling.updateTable(
                  t.id,
                  schema: _schemaCtrl.text.trim(),
                ),
              ),
            ),
          ],
        ),
        if (!ctrl.readOnly)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Save'),
              onPressed: () {
                ctrl.modeling.updateTable(
                  t.id,
                  name: _nameCtrl.text.trim(),
                  logicalName: _logicalCtrl.text.trim(),
                  schema: _schemaCtrl.text.trim(),
                );
                FocusScope.of(context).unfocus();
              },
            ),
          ),
        const Divider(height: 22),
        Row(
          children: <Widget>[
            Text(
              'Columns (${t.columns.length})',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const Spacer(),
            if (!ctrl.readOnly)
              TextButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add'),
                onPressed: () => ctrl.modeling.addColumn(
                  t.id,
                  name: 'col_${t.columns.length + 1}',
                  dataType: 'VARCHAR(255)',
                ),
              ),
          ],
        ),
        for (var i = 0; i < t.columns.length; i++)
          _ColumnCard(
            key: ValueKey<String>(t.columns[i].id),
            controller: ctrl,
            table: t,
            column: t.columns[i],
            index: i,
            totalCount: t.columns.length,
          ),
        if (!ctrl.readOnly && otherTables.isNotEmpty) ...<Widget>[
          const Divider(height: 22),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              OutlinedButton.icon(
                icon: const Icon(Icons.link, size: 16),
                label: const Text('Link FK'),
                onPressed: () => _showLinkDialog(
                  context,
                  ctrl,
                  t,
                  otherTables,
                  manyToMany: false,
                ),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.call_split, size: 16),
                label: const Text('M:N Junction'),
                onPressed: () => _showLinkDialog(
                  context,
                  ctrl,
                  t,
                  otherTables,
                  manyToMany: true,
                ),
              ),
            ],
          ),
        ],
        if (t.indexes.isNotEmpty) ...<Widget>[
          const Divider(height: 22),
          Text(
            'Indexes (${t.indexes.length})',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          for (final idx in t.indexes)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(idx.name),
              subtitle: Text(
                '${idx.isUnique ? 'UNIQUE • ' : ''}'
                '${idx.columnIds.map((id) => t.columnById(id)?.name ?? id).join(', ')}',
              ),
              trailing: ctrl.readOnly
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close, size: 16),
                      onPressed: () => ctrl.modeling.removeIndex(t.id, idx.id),
                    ),
            ),
        ],
      ],
    );
  }

  Future<void> _showLinkDialog(
    BuildContext context,
    CoimErdController ctrl,
    ErdTable src,
    List<ErdTable> targets, {
    required bool manyToMany,
  }) async {
    var selectedTargetId = targets.first.id;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(
            manyToMany ? 'Materialize M:N Junction' : 'Create Foreign Key',
          ),
          content: DropdownButton<String>(
            isExpanded: true,
            value: selectedTargetId,
            items: targets
                .map(
                  (tbl) => DropdownMenuItem<String>(
                    value: tbl.id,
                    child: Text(tbl.qualifiedName),
                  ),
                )
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => selectedTargetId = v);
            },
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (manyToMany) {
                  ctrl.modeling.materializeManyToMany(
                    tableAId: src.id,
                    tableBId: selectedTargetId,
                  );
                } else {
                  ctrl.modeling.createRelationship(
                    sourceTableId: src.id,
                    targetTableId: selectedTargetId,
                  );
                }
                Navigator.of(ctx).pop();
              },
              child: const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColumnCard extends StatelessWidget {
  const _ColumnCard({
    super.key,
    required this.controller,
    required this.table,
    required this.column,
    required this.index,
    required this.totalCount,
  });

  final CoimErdController controller;
  final ErdTable table;
  final ErdColumn column;
  final int index;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final highlighted =
        controller.selectedColumnKey == '${table.id}::${column.id}';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      elevation: highlighted ? 2 : 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: highlighted
              ? Theme.of(context).colorScheme.primary
              : Theme.of(context).dividerColor,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    '${column.name}  •  ${column.dataType}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!controller.readOnly && index > 0)
                  IconButton(
                    iconSize: 16,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: () => controller.modeling.reorderColumn(
                      table.id,
                      index,
                      index - 1,
                    ),
                  ),
                if (!controller.readOnly)
                  IconButton(
                    iconSize: 16,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () =>
                        controller.modeling.removeColumn(table.id, column.id),
                  ),
              ],
            ),
            Wrap(
              spacing: 4,
              children: <Widget>[
                FilterChip(
                  label: const Text('PK', style: TextStyle(fontSize: 10)),
                  selected: column.isPrimaryKey,
                  visualDensity: VisualDensity.compact,
                  onSelected: controller.readOnly
                      ? null
                      : (v) => controller.modeling.updateColumn(
                          table.id,
                          column.id,
                          isPrimaryKey: v,
                        ),
                ),
                FilterChip(
                  label: const Text('UQ', style: TextStyle(fontSize: 10)),
                  selected: column.isUnique,
                  visualDensity: VisualDensity.compact,
                  onSelected: controller.readOnly
                      ? null
                      : (v) => controller.modeling.updateColumn(
                          table.id,
                          column.id,
                          isUnique: v,
                        ),
                ),
                FilterChip(
                  label: const Text('NN', style: TextStyle(fontSize: 10)),
                  selected: !column.isNullable,
                  visualDensity: VisualDensity.compact,
                  onSelected: controller.readOnly
                      ? null
                      : (v) => controller.modeling.updateColumn(
                          table.id,
                          column.id,
                          isNullable: !v,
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

class _RelationshipInspector extends StatelessWidget {
  const _RelationshipInspector({required this.controller, required this.rel});

  final CoimErdController controller;
  final ErdRelationship rel;

  @override
  Widget build(BuildContext context) {
    final doc = controller.document;
    final srcName =
        doc?.tableById(rel.sourceTableId)?.name ?? rel.sourceTableId;
    final tgtName =
        doc?.tableById(rel.targetTableId)?.name ?? rel.targetTableId;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                rel.name ?? 'Relationship',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            if (!controller.readOnly)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => controller.modeling.deleteRelationship(rel.id),
              ),
          ],
        ),
        Text(
          '$srcName → $tgtName',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<ErdCardinality>(
          initialValue: rel.sourceCardinality,
          decoration: const InputDecoration(
            labelText: 'Source Cardinality',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: ErdCardinality.values
              .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
              .toList(),
          onChanged: controller.readOnly
              ? null
              : (v) {
                  if (v != null) {
                    controller.modeling.updateRelationship(
                      rel.id,
                      sourceCardinality: v,
                    );
                  }
                },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<ErdCardinality>(
          initialValue: rel.targetCardinality,
          decoration: const InputDecoration(
            labelText: 'Target Cardinality',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: ErdCardinality.values
              .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
              .toList(),
          onChanged: controller.readOnly
              ? null
              : (v) {
                  if (v != null) {
                    controller.modeling.updateRelationship(
                      rel.id,
                      targetCardinality: v,
                    );
                  }
                },
        ),
        const SizedBox(height: 10),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Identifying (solid line)'),
          value: rel.identifying,
          onChanged: controller.readOnly
              ? null
              : (v) => controller.modeling.updateRelationship(
                  rel.id,
                  identifying: v,
                ),
        ),
        DropdownButtonFormField<ErdReferentialAction>(
          initialValue: rel.onDelete,
          decoration: const InputDecoration(
            labelText: 'ON DELETE',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: ErdReferentialAction.values
              .map((a) => DropdownMenuItem(value: a, child: Text(a.name)))
              .toList(),
          onChanged: controller.readOnly
              ? null
              : (v) {
                  if (v != null) {
                    controller.modeling.updateRelationship(rel.id, onDelete: v);
                  }
                },
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<ErdReferentialAction>(
          initialValue: rel.onUpdate,
          decoration: const InputDecoration(
            labelText: 'ON UPDATE',
            isDense: true,
            border: OutlineInputBorder(),
          ),
          items: ErdReferentialAction.values
              .map((a) => DropdownMenuItem(value: a, child: Text(a.name)))
              .toList(),
          onChanged: controller.readOnly
              ? null
              : (v) {
                  if (v != null) {
                    controller.modeling.updateRelationship(rel.id, onUpdate: v);
                  }
                },
        ),
      ],
    );
  }
}

class _NoteInspector extends StatefulWidget {
  const _NoteInspector({required this.controller, required this.note});

  final CoimErdController controller;
  final ErdNote note;

  @override
  State<_NoteInspector> createState() => _NoteInspectorState();
}

class _NoteInspectorState extends State<_NoteInspector> {
  late TextEditingController _textCtrl;

  @override
  void initState() {
    super.initState();
    _textCtrl = TextEditingController(text: widget.note.text);
  }

  @override
  void didUpdateWidget(covariant _NoteInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.note.id != widget.note.id) {
      _textCtrl.dispose();
      _textCtrl = TextEditingController(text: widget.note.text);
    } else if (_textCtrl.text != widget.note.text) {
      _textCtrl.text = widget.note.text;
    }
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final note = widget.note;
    return ListView(
      padding: const EdgeInsets.all(14),
      children: <Widget>[
        Row(
          children: <Widget>[
            Text('Note', style: Theme.of(context).textTheme.titleSmall),
            const Spacer(),
            if (!ctrl.readOnly)
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => ctrl.modeling.deleteNote(note.id),
              ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _textCtrl,
          maxLines: 5,
          readOnly: ctrl.readOnly,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onSubmitted: (v) => ctrl.modeling.updateNote(note.id, text: v),
        ),
        if (!ctrl.readOnly)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              icon: const Icon(Icons.check, size: 16),
              label: const Text('Save'),
              onPressed: () {
                ctrl.modeling.updateNote(note.id, text: _textCtrl.text);
                FocusScope.of(context).unfocus();
              },
            ),
          ),
      ],
    );
  }
}

class _ValidationList extends StatelessWidget {
  const _ValidationList({required this.controller});

  final CoimErdController controller;

  @override
  Widget build(BuildContext context) {
    final issues = controller.validate();
    if (issues.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No schema validation issues found.'),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: issues.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, idx) {
        final issue = issues[idx];
        final isError = issue.severity == ErdDiagnosticSeverity.error;
        return ListTile(
          dense: true,
          leading: Icon(
            isError ? Icons.error_outline : Icons.warning_amber_rounded,
            color: isError ? Colors.red : Colors.amber.shade800,
            size: 18,
          ),
          title: Text(issue.message),
          subtitle: Text(issue.ruleId),
          onTap: issue.elementId == null
              ? null
              : () {
                  final el = controller.modeler.elementRegistry.get(
                    issue.elementId!,
                  );
                  if (el != null) {
                    controller.selection.select(el);
                    controller.viewport.scrollToElement(el);
                  }
                },
        );
      },
    );
  }
}
