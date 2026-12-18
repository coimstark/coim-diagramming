import 'package:coim_diagram_core/coim_diagram_core.dart';

import '../headless_bpmn_modeler.dart';
import '../replace/replace_options.dart';
import 'lint_types.dart';

/// Undoable automated quick fix for a [BpmnLintIssue].
final class BpmnLintQuickFix {
  const BpmnLintQuickFix({
    required this.ruleId,
    required this.title,
    required this.description,
    required this.apply,
  });

  final String ruleId;
  final String title;
  final String description;
  final void Function(HeadlessBpmnModeler modeler) apply;
}

/// Generates actionable, undoable modeling quick fixes for [BpmnLintIssue]s
/// using [HeadlessBpmnModeler.modeling].
class BpmnLintQuickFixProvider {
  const BpmnLintQuickFixProvider();

  /// Returns zero or more quick fixes applicable to [issue] in [modeler].
  List<BpmnLintQuickFix> fixesFor(
    BpmnLintIssue issue,
    HeadlessBpmnModeler modeler,
  ) {
    final targetId = issue.elementId;
    if (targetId == null) return const <BpmnLintQuickFix>[];
    final el = modeler.elementRegistry.get(targetId);
    if (el == null) return const <BpmnLintQuickFix>[];

    switch (issue.ruleId) {
      case 'superfluous-gateway':
        if (el is DiagramShape) {
          return <BpmnLintQuickFix>[
            BpmnLintQuickFix(
              ruleId: issue.ruleId,
              title: 'Remove superfluous gateway',
              description: 'Remove the single-in/single-out gateway and connect adjacent flow.',
              apply: (m) {
                final shape = m.elementRegistry.get(targetId);
                if (shape is DiagramShape) {
                  m.modeling.removeShape(shape);
                }
              },
            ),
          ];
        }
      case 'superfluous-label':
        return <BpmnLintQuickFix>[
          BpmnLintQuickFix(
            ruleId: issue.ruleId,
            title: 'Clear superfluous label',
            description: 'Clear name label from gateway.',
            apply: (m) {
              final element = m.elementRegistry.get(targetId);
              if (element != null) {
                m.modeling.updateLabel(element, '');
              }
            },
          ),
        ];
      case 'label-required':
        return <BpmnLintQuickFix>[
          BpmnLintQuickFix(
            ruleId: issue.ruleId,
            title: 'Add default label',
            description: 'Assign a descriptive placeholder label.',
            apply: (m) {
              final element = m.elementRegistry.get(targetId);
              if (element != null) {
                m.modeling.updateLabel(element, 'Unnamed');
              }
            },
          ),
        ];
      case 'start-event-required':
        if (el is DiagramContainer) {
          return <BpmnLintQuickFix>[
            BpmnLintQuickFix(
              ruleId: issue.ruleId,
              title: 'Add StartEvent',
              description: 'Create a StartEvent inside container.',
              apply: (m) {
                final container = m.elementRegistry.get(targetId);
                if (container is DiagramContainer) {
                  final targetContainer = container as DiagramContainer;
                  final base = container is DiagramShape
                      ? DiagramPoint(container.x + 80, container.y + 80)
                      : const DiagramPoint(180, 140);
                  m.modeling.createEvent(
                    type: 'bpmn:StartEvent',
                    position: base,
                    target: targetContainer,
                  );
                }
              },
            ),
          ];
        }
      case 'end-event-required':
        if (el is DiagramContainer) {
          return <BpmnLintQuickFix>[
            BpmnLintQuickFix(
              ruleId: issue.ruleId,
              title: 'Add EndEvent',
              description: 'Create an EndEvent inside container.',
              apply: (m) {
                final container = m.elementRegistry.get(targetId);
                if (container is DiagramContainer) {
                  final targetContainer = container as DiagramContainer;
                  final base = container is DiagramShape
                      ? DiagramPoint(
                          container.bounds.right - 60,
                          container.y + 80,
                        )
                      : const DiagramPoint(520, 140);
                  m.modeling.createEvent(
                    type: 'bpmn:EndEvent',
                    position: base,
                    target: targetContainer,
                  );
                }
              },
            ),
          ];
        }
      case 'no-duplicate-sequence-flows':
        if (el is DiagramConnection) {
          return <BpmnLintQuickFix>[
            BpmnLintQuickFix(
              ruleId: issue.ruleId,
              title: 'Remove duplicate sequence flow',
              description:
                  'Remove duplicate connection between the same nodes.',
              apply: (m) {
                final conn = m.elementRegistry.get(targetId);
                if (conn is DiagramConnection) {
                  m.modeling.removeConnection(conn);
                }
              },
            ),
          ];
        }
      case 'no-disconnected':
        return <BpmnLintQuickFix>[
          BpmnLintQuickFix(
            ruleId: issue.ruleId,
            title: 'Remove disconnected element',
            description: 'Remove disconnected flow node from diagram.',
            apply: (m) {
              final target = m.elementRegistry.get(targetId);
              if (target is DiagramShape) {
                m.modeling.removeShape(target);
              }
            },
          ),
        ];
      case 'no-complex-gateway':
        if (el is DiagramShape) {
          return <BpmnLintQuickFix>[
            BpmnLintQuickFix(
              ruleId: issue.ruleId,
              title: 'Replace with ExclusiveGateway',
              description: 'Morph ComplexGateway into an ExclusiveGateway.',
              apply: (m) {
                final shape = m.elementRegistry.get(targetId);
                if (shape is DiagramShape) {
                  m.modeling.replaceElement(
                    shape,
                    const BpmnReplaceTarget(type: 'bpmn:ExclusiveGateway'),
                  );
                }
              },
            ),
          ];
        }
    }
    return const <BpmnLintQuickFix>[];
  }
}
