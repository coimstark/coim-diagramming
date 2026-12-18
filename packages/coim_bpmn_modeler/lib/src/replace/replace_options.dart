import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

/// Descriptor describing the target BPMN element variant in a replace operation
/// (matching `bpmn-js/lib/features/replace/BpmnReplace.js` & `ReplaceOptions.js`).
final class BpmnReplaceTarget {
  const BpmnReplaceTarget({
    required this.type,
    this.cancelActivity,
    this.instantiate,
    this.eventGatewayType,
    this.triggeredByEvent,
    this.isInterrupting,
    this.collapsed,
    this.isExpanded,
    this.eventDefinitionType,
    this.eventDefinitionAttrs,
    this.host,
    this.sequenceFlowVariant,
  });

  final String type;
  final bool? cancelActivity;
  final bool? instantiate;
  final String? eventGatewayType;
  final bool? triggeredByEvent;
  final bool? isInterrupting;
  final bool? collapsed;
  final bool? isExpanded;
  final String? eventDefinitionType;
  final Map<String, Object?>? eventDefinitionAttrs;
  final DiagramShape? host;

  /// Sequence flow subtype when morphing flows (`'sequence' | 'default' | 'conditional'`).
  final String? sequenceFlowVariant;
}

/// UI-ready replacement catalog entry for palette/context menus.
final class BpmnReplaceOption {
  const BpmnReplaceOption({
    required this.label,
    required this.actionName,
    required this.target,
  });

  final String label;
  final String actionName;
  final BpmnReplaceTarget target;
}

/// Standard BPMN element replacement options matching
/// `bpmn-js/lib/features/replace/ReplaceOptions.js`.
abstract final class BpmnReplaceOptions {
  static const List<BpmnReplaceOption> startEvent = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Start Event',
      actionName: 'replace-with-none-start',
      target: BpmnReplaceTarget(type: 'bpmn:StartEvent'),
    ),
    BpmnReplaceOption(
      label: 'Intermediate Throw Event',
      actionName: 'replace-with-none-intermediate-throwing',
      target: BpmnReplaceTarget(type: 'bpmn:IntermediateThrowEvent'),
    ),
    BpmnReplaceOption(
      label: 'End Event',
      actionName: 'replace-with-none-end',
      target: BpmnReplaceTarget(type: 'bpmn:EndEvent'),
    ),
    BpmnReplaceOption(
      label: 'Message Start Event',
      actionName: 'replace-with-message-start',
      target: BpmnReplaceTarget(
        type: 'bpmn:StartEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Timer Start Event',
      actionName: 'replace-with-timer-start',
      target: BpmnReplaceTarget(
        type: 'bpmn:StartEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Conditional Start Event',
      actionName: 'replace-with-conditional-start',
      target: BpmnReplaceTarget(
        type: 'bpmn:StartEvent',
        eventDefinitionType: 'bpmn:ConditionalEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Signal Start Event',
      actionName: 'replace-with-signal-start',
      target: BpmnReplaceTarget(
        type: 'bpmn:StartEvent',
        eventDefinitionType: 'bpmn:SignalEventDefinition',
      ),
    ),
  ];

  static const List<BpmnReplaceOption> startEventSubProcess =
      <BpmnReplaceOption>[
        BpmnReplaceOption(
          label: 'Start Event',
          actionName: 'replace-with-none-start',
          target: BpmnReplaceTarget(type: 'bpmn:StartEvent'),
        ),
        BpmnReplaceOption(
          label: 'Intermediate Throw Event',
          actionName: 'replace-with-none-intermediate-throwing',
          target: BpmnReplaceTarget(type: 'bpmn:IntermediateThrowEvent'),
        ),
        BpmnReplaceOption(
          label: 'End Event',
          actionName: 'replace-with-none-end',
          target: BpmnReplaceTarget(type: 'bpmn:EndEvent'),
        ),
      ];

  static const List<BpmnReplaceOption> eventSubProcessStartEvent =
      <BpmnReplaceOption>[
        BpmnReplaceOption(
          label: 'Message Start Event',
          actionName: 'replace-with-message-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:MessageEventDefinition',
            isInterrupting: true,
          ),
        ),
        BpmnReplaceOption(
          label: 'Timer Start Event',
          actionName: 'replace-with-timer-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:TimerEventDefinition',
            isInterrupting: true,
          ),
        ),
        BpmnReplaceOption(
          label: 'Conditional Start Event',
          actionName: 'replace-with-conditional-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:ConditionalEventDefinition',
            isInterrupting: true,
          ),
        ),
        BpmnReplaceOption(
          label: 'Signal Start Event',
          actionName: 'replace-with-signal-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:SignalEventDefinition',
            isInterrupting: true,
          ),
        ),
        BpmnReplaceOption(
          label: 'Error Start Event',
          actionName: 'replace-with-error-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:ErrorEventDefinition',
          ),
        ),
        BpmnReplaceOption(
          label: 'Escalation Start Event',
          actionName: 'replace-with-escalation-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:EscalationEventDefinition',
            isInterrupting: true,
          ),
        ),
        BpmnReplaceOption(
          label: 'Compensation Start Event',
          actionName: 'replace-with-compensation-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:CompensateEventDefinition',
          ),
        ),
        BpmnReplaceOption(
          label: 'Message Start Event (non-interrupting)',
          actionName: 'replace-with-non-interrupting-message-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:MessageEventDefinition',
            isInterrupting: false,
          ),
        ),
        BpmnReplaceOption(
          label: 'Timer Start Event (non-interrupting)',
          actionName: 'replace-with-non-interrupting-timer-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:TimerEventDefinition',
            isInterrupting: false,
          ),
        ),
        BpmnReplaceOption(
          label: 'Conditional Start Event (non-interrupting)',
          actionName: 'replace-with-non-interrupting-conditional-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:ConditionalEventDefinition',
            isInterrupting: false,
          ),
        ),
        BpmnReplaceOption(
          label: 'Signal Start Event (non-interrupting)',
          actionName: 'replace-with-non-interrupting-signal-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:SignalEventDefinition',
            isInterrupting: false,
          ),
        ),
        BpmnReplaceOption(
          label: 'Escalation Start Event (non-interrupting)',
          actionName: 'replace-with-non-interrupting-escalation-start',
          target: BpmnReplaceTarget(
            type: 'bpmn:StartEvent',
            eventDefinitionType: 'bpmn:EscalationEventDefinition',
            isInterrupting: false,
          ),
        ),
      ];

  static const List<BpmnReplaceOption> intermediateEvent = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Start Event',
      actionName: 'replace-with-none-start',
      target: BpmnReplaceTarget(type: 'bpmn:StartEvent'),
    ),
    BpmnReplaceOption(
      label: 'Intermediate Throw Event',
      actionName: 'replace-with-none-intermediate-throw',
      target: BpmnReplaceTarget(type: 'bpmn:IntermediateThrowEvent'),
    ),
    BpmnReplaceOption(
      label: 'End Event',
      actionName: 'replace-with-none-end',
      target: BpmnReplaceTarget(type: 'bpmn:EndEvent'),
    ),
    BpmnReplaceOption(
      label: 'Message Intermediate Catch Event',
      actionName: 'replace-with-message-intermediate-catch',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Message Intermediate Throw Event',
      actionName: 'replace-with-message-intermediate-throw',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateThrowEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Timer Intermediate Catch Event',
      actionName: 'replace-with-timer-intermediate-catch',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Escalation Intermediate Throw Event',
      actionName: 'replace-with-escalation-intermediate-throw',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateThrowEvent',
        eventDefinitionType: 'bpmn:EscalationEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Conditional Intermediate Catch Event',
      actionName: 'replace-with-conditional-intermediate-catch',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:ConditionalEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Link Intermediate Catch Event',
      actionName: 'replace-with-link-intermediate-catch',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:LinkEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Link Intermediate Throw Event',
      actionName: 'replace-with-link-intermediate-throw',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateThrowEvent',
        eventDefinitionType: 'bpmn:LinkEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Compensation Intermediate Throw Event',
      actionName: 'replace-with-compensation-intermediate-throw',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateThrowEvent',
        eventDefinitionType: 'bpmn:CompensateEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Signal Intermediate Catch Event',
      actionName: 'replace-with-signal-intermediate-catch',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateCatchEvent',
        eventDefinitionType: 'bpmn:SignalEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Signal Intermediate Throw Event',
      actionName: 'replace-with-signal-intermediate-throw',
      target: BpmnReplaceTarget(
        type: 'bpmn:IntermediateThrowEvent',
        eventDefinitionType: 'bpmn:SignalEventDefinition',
      ),
    ),
  ];

  static const List<BpmnReplaceOption> endEvent = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Start Event',
      actionName: 'replace-with-none-start',
      target: BpmnReplaceTarget(type: 'bpmn:StartEvent'),
    ),
    BpmnReplaceOption(
      label: 'Intermediate Throw Event',
      actionName: 'replace-with-none-intermediate-throw',
      target: BpmnReplaceTarget(type: 'bpmn:IntermediateThrowEvent'),
    ),
    BpmnReplaceOption(
      label: 'End Event',
      actionName: 'replace-with-none-end',
      target: BpmnReplaceTarget(type: 'bpmn:EndEvent'),
    ),
    BpmnReplaceOption(
      label: 'Message End Event',
      actionName: 'replace-with-message-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Escalation End Event',
      actionName: 'replace-with-escalation-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:EscalationEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Error End Event',
      actionName: 'replace-with-error-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:ErrorEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Cancel End Event',
      actionName: 'replace-with-cancel-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:CancelEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Compensation End Event',
      actionName: 'replace-with-compensation-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:CompensateEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Signal End Event',
      actionName: 'replace-with-signal-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:SignalEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Terminate End Event',
      actionName: 'replace-with-terminate-end',
      target: BpmnReplaceTarget(
        type: 'bpmn:EndEvent',
        eventDefinitionType: 'bpmn:TerminateEventDefinition',
      ),
    ),
  ];

  static const List<BpmnReplaceOption> boundaryEvent = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Message Boundary Event',
      actionName: 'replace-with-message-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
        cancelActivity: true,
      ),
    ),
    BpmnReplaceOption(
      label: 'Timer Boundary Event',
      actionName: 'replace-with-timer-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
        cancelActivity: true,
      ),
    ),
    BpmnReplaceOption(
      label: 'Escalation Boundary Event',
      actionName: 'replace-with-escalation-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:EscalationEventDefinition',
        cancelActivity: true,
      ),
    ),
    BpmnReplaceOption(
      label: 'Conditional Boundary Event',
      actionName: 'replace-with-conditional-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:ConditionalEventDefinition',
        cancelActivity: true,
      ),
    ),
    BpmnReplaceOption(
      label: 'Error Boundary Event',
      actionName: 'replace-with-error-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:ErrorEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Cancel Boundary Event',
      actionName: 'replace-with-cancel-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:CancelEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Signal Boundary Event',
      actionName: 'replace-with-signal-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:SignalEventDefinition',
        cancelActivity: true,
      ),
    ),
    BpmnReplaceOption(
      label: 'Compensation Boundary Event',
      actionName: 'replace-with-compensation-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:CompensateEventDefinition',
      ),
    ),
    BpmnReplaceOption(
      label: 'Message Boundary Event (non-interrupting)',
      actionName: 'replace-with-non-interrupting-message-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:MessageEventDefinition',
        cancelActivity: false,
      ),
    ),
    BpmnReplaceOption(
      label: 'Timer Boundary Event (non-interrupting)',
      actionName: 'replace-with-non-interrupting-timer-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:TimerEventDefinition',
        cancelActivity: false,
      ),
    ),
    BpmnReplaceOption(
      label: 'Escalation Boundary Event (non-interrupting)',
      actionName: 'replace-with-non-interrupting-escalation-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:EscalationEventDefinition',
        cancelActivity: false,
      ),
    ),
    BpmnReplaceOption(
      label: 'Conditional Boundary Event (non-interrupting)',
      actionName: 'replace-with-non-interrupting-conditional-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:ConditionalEventDefinition',
        cancelActivity: false,
      ),
    ),
    BpmnReplaceOption(
      label: 'Signal Boundary Event (non-interrupting)',
      actionName: 'replace-with-non-interrupting-signal-boundary',
      target: BpmnReplaceTarget(
        type: 'bpmn:BoundaryEvent',
        eventDefinitionType: 'bpmn:SignalEventDefinition',
        cancelActivity: false,
      ),
    ),
  ];

  static const List<BpmnReplaceOption> task = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Task',
      actionName: 'replace-with-task',
      target: BpmnReplaceTarget(type: 'bpmn:Task'),
    ),
    BpmnReplaceOption(
      label: 'Send Task',
      actionName: 'replace-with-send-task',
      target: BpmnReplaceTarget(type: 'bpmn:SendTask'),
    ),
    BpmnReplaceOption(
      label: 'Receive Task',
      actionName: 'replace-with-receive-task',
      target: BpmnReplaceTarget(type: 'bpmn:ReceiveTask'),
    ),
    BpmnReplaceOption(
      label: 'User Task',
      actionName: 'replace-with-user-task',
      target: BpmnReplaceTarget(type: 'bpmn:UserTask'),
    ),
    BpmnReplaceOption(
      label: 'Manual Task',
      actionName: 'replace-with-manual-task',
      target: BpmnReplaceTarget(type: 'bpmn:ManualTask'),
    ),
    BpmnReplaceOption(
      label: 'Business Rule Task',
      actionName: 'replace-with-rule-task',
      target: BpmnReplaceTarget(type: 'bpmn:BusinessRuleTask'),
    ),
    BpmnReplaceOption(
      label: 'Service Task',
      actionName: 'replace-with-service-task',
      target: BpmnReplaceTarget(type: 'bpmn:ServiceTask'),
    ),
    BpmnReplaceOption(
      label: 'Script Task',
      actionName: 'replace-with-script-task',
      target: BpmnReplaceTarget(type: 'bpmn:ScriptTask'),
    ),
    BpmnReplaceOption(
      label: 'Call Activity',
      actionName: 'replace-with-call-activity',
      target: BpmnReplaceTarget(type: 'bpmn:CallActivity'),
    ),
    BpmnReplaceOption(
      label: 'Sub-process (collapsed)',
      actionName: 'replace-with-collapsed-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: false),
    ),
    BpmnReplaceOption(
      label: 'Sub-process (expanded)',
      actionName: 'replace-with-expanded-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Ad-hoc Sub-process (collapsed)',
      actionName: 'replace-with-collapsed-ad-hoc-subprocess',
      target: BpmnReplaceTarget(
        type: 'bpmn:AdHocSubProcess',
        isExpanded: false,
      ),
    ),
    BpmnReplaceOption(
      label: 'Ad-hoc Sub-process (expanded)',
      actionName: 'replace-with-ad-hoc-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:AdHocSubProcess', isExpanded: true),
    ),
  ];

  static const List<BpmnReplaceOption> subProcessExpanded = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Transaction',
      actionName: 'replace-with-transaction',
      target: BpmnReplaceTarget(type: 'bpmn:Transaction', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Event Sub-process',
      actionName: 'replace-with-event-subprocess',
      target: BpmnReplaceTarget(
        type: 'bpmn:SubProcess',
        triggeredByEvent: true,
        isExpanded: true,
      ),
    ),
    BpmnReplaceOption(
      label: 'Ad-hoc Sub-process',
      actionName: 'replace-with-ad-hoc-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:AdHocSubProcess', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Sub-process (collapsed)',
      actionName: 'replace-with-collapsed-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: false),
    ),
  ];

  static const List<BpmnReplaceOption> adHocSubProcessExpanded =
      <BpmnReplaceOption>[
        BpmnReplaceOption(
          label: 'Sub-process',
          actionName: 'replace-with-subprocess',
          target: BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
        ),
        BpmnReplaceOption(
          label: 'Transaction',
          actionName: 'replace-with-transaction',
          target: BpmnReplaceTarget(type: 'bpmn:Transaction', isExpanded: true),
        ),
        BpmnReplaceOption(
          label: 'Event Sub-process',
          actionName: 'replace-with-event-subprocess',
          target: BpmnReplaceTarget(
            type: 'bpmn:SubProcess',
            triggeredByEvent: true,
            isExpanded: true,
          ),
        ),
        BpmnReplaceOption(
          label: 'Ad-hoc Sub-process (collapsed)',
          actionName: 'replace-with-collapsed-ad-hoc-subprocess',
          target: BpmnReplaceTarget(
            type: 'bpmn:AdHocSubProcess',
            isExpanded: false,
          ),
        ),
      ];

  static const List<BpmnReplaceOption> transaction = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Sub-process',
      actionName: 'replace-with-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Ad-hoc Sub-process',
      actionName: 'replace-with-ad-hoc-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:AdHocSubProcess', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Event Sub-process',
      actionName: 'replace-with-event-subprocess',
      target: BpmnReplaceTarget(
        type: 'bpmn:SubProcess',
        triggeredByEvent: true,
        isExpanded: true,
      ),
    ),
  ];

  static const List<BpmnReplaceOption> eventSubProcess = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Transaction',
      actionName: 'replace-with-transaction',
      target: BpmnReplaceTarget(type: 'bpmn:Transaction', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Sub-process',
      actionName: 'replace-with-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:SubProcess', isExpanded: true),
    ),
    BpmnReplaceOption(
      label: 'Ad-hoc Sub-process',
      actionName: 'replace-with-ad-hoc-subprocess',
      target: BpmnReplaceTarget(type: 'bpmn:AdHocSubProcess', isExpanded: true),
    ),
  ];

  static const List<BpmnReplaceOption> gateway = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Exclusive Gateway',
      actionName: 'replace-with-exclusive-gateway',
      target: BpmnReplaceTarget(type: 'bpmn:ExclusiveGateway'),
    ),
    BpmnReplaceOption(
      label: 'Parallel Gateway',
      actionName: 'replace-with-parallel-gateway',
      target: BpmnReplaceTarget(type: 'bpmn:ParallelGateway'),
    ),
    BpmnReplaceOption(
      label: 'Inclusive Gateway',
      actionName: 'replace-with-inclusive-gateway',
      target: BpmnReplaceTarget(type: 'bpmn:InclusiveGateway'),
    ),
    BpmnReplaceOption(
      label: 'Complex Gateway',
      actionName: 'replace-with-complex-gateway',
      target: BpmnReplaceTarget(type: 'bpmn:ComplexGateway'),
    ),
    BpmnReplaceOption(
      label: 'Event-based Gateway',
      actionName: 'replace-with-event-based-gateway',
      target: BpmnReplaceTarget(type: 'bpmn:EventBasedGateway'),
    ),
  ];

  static const List<BpmnReplaceOption> dataObjectReference =
      <BpmnReplaceOption>[
        BpmnReplaceOption(
          label: 'Data Store Reference',
          actionName: 'replace-with-data-store-reference',
          target: BpmnReplaceTarget(type: 'bpmn:DataStoreReference'),
        ),
      ];

  static const List<BpmnReplaceOption> dataStoreReference = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Data Object Reference',
      actionName: 'replace-with-data-object-reference',
      target: BpmnReplaceTarget(type: 'bpmn:DataObjectReference'),
    ),
  ];

  static const List<BpmnReplaceOption> sequenceFlow = <BpmnReplaceOption>[
    BpmnReplaceOption(
      label: 'Sequence flow',
      actionName: 'replace-with-sequence-flow',
      target: BpmnReplaceTarget(
        type: 'bpmn:SequenceFlow',
        sequenceFlowVariant: 'sequence',
      ),
    ),
    BpmnReplaceOption(
      label: 'Default flow',
      actionName: 'replace-with-default-flow',
      target: BpmnReplaceTarget(
        type: 'bpmn:SequenceFlow',
        sequenceFlowVariant: 'default',
      ),
    ),
    BpmnReplaceOption(
      label: 'Conditional flow',
      actionName: 'replace-with-conditional-flow',
      target: BpmnReplaceTarget(
        type: 'bpmn:SequenceFlow',
        sequenceFlowVariant: 'conditional',
      ),
    ),
  ];

  static const List<BpmnReplaceOption> participantExpanded =
      <BpmnReplaceOption>[
        BpmnReplaceOption(
          label: 'Empty Pool / Participant',
          actionName: 'replace-with-collapsed-pool',
          target: BpmnReplaceTarget(
            type: 'bpmn:Participant',
            isExpanded: false,
          ),
        ),
      ];

  static const List<BpmnReplaceOption> participantCollapsed =
      <BpmnReplaceOption>[
        BpmnReplaceOption(
          label: 'Pool / Participant',
          actionName: 'replace-with-expanded-pool',
          target: BpmnReplaceTarget(type: 'bpmn:Participant', isExpanded: true),
        ),
      ];

  static const Map<String, List<BpmnReplaceOption>> typedEvent =
      <String, List<BpmnReplaceOption>>{
        'bpmn:MessageEventDefinition': <BpmnReplaceOption>[
          BpmnReplaceOption(
            label: 'Message Start Event',
            actionName: 'replace-with-message-start',
            target: BpmnReplaceTarget(
              type: 'bpmn:StartEvent',
              eventDefinitionType: 'bpmn:MessageEventDefinition',
            ),
          ),
          BpmnReplaceOption(
            label: 'Message Intermediate Catch Event',
            actionName: 'replace-with-message-intermediate-catch',
            target: BpmnReplaceTarget(
              type: 'bpmn:IntermediateCatchEvent',
              eventDefinitionType: 'bpmn:MessageEventDefinition',
            ),
          ),
          BpmnReplaceOption(
            label: 'Message Intermediate Throw Event',
            actionName: 'replace-with-message-intermediate-throw',
            target: BpmnReplaceTarget(
              type: 'bpmn:IntermediateThrowEvent',
              eventDefinitionType: 'bpmn:MessageEventDefinition',
            ),
          ),
          BpmnReplaceOption(
            label: 'Message End Event',
            actionName: 'replace-with-message-end',
            target: BpmnReplaceTarget(
              type: 'bpmn:EndEvent',
              eventDefinitionType: 'bpmn:MessageEventDefinition',
            ),
          ),
        ],
        'bpmn:TimerEventDefinition': <BpmnReplaceOption>[
          BpmnReplaceOption(
            label: 'Timer Start Event',
            actionName: 'replace-with-timer-start',
            target: BpmnReplaceTarget(
              type: 'bpmn:StartEvent',
              eventDefinitionType: 'bpmn:TimerEventDefinition',
            ),
          ),
          BpmnReplaceOption(
            label: 'Timer Intermediate Catch Event',
            actionName: 'replace-with-timer-intermediate-catch',
            target: BpmnReplaceTarget(
              type: 'bpmn:IntermediateCatchEvent',
              eventDefinitionType: 'bpmn:TimerEventDefinition',
            ),
          ),
        ],
      };

  /// Returns context-aware BPMN replacement options for [element] matching
  /// `bpmn-js/lib/features/replace/ReplaceMenuProvider.js`.
  static List<BpmnReplaceOption> forElement(DiagramElement element) {
    final bo = getBusinessObject(element);
    if (bo == null) return const <BpmnReplaceOption>[];

    bool matchesCurrent(BpmnReplaceOption opt) {
      final t = opt.target;
      if (t.type != bo.moddleType) return false;
      final curDef = getEventDefinition(bo)?.moddleType;
      if ((t.eventDefinitionType ?? '') != (curDef ?? '')) return false;
      if (t.cancelActivity != null && t.cancelActivity != isInterrupting(bo)) {
        return false;
      }
      if (t.isInterrupting != null && t.isInterrupting != isInterrupting(bo)) {
        return false;
      }
      if (t.isExpanded != null && t.isExpanded != isExpanded(element)) {
        return false;
      }
      if (t.triggeredByEvent != null &&
          t.triggeredByEvent != isEventSubProcess(bo)) {
        return false;
      }
      return true;
    }

    final List<BpmnReplaceOption> raw;
    if (bo.instanceOf('bpmn:StartEvent')) {
      final parent = element.parent;
      if (isEventSubProcess(parent)) {
        raw = eventSubProcessStartEvent;
      } else if (isBpmn(parent, 'bpmn:SubProcess')) {
        raw = startEventSubProcess;
      } else {
        raw = startEvent;
      }
    } else if (bo.instanceOf('bpmn:IntermediateCatchEvent') ||
        bo.instanceOf('bpmn:IntermediateThrowEvent')) {
      raw = intermediateEvent;
    } else if (bo.instanceOf('bpmn:EndEvent')) {
      final inTx = isBpmn(element.parent, 'bpmn:Transaction');
      raw = inTx
          ? endEvent
          : endEvent
                .where(
                  (o) =>
                      o.target.eventDefinitionType !=
                      'bpmn:CancelEventDefinition',
                )
                .toList();
    } else if (bo.instanceOf('bpmn:BoundaryEvent')) {
      final host = element is DiagramShape ? element.host : null;
      final inTx = isBpmn(host, 'bpmn:Transaction');
      raw = inTx
          ? boundaryEvent
          : boundaryEvent
                .where(
                  (o) =>
                      o.target.eventDefinitionType !=
                      'bpmn:CancelEventDefinition',
                )
                .toList();
    } else if (bo.instanceOf('bpmn:SubProcess')) {
      if (isEventSubProcess(bo)) {
        raw = eventSubProcess;
      } else if (bo.instanceOf('bpmn:Transaction')) {
        raw = transaction;
      } else if (bo.instanceOf('bpmn:AdHocSubProcess')) {
        raw = isExpanded(element) ? adHocSubProcessExpanded : task;
      } else {
        raw = isExpanded(element) ? subProcessExpanded : task;
      }
    } else if (bo.instanceOf('bpmn:Task') ||
        bo.instanceOf('bpmn:CallActivity')) {
      raw = task;
    } else if (bo.instanceOf('bpmn:Gateway')) {
      raw = gateway;
    } else if (bo.instanceOf('bpmn:Participant')) {
      raw = isExpanded(element) ? participantExpanded : participantCollapsed;
    } else if (bo.instanceOf('bpmn:DataObjectReference')) {
      raw = dataObjectReference;
    } else if (bo.instanceOf('bpmn:DataStoreReference')) {
      raw = dataStoreReference;
    } else if (bo.instanceOf('bpmn:SequenceFlow') &&
        element is DiagramConnection) {
      final src = element.source;
      final canDefault = isAnyBpmn(src, const <String>[
        'bpmn:Activity',
        'bpmn:ExclusiveGateway',
        'bpmn:InclusiveGateway',
        'bpmn:ComplexGateway',
      ]);
      final canCond = isAnyBpmn(src, const <String>[
        'bpmn:Activity',
        'bpmn:ExclusiveGateway',
        'bpmn:InclusiveGateway',
      ]);
      return sequenceFlow.where((o) {
        if (o.target.sequenceFlowVariant == 'default') return canDefault;
        if (o.target.sequenceFlowVariant == 'conditional') return canCond;
        return true;
      }).toList();
    } else {
      raw = const <BpmnReplaceOption>[];
    }

    return raw.where((o) => !matchesCurrent(o)).toList();
  }
}
