import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/coim_bpmn_controller.dart';

/// Responsive searchable selector for applying a registered Camunda 7 or
/// Camunda 8 / Zeebe [ElementTemplate] to a BPMN element.
class BpmnElementTemplatePicker extends StatefulWidget {
  const BpmnElementTemplatePicker({
    super.key,
    required this.controller,
    required this.element,
    this.includeDeprecated = false,
    this.onTemplateSelected,
  });

  final CoimBpmnController controller;
  final DiagramShape element;
  final bool includeDeprecated;
  final void Function(ElementTemplate template)? onTemplateSelected;

  /// Presents the Element Template Picker as a modal bottom sheet on narrow
  /// phones and a centered dialog on tablets/desktop.
  static Future<ElementTemplate?> show(
    BuildContext context, {
    required CoimBpmnController controller,
    required DiagramShape element,
    bool includeDeprecated = false,
  }) {
    final isCompact = MediaQuery.sizeOf(context).width < 640;
    if (isCompact) {
      return showModalBottomSheet<ElementTemplate>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder: (ctx) => DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (_, _) => BpmnElementTemplatePicker(
            controller: controller,
            element: element,
            includeDeprecated: includeDeprecated,
            onTemplateSelected: (t) => Navigator.of(ctx).pop(t),
          ),
        ),
      );
    }

    return showDialog<ElementTemplate>(
      context: context,
      builder: (ctx) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
          child: BpmnElementTemplatePicker(
            controller: controller,
            element: element,
            includeDeprecated: includeDeprecated,
            onTemplateSelected: (t) => Navigator.of(ctx).pop(t),
          ),
        ),
      ),
    );
  }

  @override
  State<BpmnElementTemplatePicker> createState() =>
      _BpmnElementTemplatePickerState();
}

class _BpmnElementTemplatePickerState extends State<BpmnElementTemplatePicker> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final currentId = ElementTemplateRegistry.readAppliedTemplateId(
      widget.element,
    );
    final applicable = widget.controller.findApplicableTemplates(
      widget.element,
      includeDeprecated: widget.includeDeprecated,
    );

    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? applicable
        : applicable.where((t) {
            return t.name.toLowerCase().contains(q) ||
                t.id.toLowerCase().contains(q) ||
                (t.description?.toLowerCase().contains(q) ?? false) ||
                (t.category?.name.toLowerCase().contains(q) ?? false);
          }).toList();

    final grouped = <String, List<ElementTemplate>>{};
    for (final t in filtered) {
      final cat = (t.category?.name.isNotEmpty ?? false)
          ? t.category!.name
          : 'General Templates';
      grouped.putIfAbsent(cat, () => <ElementTemplate>[]).add(t);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
          child: Row(
            children: <Widget>[
              const Icon(Icons.extension_outlined, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.selectTemplate,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.cancel,
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: l10n.searchTemplatesHint,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      l10n.noTemplatesAvailable,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: <Widget>[
                    for (final entry in grouped.entries) ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                        child: Text(
                          entry.key.toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            letterSpacing: 0.7,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      for (final t in entry.value)
                        Card(
                          key: ValueKey<String>('tpl_${t.id}_${t.version}'),
                          elevation: 0,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(
                              color: t.id == currentId
                                  ? cs.primary
                                  : theme.dividerColor,
                              width: t.id == currentId ? 1.8 : 1,
                            ),
                          ),
                          child: ListTile(
                            title: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    t.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (t.version != null)
                                  Container(
                                    margin: const EdgeInsets.only(left: 6),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.secondaryContainer,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      'v${t.version}',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                  ),
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: cs.primaryContainer,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    t.dialect == ElementTemplateDialect.zeebe
                                        ? 'Zeebe'
                                        : 'C7',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: cs.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                if (t.description != null &&
                                    t.description!.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(t.description!),
                                  ),
                                if (t.deprecated != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      t.deprecated!.message ??
                                          'This template is deprecated.',
                                      style: TextStyle(
                                        color: cs.error,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            trailing: Icon(
                              t.id == currentId
                                  ? Icons.check_circle
                                  : Icons.chevron_right,
                              color: t.id == currentId ? cs.primary : null,
                            ),
                            onTap: () {
                              widget.controller.applyElementTemplate(
                                widget.element,
                                t,
                              );
                              widget.onTemplateSelected?.call(t);
                            },
                          ),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}
