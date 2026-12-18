import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/coim_bpmn_controller.dart';

/// Displays structured [BpmnLintIssue] diagnostics from `BpmnLinter` with
/// accessible severity badges, element navigation, and undoable quick fixes.
class BpmnLintPanel extends StatefulWidget {
  const BpmnLintPanel({
    super.key,
    required this.controller,
    this.quickFixProvider = const BpmnLintQuickFixProvider(),
  });

  final CoimBpmnController controller;
  final BpmnLintQuickFixProvider quickFixProvider;

  @override
  State<BpmnLintPanel> createState() => _BpmnLintPanelState();
}

class _BpmnLintPanelState extends State<BpmnLintPanel> {
  bool _errorsOnly = false;

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final result =
            widget.controller.lastLintResult ?? widget.controller.lint();
        final filtered = _errorsOnly ? result.errors : result.issues;

        return Material(
          color: Theme.of(context).colorScheme.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        '${result.errors.length} err • ${result.warnings.length} warn',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    const SizedBox(width: 4),
                    FilterChip(
                      label: Text(l10n.errorsOnly),
                      selected: _errorsOnly,
                      onSelected: (v) => setState(() => _errorsOnly = v),
                    ),
                    IconButton(
                      tooltip: l10n.rerunValidation,
                      icon: const Icon(Icons.refresh, size: 18),
                      onPressed: widget.controller.lint,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: filtered.isEmpty
                    ? Center(child: Text(l10n.noValidationIssues))
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, idx) {
                          final issue = filtered[idx];
                          final isErr =
                              issue.severity == BpmnLintSeverity.error;
                          final color = isErr
                              ? Theme.of(context).colorScheme.error
                              : const Color(0xFFD97706);
                          final fixes = widget.controller.readOnly
                              ? const <BpmnLintQuickFix>[]
                              : widget.quickFixProvider.fixesFor(
                                  issue,
                                  widget.controller.modeler,
                                );

                          return ListTile(
                            dense: true,
                            leading: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: <Widget>[
                                Icon(
                                  isErr
                                      ? Icons.error_outline
                                      : Icons.warning_amber_rounded,
                                  color: color,
                                  size: 18,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isErr ? l10n.errorBadge : l10n.warningBadge,
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            title: Text(issue.message),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  '${issue.ruleId} (${issue.category.name})'
                                  '${issue.elementId != null ? ' • ${issue.elementId}' : ''}'
                                  '${issue.suggestedResolution != null ? '\n${issue.suggestedResolution}' : ''}',
                                ),
                                if (fixes.isNotEmpty) ...<Widget>[
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 4,
                                    children: <Widget>[
                                      for (final fix in fixes)
                                        ActionChip(
                                          avatar: const Icon(
                                            Icons.auto_fix_high,
                                            size: 14,
                                          ),
                                          label: Text(
                                            '${l10n.applyFix}: ${fix.title}',
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall,
                                          ),
                                          onPressed: () {
                                            fix.apply(
                                              widget.controller.modeler,
                                            );
                                            widget.controller.lint();
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                            onTap: issue.elementId == null
                                ? null
                                : () {
                                    final el = widget
                                        .controller
                                        .modeler
                                        .elementRegistry
                                        .get(issue.elementId!);
                                    if (el != null) {
                                      widget.controller.modeler.selection
                                          .select(el);
                                      widget.controller.viewport
                                          .scrollToElement(el);
                                    }
                                  },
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
}
