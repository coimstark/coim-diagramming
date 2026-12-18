import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../controller/coim_bpmn_controller.dart';

/// Interactive controls for the local visual [BpmnTokenSimulator], exposing
/// start/implicit-start instance launching, scope-colored active instances,
/// pause/resume, stepping, waiting/boundary/catch triggers, deterministic action
/// replay, deadlock diagnostics, and unsupported-semantics notices.
class BpmnSimulationControls extends StatelessWidget {
  const BpmnSimulationControls({super.key, required this.controller});

  final CoimBpmnController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = BpmnLocalizations.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final sim = controller.tokenSimulator;
        final snap = sim.snapshot;
        final allShapes = controller.modeler.elementRegistry
            .getAll()
            .whereType<DiagramShape>()
            .where((s) => !s.hidden && !s.isLabel)
            .toList();

        var starts = allShapes
            .where(
              (s) =>
                  isBpmn(s, 'bpmn:StartEvent') && !isEventSubProcess(s.parent),
            )
            .toList();

        if (starts.isEmpty) {
          starts = allShapes.where(simIsImplicitStartEvent).toList();
        }

        final signalable = allShapes
            .where(
              (s) =>
                  snap.activeElementIds.contains(s.id) ||
                  (snap.triggerableElementIds.contains(s.id) &&
                      !isBpmn(s, 'bpmn:StartEvent')),
            )
            .toList();

        final isPaused = sim.isPaused;

        return Material(
          elevation: 6,
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).colorScheme.surface,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(Icons.play_circle_outline, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      '${l10n.simulationTitle} • ${snap.stepCount} steps',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
                if (snap.activeInstanceCount > 0)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      '${snap.activeInstanceCount} active',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ),
                if (snap.isDeadlocked)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    backgroundColor: Theme.of(context)
                        .colorScheme
                        .errorContainer,
                    avatar: Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    label: Text(
                      l10n.deadlockDetected,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (snap.diagnostics.isNotEmpty)
                  Tooltip(
                    message: snap.diagnostics
                        .map((d) => '[${d.code}] ${d.message}')
                        .join('\n'),
                    child: Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.info_outline, size: 15),
                      label: Text(
                        '${l10n.unsupportedSemanticsNotice} (${snap.diagnostics.length})',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ),
                if (starts.length == 1)
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.bolt, size: 16),
                    label: Text(l10n.triggerStart),
                    onPressed: () {
                      controller.triggerSimulationStart(starts.first);
                    },
                  )
                else if (starts.length > 1)
                  PopupMenuButton<DiagramShape>(
                    tooltip: l10n.triggerStart,
                    onSelected: controller.triggerSimulationStart,
                    itemBuilder: (_) => <PopupMenuEntry<DiagramShape>>[
                      for (final s in starts)
                        PopupMenuItem<DiagramShape>(
                          value: s,
                          child: Text(
                            getLabel(s).isNotEmpty ? getLabel(s) : s.id,
                          ),
                        ),
                    ],
                    child: IgnorePointer(
                      child: FilledButton.tonalIcon(
                        icon: const Icon(Icons.bolt, size: 16),
                        label: Text('${l10n.triggerStart} ▾'),
                        onPressed: () {},
                      ),
                    ),
                  ),
                if (signalable.isNotEmpty)
                  if (signalable.length == 1)
                    FilledButton.icon(
                      icon: Icon(
                        Icons.skip_next,
                        size: 16,
                        color: controller.simulationScopeColor(
                          snap.primaryScopeColorByElement[signalable
                                  .first
                                  .id] ??
                              0,
                        ),
                      ),
                      label: Text(
                        '${l10n.signalNode} (${getLabel(signalable.first).isNotEmpty ? getLabel(signalable.first) : signalable.first.id})',
                      ),
                      onPressed: () {
                        sim.signal(signalable.first);
                        if (!sim.isPaused) {
                          sim.runUntilIdle();
                        }
                      },
                    )
                  else
                    PopupMenuButton<DiagramElement>(
                      tooltip: l10n.signalNode,
                      onSelected: (el) {
                        sim.signal(el);
                        if (!sim.isPaused) {
                          sim.runUntilIdle();
                        }
                      },
                      itemBuilder: (_) => <PopupMenuEntry<DiagramElement>>[
                        for (final w in signalable)
                          PopupMenuItem<DiagramElement>(
                            value: w,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                Container(
                                  width: 10,
                                  height: 10,
                                  margin: const EdgeInsets.only(right: 8),
                                  decoration: BoxDecoration(
                                    color: controller.simulationScopeColor(
                                      snap.primaryScopeColorByElement[w.id] ??
                                          0,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Flexible(
                                  child: Text(
                                    getLabel(w).isNotEmpty ? getLabel(w) : w.id,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                      child: IgnorePointer(
                        child: Chip(
                          avatar: const Icon(Icons.skip_next, size: 16),
                          label: Text(
                            '${l10n.signalNode} (${signalable.length})',
                          ),
                        ),
                      ),
                    ),
                IconButton(
                  tooltip: isPaused ? l10n.resume : l10n.pause,
                  icon: Icon(
                    isPaused ? Icons.play_arrow : Icons.pause,
                    size: 18,
                  ),
                  onPressed: isPaused
                      ? controller.resumeSimulation
                      : controller.pauseSimulation,
                ),
                IconButton(
                  tooltip: l10n.stepOnce,
                  icon: const Icon(Icons.redo, size: 18),
                  onPressed: sim.hasPendingSteps
                      ? controller.stepSimulation
                      : null,
                ),
                if (snap.history.isNotEmpty)
                  IconButton(
                    tooltip: 'Simulation History (${snap.history.length})',
                    icon: const Icon(Icons.history, size: 18),
                    onPressed: () => _showHistoryDialog(context, snap),
                  ),
                IconButton(
                  tooltip: l10n.resetTokens,
                  icon: const Icon(Icons.restart_alt, size: 18),
                  onPressed: sim.reset,
                ),
                IconButton(
                  tooltip: l10n.exitSimulation,
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: controller.toggleSimulation,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showHistoryDialog(BuildContext context, BpmnSimulationSnapshot snap) {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Simulation History & Replay'),
        content: SizedBox(
          width: 380,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: snap.history.length + 1,
            itemBuilder: (_, index) {
              if (index == 0) {
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.restart_alt, size: 18),
                  title: const Text('Initial State (Reset)'),
                  trailing: TextButton(
                    onPressed: () {
                      controller.replaySimulationTo(0);
                      Navigator.of(dialogCtx).pop();
                    },
                    child: const Text('Replay'),
                  ),
                );
              }
              final action = snap.history[index - 1];
              return ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 12,
                  child: Text('$index', style: const TextStyle(fontSize: 11)),
                ),
                title: Text('${action.kind} • ${action.elementId}'),
                subtitle: action.flowIds.isNotEmpty
                    ? Text('Flows: ${action.flowIds.join(', ')}')
                    : null,
                trailing: TextButton(
                  onPressed: () {
                    controller.replaySimulationTo(index);
                    Navigator.of(dialogCtx).pop();
                  },
                  child: const Text('Replay'),
                ),
              );
            },
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
