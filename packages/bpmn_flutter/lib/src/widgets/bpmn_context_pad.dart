import 'package:diagram_core/diagram_core.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/bpmn_modeler_controller.dart';
import '../l10n/bpmn_localizations.dart';
import '../rendering/bpmn_icon.dart';
import 'bpmn_replace_menu.dart';

/// Contextual quick-actions toolbar for the active BPMN selection, rendering
/// beside the element on desktop/tablet or as an ergonomic action bar on phone.
class BpmnContextPad extends StatelessWidget {
  const BpmnContextPad({
    super.key,
    required this.controller,
    this.mobileBar = false,
    this.onOpenProperties,
  });

  final BpmnModelerController controller;
  final bool mobileBar;
  final VoidCallback? onOpenProperties;

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    final selected = controller.selectedElements;
    if (controller.readOnly || selected.isEmpty) {
      return const SizedBox.shrink();
    }

    final entries = controller.getContextPadEntries(selected);
    if (entries.isEmpty) return const SizedBox.shrink();

    void handleReplaceTap(DiagramElement target) {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetCtx) => SafeArea(
          child: SizedBox(
            height: 360,
            child: BpmnReplaceMenu(
              controller: controller,
              target: target,
              onReplaced: () => Navigator.of(sheetCtx).pop(),
            ),
          ),
        ),
      );
    }

    final minSize = mobileBar ? 44.0 : 34.0;
    final iconSize = mobileBar ? 20.0 : 18.0;

    final chips = <Widget>[
      for (final entry in entries)
        Tooltip(
          message: entry.label,
          child: Semantics(
            button: true,
            label: entry.label,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () {
                if (entry.id == 'replace' && selected.length == 1) {
                  handleReplaceTap(selected.first);
                } else {
                  entry.onTap(controller, selected);
                }
              },
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: minSize,
                  minHeight: minSize,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Center(
                    child: entry.iconData != null
                        ? Icon(
                            entry.iconData,
                            size: iconSize,
                            color: entry.isDestructive
                                ? Theme.of(context).colorScheme.error
                                : Theme.of(context).colorScheme.onSurface,
                          )
                        : BpmnSymbolIcon(
                            type: entry.iconType ?? 'bpmn:Task',
                            eventDefinitionType: entry.eventDefinitionType,
                            size: iconSize,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      if (onOpenProperties != null && selected.length == 1)
        Tooltip(
          message: l10n.properties,
          child: Semantics(
            button: true,
            label: l10n.properties,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onOpenProperties,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: minSize,
                  minHeight: minSize,
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Center(
                    child: Icon(Icons.tune, size: iconSize),
                  ),
                ),
              ),
            ),
          ),
        ),
    ];

    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(10),
      color: Theme.of(context).colorScheme.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: mobileBar ? 380 : 280),
        child: mobileBar
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Row(mainAxisSize: MainAxisSize.min, children: chips),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                child: Wrap(
                  spacing: 2,
                  runSpacing: 2,
                  children: chips,
                ),
              ),
      ),
    );
  }
}
