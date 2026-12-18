import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/coim_bpmn_controller.dart';
import 'bpmn_feel_editor.dart';

/// Native BPMN 2.0 / Camunda 7 / Zeebe / custom properties editor driven by
/// registered [BpmnPropertiesProvider]s with single & multi-selection support.
class BpmnPropertiesPanel extends StatelessWidget {
  const BpmnPropertiesPanel({super.key, required this.controller});

  final CoimBpmnController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final selected = controller.selectedElements;
        if (selected.length > 1) {
          return _buildMultiSelection(context, l10n, selected);
        }

        final target =
            controller.primarySelection ??
            controller.modeler.canvas.rootElement;
        if (target == null) {
          return Center(child: Text(l10n.noDiagramLoaded));
        }

        final bo = getBusinessObject(target);
        final title = getLabel(target).isNotEmpty
            ? getLabel(target)
            : (bo?.moddleType ?? target.type);
        final subtitle = bo?.moddleType ?? target.type;
        final groups = controller.getPropertyGroups(target);

        return Material(
          elevation: 1,
          color: Theme.of(context).colorScheme.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _Header(title: title, subtitle: subtitle),
              Expanded(
                child: ListView.builder(
                  itemCount: groups.length,
                  itemBuilder: (context, idx) {
                    final group = groups[idx];
                    return ExpansionTile(
                      key: ValueKey<String>(group.id),
                      dense: true,
                      visualDensity: VisualDensity.compact,
                      initiallyExpanded: group.initiallyExpanded,
                      title: Text(
                        group.label,
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                      children: <Widget>[
                        for (final field in group.fields)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: _buildField(context, l10n, target, field),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMultiSelection(
    BuildContext context,
    BpmnLocalizations l10n,
    List<DiagramElement> selected,
  ) {
    final groups = controller.getMultiSelectionPropertyGroups(selected);
    return Material(
      elevation: 1,
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _Header(
            title: l10n.multipleSelected(selected.length),
            subtitle: selected
                .take(4)
                .map((e) => getBusinessObject(e)?.moddleType ?? e.type)
                .join(', '),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                OutlinedButton.icon(
                  icon: const Icon(Icons.align_horizontal_left, size: 16),
                  label: Text(l10n.alignLeft),
                  onPressed: controller.readOnly
                      ? null
                      : () => controller.alignSelected(AlignDirection.left),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.align_vertical_center, size: 16),
                  label: Text(l10n.alignCenterVertical),
                  onPressed: controller.readOnly
                      ? null
                      : () => controller.alignSelected(AlignDirection.middle),
                ),
                if (selected.length >= 3)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.horizontal_distribute, size: 16),
                    label: Text(l10n.distributeHorizontally),
                    onPressed: controller.readOnly
                        ? null
                        : () => controller.distributeSelected(
                            DistributeAxis.horizontal,
                          ),
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy, size: 16),
                  label: Text(l10n.duplicate),
                  onPressed: controller.readOnly
                      ? null
                      : controller.duplicateSelected,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: groups.length,
              itemBuilder: (context, idx) {
                final group = groups[idx];
                return ExpansionTile(
                  key: ValueKey<String>(group.id),
                  initiallyExpanded: group.initiallyExpanded,
                  title: Text(
                    group.label,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                  children: <Widget>[
                    for (final field in group.fields)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: _buildField(
                          context,
                          l10n,
                          selected.first,
                          field,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildField(
    BuildContext context,
    BpmnLocalizations l10n,
    DiagramElement target,
    BpmnPropertyField field,
  ) {
    switch (field.kind) {
      case BpmnPropertyFieldKind.checkbox:
        return CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(field.label),
          value: field.value == true,
          onChanged: field.readOnly
              ? null
              : (val) => field.onChanged(val == true),
        );

      case BpmnPropertyFieldKind.dropdown:
        final current = '${field.value ?? ''}';
        return DropdownButtonFormField<String>(
          key: ValueKey<String>('${target.id}::${field.id}::$current'),
          isExpanded: true,
          initialValue: field.options.any((o) => o.value == current)
              ? current
              : (field.options.isNotEmpty ? field.options.first.value : null),
          decoration: InputDecoration(
            labelText: field.label,
            helperText: field.helperText,
            isDense: true,
            border: const OutlineInputBorder(),
          ),
          items: <DropdownMenuItem<String>>[
            for (final opt in field.options)
              DropdownMenuItem<String>(
                value: opt.value,
                child: Text(opt.label, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: field.readOnly ? null : (v) => field.onChanged(v),
        );

      case BpmnPropertyFieldKind.keyValueList:
        final map = field.value is Map
            ? Map<String, String>.from(field.value! as Map)
            : <String, String>{};
        return _KeyValueListEditor(
          key: ValueKey<String>(
            '${target.id}::${field.id}::${map.entries.map((e) => "${e.key}=${e.value}").join("&")}',
          ),
          label: field.label,
          addLabel: l10n.addEntry,
          initialMap: map,
          readOnly: field.readOnly,
          onChanged: (next) => field.onChanged(next),
        );

      case BpmnPropertyFieldKind.color:
        return _ColorSwatchField(
          key: ValueKey<String>('${target.id}::${field.id}::${field.value}'),
          label: field.label,
          value: '${field.value ?? ''}',
          readOnly: field.readOnly,
          onChanged: (next) => field.onChanged(next),
        );

      case BpmnPropertyFieldKind.text:
      case BpmnPropertyFieldKind.multiline:
      case BpmnPropertyFieldKind.number:
        final val = '${field.value ?? ''}';
        return _CommitOnBlurTextField(
          key: ValueKey<String>('${target.id}::${field.id}::$val'),
          field: field,
          initialValue: val,
        );

      case BpmnPropertyFieldKind.feel:
        final val = '${field.value ?? ''}';
        final mergedVars = <FeelVariableInfo>[
          ...controller.extractFeelVariables(target),
          ...field.feelVariables,
        ];
        return BpmnFeelEditor(
          key: ValueKey<String>('${target.id}::${field.id}::$val'),
          label: field.label,
          helperText: field.helperText,
          initialValue: val,
          mode: field.feelMode,
          dialect: field.feelDialect,
          variables: mergedVars,
          readOnly: field.readOnly,
          validator: field.validator == null
              ? null
              : (v) => field.validator!(v),
          onCommit: (next) => field.onChanged(next),
        );

      case BpmnPropertyFieldKind.collection:
        return _CollectionFieldWidget(
          label: field.label,
          helperText: field.helperText,
          addLabel: field.addItemLabel ?? l10n.addEntry,
          emptyText: field.emptyCollectionText,
          items: field.collectionItems,
          readOnly: field.readOnly,
          onAddItem: field.onAddItem,
          itemFieldBuilder: (childField) =>
              _buildField(context, l10n, target, childField),
        );

      case BpmnPropertyFieldKind.actionRow:
        return _ActionRowFieldWidget(field: field);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _ColorSwatchField extends StatelessWidget {
  const _ColorSwatchField({
    super.key,
    required this.label,
    required this.value,
    required this.readOnly,
    required this.onChanged,
  });

  final String label;
  final String value;
  final bool readOnly;
  final void Function(String nextValue) onChanged;

  static const List<({String label, String hex})> _palette =
      <({String label, String hex})>[
        (label: 'Default', hex: ''),
        (label: 'White', hex: '#ffffff'),
        (label: 'Slate', hex: '#475569'),
        (label: 'Blue', hex: '#dbeafe'),
        (label: 'Blue Ink', hex: '#1d4ed8'),
        (label: 'Teal', hex: '#ccfbf1'),
        (label: 'Green', hex: '#15803d'),
        (label: 'Amber', hex: '#fef3c7'),
        (label: 'Orange', hex: '#b45309'),
        (label: 'Rose', hex: '#ffe4e6'),
        (label: 'Red', hex: '#b91c1c'),
        (label: 'Violet', hex: '#ede9fe'),
      ];

  @override
  Widget build(BuildContext context) {
    final normalized = value.trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final preset in _palette)
              Tooltip(
                message: preset.label,
                child: Semantics(
                  button: true,
                  selected: normalized == preset.hex,
                  label: '$label: ${preset.label}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: readOnly ? null : () => onChanged(preset.hex),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: preset.hex.isEmpty
                            ? Theme.of(context).colorScheme.surface
                            : (parseCssColor(preset.hex) ??
                                  const Color(0xFFFFFFFF)),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: normalized == preset.hex
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).dividerColor,
                          width: normalized == preset.hex ? 2.5 : 1.2,
                        ),
                      ),
                      child: preset.hex.isEmpty
                          ? const Icon(Icons.format_color_reset, size: 14)
                          : (normalized == preset.hex
                                ? Icon(
                                    Icons.check,
                                    size: 14,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  )
                                : null),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _KeyValueListEditor extends StatefulWidget {
  const _KeyValueListEditor({
    super.key,
    required this.label,
    required this.addLabel,
    required this.initialMap,
    required this.readOnly,
    required this.onChanged,
  });

  final String label;
  final String addLabel;
  final Map<String, String> initialMap;
  final bool readOnly;
  final void Function(Map<String, String> nextMap) onChanged;

  @override
  State<_KeyValueListEditor> createState() => _KeyValueListEditorState();
}

class _KeyValueListEditorState extends State<_KeyValueListEditor> {
  final TextEditingController _newKeyCtrl = TextEditingController();
  final TextEditingController _newValCtrl = TextEditingController();

  @override
  void dispose() {
    _newKeyCtrl.dispose();
    _newValCtrl.dispose();
    super.dispose();
  }

  void _addEntry() {
    final k = _newKeyCtrl.text.trim();
    if (k.isEmpty) return;
    final next = Map<String, String>.of(widget.initialMap)
      ..[k] = _newValCtrl.text;
    _newKeyCtrl.clear();
    _newValCtrl.clear();
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final map = widget.initialMap;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(widget.label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 6),
        for (final e in map.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: TextFormField(
                    key: ValueKey<String>('${e.key}::${e.value}'),
                    initialValue: e.value,
                    readOnly: widget.readOnly,
                    decoration: InputDecoration(
                      labelText: e.key,
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onFieldSubmitted: (next) {
                      final updated = Map<String, String>.of(map)
                        ..[e.key] = next;
                      widget.onChanged(updated);
                    },
                  ),
                ),
                if (!widget.readOnly)
                  IconButton(
                    tooltip: 'Remove ${e.key}',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      final updated = Map<String, String>.of(map)
                        ..remove(e.key);
                      widget.onChanged(updated);
                    },
                  ),
              ],
            ),
          ),
        if (!widget.readOnly)
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _newKeyCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Key',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TextField(
                  controller: _newValCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Value',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _addEntry(),
                ),
              ),
              const SizedBox(width: 4),
              FilledButton.tonal(
                onPressed: _addEntry,
                child: Text(widget.addLabel),
              ),
            ],
          ),
      ],
    );
  }
}

class _CommitOnBlurTextField extends StatefulWidget {
  const _CommitOnBlurTextField({
    super.key,
    required this.field,
    required this.initialValue,
  });

  final BpmnPropertyField field;
  final String initialValue;

  @override
  State<_CommitOnBlurTextField> createState() => _CommitOnBlurTextFieldState();
}

class _CommitOnBlurTextFieldState extends State<_CommitOnBlurTextField> {
  late final TextEditingController _ctrl;
  late final FocusNode _focus;
  late String _lastCommitted;
  String? _error;

  @override
  void initState() {
    super.initState();
    _lastCommitted = widget.initialValue;
    _ctrl = TextEditingController(text: widget.initialValue);
    _focus = FocusNode()
      ..addListener(() {
        if (!_focus.hasFocus) {
          _commit();
        }
      });
  }

  void _commit() {
    final text = _ctrl.text;
    final err = widget.field.validator?.call(text);
    if (err != _error && mounted) {
      setState(() => _error = err);
    }
    if (err == null && text != _lastCommitted) {
      _lastCommitted = text;
      widget.field.onChanged(text);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _ctrl,
      focusNode: _focus,
      readOnly: widget.field.readOnly,
      maxLines: widget.field.kind == BpmnPropertyFieldKind.multiline ? 3 : 1,
      keyboardType: widget.field.kind == BpmnPropertyFieldKind.number
          ? TextInputType.number
          : TextInputType.text,
      decoration: InputDecoration(
        labelText: widget.field.label,
        helperText: widget.field.helperText,
        errorText: _error,
        isDense: true,
        border: const OutlineInputBorder(),
      ),
      onChanged: (text) {
        final err = widget.field.validator?.call(text);
        if (err != _error) {
          setState(() => _error = err);
        }
      },
      onSubmitted: (_) => _commit(),
    );
  }
}

class _CollectionFieldWidget extends StatelessWidget {
  const _CollectionFieldWidget({
    required this.label,
    required this.addLabel,
    required this.items,
    required this.readOnly,
    required this.itemFieldBuilder,
    this.helperText,
    this.emptyText,
    this.onAddItem,
  });

  final String label;
  final String? helperText;
  final String addLabel;
  final String? emptyText;
  final List<BpmnPropertyCollectionItem> items;
  final bool readOnly;
  final VoidCallback? onAddItem;
  final Widget Function(BpmnPropertyField field) itemFieldBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                '$label (${items.length})',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (!readOnly && onAddItem != null)
              FilledButton.tonalIcon(
                onPressed: onAddItem,
                icon: const Icon(Icons.add, size: 16),
                label: Text(addLabel),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                ),
              ),
          ],
        ),
        if (helperText != null && helperText!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              helperText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 6),
        if (items.isEmpty)
          Text(
            emptyText ?? 'No items configured.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          )
        else
          for (final item in items)
            Card(
              key: ValueKey<String>(item.id),
              margin: const EdgeInsets.only(bottom: 8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(color: theme.dividerColor),
              ),
              child: ExpansionTile(
                initiallyExpanded: item.initiallyExpanded,
                tilePadding: const EdgeInsets.fromLTRB(12, 0, 4, 0),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                title: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: item.subtitle != null && item.subtitle!.isNotEmpty
                    ? Text(
                        item.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      )
                    : null,
                trailing: (!readOnly && item.onDelete != null)
                    ? IconButton(
                        tooltip: 'Delete ${item.title}',
                        icon: Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: cs.error,
                        ),
                        onPressed: item.onDelete,
                      )
                    : null,
                children: <Widget>[
                  for (final childField in item.fields)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: itemFieldBuilder(childField),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}

class _ActionRowFieldWidget extends StatelessWidget {
  const _ActionRowFieldWidget({required this.field});

  final BpmnPropertyField field;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bg = field.isWarning
        ? cs.errorContainer.withValues(alpha: 0.35)
        : cs.surfaceContainerHighest.withValues(alpha: 0.55);
    final borderColor = field.isWarning ? cs.error : theme.dividerColor;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  field.label,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (field.badgeText != null && field.badgeText!.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: field.isWarning ? cs.error : cs.primaryContainer,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    field.badgeText!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: field.isWarning
                          ? cs.onError
                          : cs.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          if (field.helperText != null &&
              field.helperText!.isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              field.helperText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: field.isWarning ? cs.error : cs.onSurfaceVariant,
              ),
            ),
          ],
          if (field.actions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (final act in field.actions)
                  if (act.isPrimary)
                    FilledButton.icon(
                      onPressed: field.readOnly || act.onPressed == null
                          ? null
                          : () => act.onPressed!(context),
                      icon: Icon(act.icon ?? Icons.bolt, size: 16),
                      label: Text(act.label),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: field.readOnly || act.onPressed == null
                          ? null
                          : () => act.onPressed!(context),
                      icon: Icon(
                        act.icon ?? Icons.tune,
                        size: 16,
                        color: act.isDestructive ? cs.error : null,
                      ),
                      label: Text(
                        act.label,
                        style: act.isDestructive
                            ? TextStyle(color: cs.error)
                            : null,
                      ),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
