import 'package:coim_diagram_flutter/coim_diagram_flutter.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_extension_contracts.dart';
import '../controller/coim_bpmn_controller.dart';

/// Searchable BPMN element & tool palette supporting docked desktop sidebars,
/// compact tablet rails, and smartphone bottom sheets.
class BpmnPalette extends StatefulWidget {
  const BpmnPalette({
    super.key,
    required this.controller,
    this.compact = false,
    this.onEntryTriggered,
  });

  final CoimBpmnController controller;
  final bool compact;
  final VoidCallback? onEntryTriggered;

  @override
  State<BpmnPalette> createState() => _BpmnPaletteState();
}

class _BpmnPaletteState extends State<BpmnPalette> {
  String _query = '';

  bool _isToolActive(BpmnPaletteEntry e) {
    final tool = widget.controller.interaction.activeTool;
    return switch (e.id) {
      'select-tool' => tool == DiagramToolMode.select,
      'hand-tool' => tool == DiagramToolMode.hand,
      'lasso-tool' => tool == DiagramToolMode.lasso,
      'space-tool' => tool == DiagramToolMode.space,
      'global-connect-tool' => tool == DiagramToolMode.connect,
      _ => false,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    final entries = widget.controller.getPaletteEntries();
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? entries
        : entries
              .where(
                (e) =>
                    e.label.toLowerCase().contains(q) ||
                    e.group.toLowerCase().contains(q) ||
                    e.keywords.any((k) => k.toLowerCase().contains(q)),
              )
              .toList();

    final colorScheme = Theme.of(context).colorScheme;

    if (widget.compact) {
      return Material(
        elevation: 2,
        color: colorScheme.surface,
        child: SizedBox(
          width: 56,
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: filtered.length,
            itemBuilder: (context, idx) {
              final e = filtered[idx];
              final active = _isToolActive(e);
              return Tooltip(
                message: e.shortcut != null
                    ? '${e.label} (${e.shortcut})'
                    : e.label,
                child: Semantics(
                  button: true,
                  selected: active,
                  label: e.label,
                  child: InkWell(
                    onTap: () {
                      e.onSelect(widget.controller);
                      widget.onEntryTriggered?.call();
                    },
                    child: Container(
                      color: active
                          ? colorScheme.primaryContainer
                          : Colors.transparent,
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Center(
                        child: e.iconData != null
                            ? Icon(
                                e.iconData,
                                size: 22,
                                color: active
                                    ? colorScheme.primary
                                    : colorScheme.onSurface,
                              )
                            : BpmnSymbolIcon(
                                type: e.iconType,
                                eventDefinitionType: e.eventDefinitionType,
                                size: 22,
                                color: active
                                    ? colorScheme.primary
                                    : colorScheme.onSurface,
                              ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
    }

    final grouped = <String, List<BpmnPaletteEntry>>{};
    for (final entry in filtered) {
      grouped.putIfAbsent(entry.group, () => <BpmnPaletteEntry>[]).add(entry);
    }

    return Material(
      elevation: 1,
      color: colorScheme.surface,
      child: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, size: 18),
                hintText: l10n.searchElementsHint,
                isDense: true,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.only(bottom: 12),
              children: <Widget>[
                for (final groupEntry in grouped.entries) ...<Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                    child: Text(
                      groupEntry.key.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
                      ),
                    ),
                  ),
                  for (final e in groupEntry.value)
                    ListTile(
                      dense: true,
                      minTileHeight: 44,
                      selected: _isToolActive(e),
                      selectedTileColor: colorScheme.primaryContainer
                          .withValues(alpha: 0.5),
                      visualDensity: VisualDensity.compact,
                      leading: e.iconData != null
                          ? Icon(e.iconData, size: 20)
                          : BpmnSymbolIcon(
                              type: e.iconType,
                              eventDefinitionType: e.eventDefinitionType,
                              size: 20,
                              color: colorScheme.onSurface,
                            ),
                      title: Text(
                        e.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: e.shortcut != null
                          ? Text(
                              e.shortcut!,
                              style: Theme.of(context).textTheme.labelSmall,
                            )
                          : null,
                      onTap: () {
                        e.onSelect(widget.controller);
                        widget.onEntryTriggered?.call();
                      },
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
