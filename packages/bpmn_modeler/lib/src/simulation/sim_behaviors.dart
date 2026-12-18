import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../util/model_util.dart';
import 'scope_traits.dart';
import 'sim_utils.dart';
import 'token_scope.dart';

/// Execution context passed to [SimulatorBehavior] lifecycle callbacks.
final class SimulatorContext {
  const SimulatorContext({
    required this.element,
    required this.scope,
    this.parentScope,
    this.initiator,
    this.startEvent,
    this.hostScope,
    this.startNodes,
    this.exclude,
  });

  final DiagramElement element;
  final TokenScope scope;
  final TokenScope? parentScope;
  final TokenScope? initiator;
  final DiagramElement? startEvent;
  final TokenScope? hostScope;
  final List<DiagramElement>? startNodes;
  final List<TokenScope>? exclude;
}

/// Strategy interface for element simulation behaviors (port of upstream
/// `bpmn-js-token-simulation/lib/simulator/behaviors/`).
abstract class SimulatorBehavior {
  void enter(SimulatorContext context) {}
  void signal(SimulatorContext context) {}
  void exit(SimulatorContext context) {}
}

/// Host contract between [BpmnTokenSimulator] and [SimulatorBehavior]s.
abstract interface class SimulatorHost {
  ElementRegistry get elementRegistry;
  BpmnExpressionEvaluator? get expressionEvaluator;
  bool get pauseAtTasks;
  bool get simulateMultiInstance;
  int get defaultMultiInstanceCount;
  bool get strictGatewayConfig;

  Map<String, Object?> getConfig(Object elementOrId);
  void setConfig(Object elementOrId, Map<String, Object?> updated);

  TokenScope signal({
    required DiagramElement element,
    TokenScope? parentScope,
    TokenScope? initiator,
    TokenScope? scope,
    DiagramElement? startEvent,
    TokenScope? hostScope,
    List<DiagramElement>? startNodes,
  });

  TokenScope enter({
    required DiagramElement element,
    required TokenScope scope,
    TokenScope? initiator,
  });

  void exit({
    required DiagramElement element,
    required TokenScope scope,
    TokenScope? initiator,
  });

  List<TokenScope> trigger({
    required Object eventOrElement,
    required TokenScope scope,
    TokenScope? initiator,
  });

  SimulatorSubscription subscribe(
    TokenScope scope,
    Object eventOrElement,
    List<TokenScope> Function(TokenScope? initiator) triggerFn,
  );

  void destroyScope(TokenScope scope, [TokenScope? initiator]);

  List<TokenScope> findScopes({
    DiagramElement? element,
    DiagramElement? waitsOnElement,
    TokenScope? parent,
    int? trait = ScopeTraits.running,
    Object? subscribedTo,
    bool Function(TokenScope scope)? predicate,
  });

  TokenScope? findScope({
    DiagramElement? element,
    DiagramElement? waitsOnElement,
    TokenScope? parent,
    int? trait = ScopeTraits.running,
    Object? subscribedTo,
    bool Function(TokenScope scope)? predicate,
  });

  List<SimulatorSubscription> findSubscriptions({
    Object? eventOrElement,
    DiagramElement? element,
    List<DiagramElement>? elements,
    TokenScope? scope,
  });

  SimulatorSubscription? findSubscription({
    Object? eventOrElement,
    DiagramElement? element,
    List<DiagramElement>? elements,
    TokenScope? scope,
  });

  SimulatorEvent? waitForScopes(TokenScope scope, List<TokenScope> scopes);

  void recordMultiInstanceTrace(DiagramElement element, TokenScope scope);
  void reportDiagnosticOnce({
    required String key,
    required String code,
    required BpmnSimulationDiagnosticSeverity severity,
    required String message,
    String? elementId,
  });
}

/// Port of `ScopeBehavior.js`.
class SimScopeBehavior {
  SimScopeBehavior(this.simulator);

  final SimulatorHost simulator;

  static const SimulatorEvent preExitEvent = SimulatorEvent(
    type: 'pre-exit',
    persistent: true,
    interrupting: true,
    boundary: false,
  );

  static const SimulatorEvent exitEvent = SimulatorEvent(
    type: 'exit',
    interrupting: true,
    boundary: false,
    persistent: true,
  );

  bool isFinished(
    TokenScope scope, [
    TokenScope? excludeScope,
    bool Function(TokenScope)? excludePredicate,
  ]) {
    return scope.children.every(
      (c) =>
          c.destroyed ||
          c.completed ||
          identical(c, excludeScope) ||
          (excludePredicate != null && excludePredicate(c)),
    );
  }

  void destroyChildren(
    TokenScope scope,
    TokenScope? initiator, [
    TokenScope? excludeScope,
    bool Function(TokenScope)? excludePredicate,
  ]) {
    final snapshot = scope.children
        .where(
          (c) =>
              !c.destroyed &&
              !identical(c, excludeScope) &&
              (excludePredicate == null || !excludePredicate(c)),
        )
        .toList();
    for (final c in snapshot) {
      simulator.destroyScope(c, initiator);
    }
  }

  void terminate(TokenScope scope, TokenScope? initiator) {
    destroyChildren(scope, initiator);
    scope.terminate(initiator);
    tryExit(scope, initiator);
  }

  void interrupt(TokenScope scope, TokenScope? initiator) {
    destroyChildren(scope, initiator, initiator);
    scope.fail(initiator);
  }

  SimulatorEvent? tryExit(TokenScope scope, [TokenScope? initiator]) {
    final resolvedInitiator = initiator ?? scope;

    if (!isFinished(scope, resolvedInitiator)) {
      return exitEvent;
    }

    final preExitSubscriptions = simulator.findSubscriptions(
      eventOrElement: preExitEvent,
      scope: scope,
    );

    for (final subscription in preExitSubscriptions) {
      final scopes = simulator.trigger(
        eventOrElement: subscription.event,
        scope: subscription.scope,
        initiator: resolvedInitiator,
      );
      if (scopes.isNotEmpty) {
        return exitEvent;
      }
    }

    simulator.trigger(
      eventOrElement: exitEvent,
      scope: scope,
      initiator: resolvedInitiator,
    );

    exit(scope: scope, initiator: resolvedInitiator);
    return null;
  }

  void exit({
    required TokenScope scope,
    required TokenScope initiator,
  }) {
    simulator.exit(
      element: scope.element,
      scope: scope,
      initiator: initiator,
    );
  }

  SimulatorSubscription preExit(
    TokenScope scope,
    List<TokenScope> Function(TokenScope? initiator) triggerFn,
  ) {
    late final SimulatorSubscription subscription;
    subscription = simulator.subscribe(scope, preExitEvent, (initiator) {
      subscription.remove();
      return triggerFn(initiator);
    });
    return subscription;
  }
}

/// Port of `TransactionBehavior.js`.
class SimTransactionBehavior {
  SimTransactionBehavior(this.simulator, this.scopeBehavior);

  final SimulatorHost simulator;
  final SimScopeBehavior scopeBehavior;

  static const SimulatorEvent cancelEvent = SimulatorEvent(
    type: 'cancel',
    interrupting: true,
    boundary: false,
    persistent: true,
  );

  void setup(SimulatorContext context) {
    final scope = context.scope;

    late final SimulatorSubscription cancelSubscription;
    cancelSubscription = simulator.subscribe(scope, cancelEvent, (initiator) {
      cancelSubscription.remove();
      return cancel(scope: scope, initiator: initiator);
    });

    final compensateEvent = SimulatorEvent(
      type: 'compensate',
      hasRef: true,
      ref: scope.element,
      persistent: true,
      traits: ScopeTraits.notDead,
    );

    late final SimulatorSubscription compensateSubscription;
    compensateSubscription =
        simulator.subscribe(scope, compensateEvent, (initiator) {
      if (!scope.canceled) {
        return simulator.trigger(
          eventOrElement: cancelEvent,
          scope: scope,
        );
      }
      compensateSubscription.remove();
      return compensate(
        scope: scope,
        element: scope.element,
        initiator: initiator,
      );
    });
  }

  List<TokenScope> cancel({
    required TokenScope scope,
    TokenScope? initiator,
  }) {
    if (scope.destroyed) return const <TokenScope>[];

    scope.cancel(initiator);

    simulator.trigger(
      eventOrElement: SimulatorEvent(
        type: 'compensate',
        hasRef: true,
        ref: scope.element,
      ),
      initiator: initiator,
      scope: scope,
    );

    return simulator.trigger(
      scope: scope,
      initiator: initiator,
      eventOrElement: cancelEvent,
    );
  }

  void registerCompensation(TokenScope scope) {
    final element = scope.element;
    final children = simGetChildren(element, simulator.elementRegistry);

    final compensateStartEvents = <DiagramElement>[];
    for (final child in children) {
      if (simIsEventSubProcess(child)) {
        for (final subChild
            in simGetChildren(child, simulator.elementRegistry)) {
          if (simIsStartEvent(subChild) && simIsCompensationEvent(subChild)) {
            compensateStartEvents.add(subChild);
            break;
          }
        }
      }
    }

    final attachers = element is DiagramShape
        ? element.attachers
        : const <DiagramShape>[];
    final compensateBoundaryEvents =
        attachers.where(simIsCompensationEvent).toList();

    if (compensateStartEvents.isEmpty && compensateBoundaryEvents.isEmpty) {
      return;
    }

    final transactionScope = findTransactionScope(scope);

    if (!isBpmn(transactionScope.element, 'bpmn:Transaction')) {
      makeCompensable(transactionScope);
    }

    for (final startEvent in compensateStartEvents) {
      final compensationEvent = SimulatorEvent(
        element: startEvent,
        type: 'compensate',
        persistent: true,
        interrupting: true,
        hasRef: true,
        ref: element,
        traits: ScopeTraits.notDead,
      );
      final compensateEventSub = startEvent.parent;
      if (compensateEventSub is! DiagramElement) continue;
      final DiagramElement eventSubElement = compensateEventSub as DiagramElement;

      late final SimulatorSubscription subscription;
      subscription = simulator.subscribe(scope, compensationEvent, (initiator) {
        subscription.remove();
        return <TokenScope>[
          simulator.signal(
            initiator: initiator,
            element: eventSubElement,
            startEvent: startEvent,
            parentScope: scope,
          ),
        ];
      });
    }

    for (final boundaryEvent in compensateBoundaryEvents) {
      final compensationEvent = SimulatorEvent(
        element: boundaryEvent,
        type: 'compensate',
        persistent: true,
        hasRef: true,
        ref: element,
        traits: ScopeTraits.notDead,
      );

      DiagramElement? compensateActivity;
      for (final out in boundaryEvent.outgoing) {
        final tgt = out.target;
        if (tgt != null && simIsCompensationActivity(tgt)) {
          compensateActivity = tgt;
          break;
        }
      }
      if (compensateActivity == null) continue;

      late final SimulatorSubscription subscription;
      subscription = simulator.subscribe(
        transactionScope,
        compensationEvent,
        (initiator) {
          subscription.remove();
          return <TokenScope>[
            simulator.enter(
              initiator: initiator,
              element: compensateActivity!,
              scope: transactionScope,
            ),
          ];
        },
      );
    }
  }

  void makeCompensable(TokenScope scope) {
    if (scope.hasTrait(ScopeTraits.compensable) || scope.parent == null) {
      return;
    }

    final compensateEvent = SimulatorEvent(
      type: 'compensate',
      hasRef: true,
      ref: scope.element,
      interrupting: true,
      persistent: true,
      traits: ScopeTraits.notDead,
    );

    scope.makeCompensable();

    late final SimulatorSubscription scopeSub;
    scopeSub = simulator.subscribe(scope, compensateEvent, (initiator) {
      scopeSub.remove();
      scope.fail(initiator);
      compensate(
        scope: scope,
        element: scope.element,
        initiator: initiator,
      );
      scopeBehavior.tryExit(scope, initiator);
      return <TokenScope>[scope];
    });

    final parentScope = scope.parent;
    if (parentScope == null) return;

    late final SimulatorSubscription parentSub;
    parentSub = simulator.subscribe(parentScope, compensateEvent, (initiator) {
      parentSub.remove();
      return simulator.trigger(
        scope: scope,
        eventOrElement: compensateEvent,
        initiator: initiator,
      );
    });

    makeCompensable(parentScope);
  }

  TokenScope findTransactionScope(TokenScope scope) {
    TokenScope? current = scope;
    while (current != null) {
      final element = current.element;
      if (isBpmn(element, 'bpmn:SubProcess') && !simIsEventSubProcess(element)) {
        return current;
      }
      if (isAnyBpmn(element, const <String>[
        'bpmn:Transaction',
        'bpmn:Process',
        'bpmn:Participant',
      ])) {
        return current;
      }
      current = current.parent;
    }
    throw StateError('no transaction context for <${scope.id}>');
  }

  List<TokenScope> compensate({
    required TokenScope scope,
    required DiagramElement element,
    TokenScope? initiator,
  }) {
    final compensateSubscriptions = scope.subscriptions
        .where(
          (sub) => simEventsMatch(
            const SimulatorEvent(type: 'compensate'),
            sub.event,
          ),
        )
        .toList();

    final localSubscriptions = compensateSubscriptions
        .where((sub) => identical(sub.event.ref, element))
        .toList();
    final otherSubscriptions = compensateSubscriptions
        .where((sub) => !identical(sub.event.ref, element))
        .toList();

    for (final subscription in localSubscriptions) {
      scopeBehavior.preExit(scope, (_) {
        return simulator.trigger(
          eventOrElement: subscription.event,
          scope: subscription.scope,
        );
      });
    }

    for (final subscription in otherSubscriptions.reversed) {
      scopeBehavior.preExit(scope, (_) {
        return simulator.trigger(
          eventOrElement: subscription.event,
          scope: subscription.scope,
        );
      });
    }

    return const <TokenScope>[];
  }
}

/// Port of `EventBehaviors.js`.
class SimEventBehaviors {
  SimEventBehaviors(this.simulator, this.scopeBehavior);

  final SimulatorHost simulator;
  final SimScopeBehavior scopeBehavior;

  SimulatorEvent? Function(SimulatorContext context)? get(
    DiagramElement element,
  ) {
    final entries = <(String, SimulatorEvent? Function(SimulatorContext))>[
      (
        'bpmn:LinkEventDefinition',
        (context) {
          final linkDef =
              simGetEventDefinition(context.element, 'bpmn:LinkEventDefinition');
          final linkName = linkDef?.get('name');
          final parentScope = context.scope.parent;
          if (parentScope == null) return null;
          final children =
              simGetChildren(parentScope.element, simulator.elementRegistry);

          final linkTargets = children.where((el) {
            if (!simIsLinkCatch(el)) return false;
            final targetDef =
                simGetEventDefinition(el, 'bpmn:LinkEventDefinition');
            return targetDef?.get('name') == linkName;
          }).toList();

          for (final linkTarget in linkTargets) {
            simulator.signal(
              element: linkTarget,
              parentScope: parentScope,
              initiator: context.scope,
            );
          }
          return null;
        },
      ),
      (
        'bpmn:SignalEventDefinition',
        (context) {
          final subscriptions = simulator.findSubscriptions(
            eventOrElement: context.element,
          );
          final signaledScopes = <TokenScope>{};
          for (final subscription in subscriptions) {
            final signaledScope = subscription.scope;
            if (!signaledScopes.add(signaledScope)) continue;
            simulator.trigger(
              eventOrElement: context.element,
              scope: signaledScope,
              initiator: context.scope,
            );
          }
          return null;
        },
      ),
      (
        'bpmn:EscalationEventDefinition',
        (context) {
          final scopes = simulator.findScopes(
            subscribedTo: context.element,
            trait: ScopeTraits.active,
          );
          TokenScope? triggerScope = context.scope;
          while ((triggerScope = triggerScope?.parent) != null) {
            if (scopes.contains(triggerScope)) {
              simulator.trigger(
                eventOrElement: context.element,
                scope: triggerScope!,
                initiator: context.scope,
              );
              break;
            }
          }
          return null;
        },
      ),
      (
        'bpmn:ErrorEventDefinition',
        (context) {
          final scopes = simulator.findScopes(
            subscribedTo: context.element,
            trait: ScopeTraits.active,
          );
          TokenScope? triggerScope = context.scope;
          while ((triggerScope = triggerScope?.parent) != null) {
            if (scopes.contains(triggerScope)) {
              simulator.trigger(
                eventOrElement: context.element,
                scope: triggerScope!,
                initiator: context.scope,
              );
              break;
            }
          }
          return null;
        },
      ),
      (
        'bpmn:TerminateEventDefinition',
        (context) {
          final parent = context.scope.parent;
          if (parent != null) {
            scopeBehavior.terminate(parent, context.scope);
          }
          return null;
        },
      ),
      (
        'bpmn:CancelEventDefinition',
        (context) {
          final subScope = _findSubscriptionScope(context.scope);
          simulator.trigger(
            eventOrElement: context.element,
            initiator: context.scope,
            scope: subScope,
          );
          return null;
        },
      ),
      (
        'bpmn:CompensateEventDefinition',
        (context) {
          final subScope = _findSubscriptionScope(context.scope);
          final compensatingScopes = simulator.trigger(
            eventOrElement: context.element,
            scope: subScope,
          );
          return simulator.waitForScopes(context.scope, compensatingScopes);
        },
      ),
    ];

    for (final (defType, fn) in entries) {
      if (simIsTypedEvent(element, defType)) {
        return fn;
      }
    }
    return null;
  }

  TokenScope _findSubscriptionScope(TokenScope scope) {
    TokenScope current = scope;
    while (current.parent != null && simIsEventSubProcess(current.parent!.element)) {
      current = current.parent!;
    }
    return current.parent ?? scope;
  }
}

/// Port of `ProcessBehavior.js`.
class SimProcessBehavior extends SimulatorBehavior {
  SimProcessBehavior(this.simulator, this.scopeBehavior);

  final SimulatorHost simulator;
  final SimScopeBehavior scopeBehavior;

  @override
  void signal(SimulatorContext context) {
    final starts = context.startNodes ??
        _findStarts(context.element, context.startEvent);
    if (starts.isEmpty) {
      throw StateError('missing <startNodes> or <startEvent>');
    }
    for (final startNode in starts) {
      if (simIsStartEvent(startNode)) {
        simulator.signal(
          element: startNode,
          parentScope: context.scope,
        );
      } else {
        simulator.enter(
          element: startNode,
          scope: context.scope,
        );
      }
    }
  }

  @override
  void exit(SimulatorContext context) {
    scopeBehavior.destroyChildren(context.scope, context.initiator);
  }

  List<DiagramElement> _findStarts(
    DiagramElement element,
    DiagramElement? startEvent,
  ) {
    final matcher = startEvent != null
        ? (DiagramElement node) => identical(startEvent, node)
        : (DiagramElement node) => simIsNoneStartEvent(node);
    return simGetChildren(element, simulator.elementRegistry)
        .where((node) => matcher(node) || simIsImplicitStartEvent(node))
        .toList();
  }
}

/// Port of `StartEventBehavior.js`.
class SimStartEventBehavior extends SimulatorBehavior {
  SimStartEventBehavior(this.simulator, this.activityBehavior);

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;

  @override
  void signal(SimulatorContext context) {
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    activityBehavior.exit(context);
  }
}

/// Port of `ActivityBehavior.js`.
class SimActivityBehavior extends SimulatorBehavior {
  SimActivityBehavior(
    this.simulator,
    this.scopeBehavior,
    this.transactionBehavior,
  );

  final SimulatorHost simulator;
  final SimScopeBehavior scopeBehavior;
  final SimTransactionBehavior transactionBehavior;

  @override
  void signal(SimulatorContext context) {
    final event = _triggerMessages(context);
    if (event != null) {
      signalOnEvent(context, event);
      return;
    }
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void enter(SimulatorContext context) {
    if (simulator.simulateMultiInstance) {
      final bo = getBusinessObject(context.element);
      final loopChars = bo?.get('loopCharacteristics');
      if (loopChars is ModdleElement &&
          loopChars.instanceOf('bpmn:MultiInstanceLoopCharacteristics') &&
          simulator.defaultMultiInstanceCount > 0) {
        simulator.recordMultiInstanceTrace(context.element, context.scope);
      }
    }

    final continueEvent = waitAtElement(context.element);
    if (continueEvent != null) {
      signalOnEvent(context, continueEvent);
      return;
    }

    final event = _triggerMessages(context);
    if (event != null) {
      signalOnEvent(context, event);
      return;
    }

    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    final element = context.element;
    final scope = context.scope;
    final parentScope = scope.parent;
    final completing = scope.active && !scope.failed;

    if (completing && !simIsEventSubProcess(element)) {
      transactionBehavior.registerCompensation(scope);
    }

    final activatedFlows = completing
        ? simFilterSequenceFlows(element.outgoing)
        : const <DiagramConnection>[];

    if (parentScope != null) {
      for (final flow in activatedFlows) {
        simulator.enter(element: flow, scope: parentScope);
      }
    }

    if (activatedFlows.isEmpty && parentScope != null) {
      scopeBehavior.tryExit(parentScope, scope);
    }
  }

  void signalOnEvent(SimulatorContext context, Object eventOrElement) {
    final scope = context.scope;
    final element = context.element;
    late final SimulatorSubscription subscription;
    subscription = simulator.subscribe(scope, eventOrElement, (initiator) {
      subscription.remove();
      return <TokenScope>[
        simulator.signal(
          scope: scope,
          element: element,
          initiator: initiator,
        ),
      ];
    });
  }

  SimulatorEvent? waitAtElement(DiagramElement element) {
    final cfg = simulator.getConfig(element);
    final configuredWait = cfg['wait'] as bool?;
    final shouldWait = configuredWait ??
        (simulator.pauseAtTasks &&
            isBpmn(element, 'bpmn:Task') &&
            !simIsCompensationActivity(element));
    if (!shouldWait) return null;
    return SimulatorEvent(
      element: element,
      type: 'continue',
      interrupting: false,
      boundary: false,
    );
  }

  List<({DiagramConnection? incoming, DiagramConnection? outgoing})>
      _getMessageContexts(DiagramElement element) {
    final items =
        <({DiagramConnection? incoming, DiagramConnection? outgoing, double refX})>[];
    for (final flow in element.incoming) {
      if (!simIsMessageFlow(flow)) continue;
      final refX =
          flow.waypoints.isNotEmpty ? flow.waypoints.last.x : 0.0;
      items.add((incoming: flow, outgoing: null, refX: refX));
    }
    for (final flow in element.outgoing) {
      if (!simIsMessageFlow(flow)) continue;
      final refX =
          flow.waypoints.isNotEmpty ? flow.waypoints.first.x : 0.0;
      items.add((incoming: null, outgoing: flow, refX: refX));
    }
    items.sort((a, b) => a.refX.compareTo(b.refX));
    return items
        .map((i) => (incoming: i.incoming, outgoing: i.outgoing))
        .toList();
  }

  SimulatorEvent? _triggerMessages(SimulatorContext context) {
    final element = context.element;
    final initiator = context.initiator;
    final scope = context.scope;

    scope.messageContexts ??= _getMessageContexts(element);
    final messageContexts = scope.messageContexts!;

    final initiatingFlow = initiator?.element;
    if (simIsMessageFlow(initiatingFlow)) {
      if (!identical(scope.expectedIncoming, initiatingFlow)) {
        return null;
      }
    }

    while (messageContexts.isNotEmpty) {
      final ctx = messageContexts.removeAt(0);
      if (ctx.incoming != null) {
        if (initiator == null) {
          continue;
        }
        scope.expectedIncoming = ctx.incoming;
        return SimulatorEvent(
          element: element,
          type: 'message',
          name: ctx.incoming!.id,
          interrupting: false,
          boundary: false,
        );
      }
      if (ctx.outgoing != null) {
        simulator.signal(element: ctx.outgoing!);
      }
    }
    return null;
  }
}

/// Port of `SubProcessBehavior.js` (SubProcess, Transaction, AdHocSubProcess).
class SimSubProcessBehavior extends SimulatorBehavior {
  SimSubProcessBehavior(
    this.simulator,
    this.activityBehavior,
    this.scopeBehavior,
    this.transactionBehavior,
  );

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;
  final SimScopeBehavior scopeBehavior;
  final SimTransactionBehavior transactionBehavior;

  @override
  void signal(SimulatorContext context) => _start(context);

  @override
  void enter(SimulatorContext context) {
    final continueEvent = activityBehavior.waitAtElement(context.element);
    if (continueEvent != null) {
      activityBehavior.signalOnEvent(context, continueEvent);
      return;
    }
    _start(context);
  }

  @override
  void exit(SimulatorContext context) {
    final scope = context.scope;
    final parentScope = scope.parent;
    if (parentScope != null && identical(parentScope.failInitiator, scope)) {
      parentScope.complete();
    }
    activityBehavior.exit(context);
  }

  void _start(SimulatorContext context) {
    final element = context.element;
    final startEvent = context.startEvent;
    final scope = context.scope;
    final targetScope = scope.parent;

    if (simIsEventSubProcess(element)) {
      if (startEvent == null) {
        throw StateError('missing <startEvent>: required for event sub-process');
      }
    } else if (startEvent != null) {
      throw StateError('unexpected <startEvent>: not allowed for sub-process');
    }

    if (targetScope == null || targetScope.destroyed) {
      throw StateError('target scope <${targetScope?.id}> destroyed');
    }

    if (isBpmn(element, 'bpmn:Transaction')) {
      transactionBehavior.setup(context);
    }

    if (startEvent != null && simIsInterrupting(startEvent)) {
      scopeBehavior.interrupt(targetScope, scope);
    }

    final startNodes = _findStarts(element, startEvent);
    for (final node in startNodes) {
      if (simIsStartEvent(node)) {
        simulator.signal(
          element: node,
          parentScope: scope,
          initiator: scope,
        );
      } else {
        simulator.enter(
          element: node,
          scope: scope,
          initiator: scope,
        );
      }
    }

    if (startNodes.isEmpty) {
      simulator.exit(
        element: element,
        scope: scope,
        initiator: context.initiator,
      );
    }
  }

  List<DiagramElement> _findStarts(
    DiagramElement element,
    DiagramElement? startEvent,
  ) {
    final matcher = startEvent != null
        ? (DiagramElement node) => identical(startEvent, node)
        : (DiagramElement node) => simIsNoneStartEvent(node);
    return simGetChildren(element, simulator.elementRegistry)
        .where((node) => matcher(node) || simIsImplicitStartEvent(node))
        .toList();
  }
}

/// Port of `BoundaryEventBehavior.js`.
class SimBoundaryEventBehavior extends SimulatorBehavior {
  SimBoundaryEventBehavior(
    this.simulator,
    this.activityBehavior,
    this.scopeBehavior,
  );

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;
  final SimScopeBehavior scopeBehavior;

  @override
  void signal(SimulatorContext context) {
    final element = context.element;
    final scope = context.scope;
    final host = element is DiagramShape ? element.host : null;
    final hostScope = context.hostScope ??
        (host != null
            ? simulator.findScope(parent: scope.parent, element: host)
            : null);

    if (hostScope == null) {
      throw StateError('host scope not found for ${element.id}');
    }

    final cancelActivity =
        getBusinessObject(element)?.get('cancelActivity') != false;
    if (cancelActivity) {
      scopeBehavior.interrupt(hostScope, scope);
      final event = scopeBehavior.tryExit(hostScope, scope);
      if (event != null) {
        late final SimulatorSubscription subscription;
        subscription = simulator.subscribe(hostScope, event, (_) {
          subscription.remove();
          simulator.exit(
            element: context.element,
            scope: context.scope,
            initiator: context.initiator,
          );
          return const <TokenScope>[];
        });
        return;
      }
    }

    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    activityBehavior.exit(context);
  }
}

/// Port of `IntermediateCatchEventBehavior.js` (and `bpmn:ReceiveTask`).
class SimIntermediateCatchEventBehavior extends SimulatorBehavior {
  SimIntermediateCatchEventBehavior(this.simulator, this.activityBehavior);

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;

  @override
  void signal(SimulatorContext context) {
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void enter(SimulatorContext context) {
    activityBehavior.signalOnEvent(context, context.element);
  }

  @override
  void exit(SimulatorContext context) {
    activityBehavior.exit(context);
  }
}

/// Port of `IntermediateThrowEventBehavior.js` (and `bpmn:SendTask`).
class SimIntermediateThrowEventBehavior extends SimulatorBehavior {
  SimIntermediateThrowEventBehavior(
    this.simulator,
    this.activityBehavior,
    this.eventBehaviors,
  );

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;
  final SimEventBehaviors eventBehaviors;

  @override
  void enter(SimulatorContext context) {
    final eventBehavior = eventBehaviors.get(context.element);
    if (eventBehavior != null) {
      final event = eventBehavior(context);
      if (event != null) {
        activityBehavior.signalOnEvent(context, event);
        return;
      }
    }
    activityBehavior.enter(context);
  }

  @override
  void signal(SimulatorContext context) {
    activityBehavior.signal(context);
  }

  @override
  void exit(SimulatorContext context) {
    activityBehavior.exit(context);
  }
}

/// Port of `EndEventBehavior.js`.
class SimEndEventBehavior extends SimulatorBehavior {
  SimEndEventBehavior(
    this.scopeBehavior,
    this.intermediateThrowEventBehavior,
  );

  final SimScopeBehavior scopeBehavior;
  final SimIntermediateThrowEventBehavior intermediateThrowEventBehavior;

  @override
  void enter(SimulatorContext context) =>
      intermediateThrowEventBehavior.enter(context);

  @override
  void signal(SimulatorContext context) =>
      intermediateThrowEventBehavior.signal(context);

  @override
  void exit(SimulatorContext context) {
    final parent = context.scope.parent;
    if (parent != null) {
      scopeBehavior.tryExit(parent, context.scope);
    }
  }
}

/// Port of `SequenceFlowBehavior.js`.
class SimSequenceFlowBehavior extends SimulatorBehavior {
  SimSequenceFlowBehavior(this.simulator);

  final SimulatorHost simulator;

  @override
  void enter(SimulatorContext context) {
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    final conn = context.element;
    final parent = context.scope.parent;
    if (conn is! DiagramConnection || conn.target == null || parent == null) {
      return;
    }
    simulator.enter(
      initiator: context.scope,
      element: conn.target!,
      scope: parent,
    );
  }
}

/// Port of `MessageFlowBehavior.js`.
class SimMessageFlowBehavior extends SimulatorBehavior {
  SimMessageFlowBehavior(this.simulator);

  final SimulatorHost simulator;

  @override
  void signal(SimulatorContext context) {
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    final conn = context.element;
    if (conn is! DiagramConnection) return;
    final target = conn.target;
    if (target == null) return;

    final Object eventOrElement = simIsCatchEvent(target)
        ? target
        : SimulatorEvent(
            type: 'message',
            element: conn,
            name: conn.id,
          );

    final targetElements = <DiagramElement>[
      target,
      if (target.parent is DiagramElement) target.parent as DiagramElement,
    ];

    final subscription = simulator.findSubscription(
      eventOrElement: eventOrElement,
      elements: targetElements,
    );

    if (subscription != null) {
      simulator.trigger(
        eventOrElement: eventOrElement,
        initiator: context.scope,
        scope: subscription.scope,
      );
    }
  }
}

/// Port of `EventBasedGatewayBehavior.js`.
class SimEventBasedGatewayBehavior extends SimulatorBehavior {
  SimEventBasedGatewayBehavior(this.simulator);

  final SimulatorHost simulator;

  @override
  void enter(SimulatorContext context) {
    final element = context.element;
    final scope = context.scope;
    final parentScope = scope.parent;
    if (parentScope == null) return;

    final triggerElements = <DiagramElement>[];
    for (final out in element.outgoing) {
      final tgt = out.target;
      if (tgt != null &&
          isAnyBpmn(
            tgt,
            const <String>['bpmn:IntermediateCatchEvent', 'bpmn:ReceiveTask'],
          )) {
        triggerElements.add(tgt);
      }
    }

    final subscriptions = <SimulatorSubscription>[];
    for (final triggerEl in triggerElements) {
      subscriptions.add(
        simulator.subscribe(parentScope, triggerEl, (initiator) {
          for (final sub in List<SimulatorSubscription>.of(subscriptions)) {
            sub.remove();
          }
          simulator.destroyScope(scope, initiator);
          return <TokenScope>[
            simulator.signal(
              element: triggerEl,
              parentScope: parentScope,
              initiator: initiator,
            ),
          ];
        }),
      );
    }
  }
}

/// Port of `ExclusiveGatewayBehavior.js` (with optional [BpmnExpressionEvaluator]).
class SimExclusiveGatewayBehavior extends SimulatorBehavior {
  SimExclusiveGatewayBehavior(this.simulator, this.scopeBehavior);

  final SimulatorHost simulator;
  final SimScopeBehavior scopeBehavior;

  @override
  void enter(SimulatorContext context) {
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    final element = context.element;
    final scope = context.scope;
    final parentScope = scope.parent;
    if (parentScope == null) return;

    final outgoings = simFilterSequenceFlows(element.outgoing);
    if (outgoings.length == 1) {
      simulator.enter(element: outgoings.first, scope: parentScope);
      return;
    }

    final cfg = simulator.getConfig(element);
    final activeOutgoing = cfg['activeOutgoing'];
    DiagramConnection? chosen;
    for (final o in outgoings) {
      if (identical(o, activeOutgoing) || o.id == activeOutgoing) {
        chosen = o;
        break;
      }
    }

    // Consult optional expressionEvaluator only when no manual config was set.
    if (chosen == null && simulator.expressionEvaluator != null) {
      chosen = _evaluateConditionals(element, outgoings, scope);
    }

    if (chosen == null && !simulator.strictGatewayConfig && outgoings.isNotEmpty) {
      chosen = _resolveDefaultFlow(element, outgoings) ?? outgoings.first;
    }

    if (chosen == null) {
      scopeBehavior.tryExit(parentScope, scope);
      return;
    }

    simulator.enter(element: chosen, scope: parentScope);
  }

  DiagramConnection? _resolveDefaultFlow(
    DiagramElement gateway,
    List<DiagramConnection> outgoings,
  ) {
    final defaultRef = getBusinessObject(gateway)?.get('default');
    if (defaultRef == null) return null;
    for (final flow in outgoings) {
      final flowBo = getBusinessObject(flow);
      if (identical(flowBo, defaultRef) ||
          (defaultRef is ModdleElement && defaultRef.get('id') == flow.id)) {
        return flow;
      }
    }
    return null;
  }

  DiagramConnection? _evaluateConditionals(
    DiagramElement gateway,
    List<DiagramConnection> outgoings,
    TokenScope scope,
  ) {
    final evaluator = simulator.expressionEvaluator!;
    final gwBo = getBusinessObject(gateway);
    final defaultRef = gwBo?.get('default');
    DiagramConnection? defaultFlow;

    for (final flow in outgoings) {
      final flowBo = getBusinessObject(flow);
      if (defaultRef != null &&
          (identical(flowBo, defaultRef) ||
              (defaultRef is ModdleElement &&
                  defaultRef.get('id') == flow.id))) {
        defaultFlow = flow;
        continue;
      }
      final cond = flowBo?.get('conditionExpression');
      final body = cond is ModdleElement ? (cond.get('body') as String?) : null;
      if (body != null && body.trim().isNotEmpty) {
        final result = evaluator.evaluateCondition(
          gatewayElement: gateway,
          flowElement: flow,
          conditionExpression: body,
          scope: scope,
        );
        if (result == true) return flow;
      }
    }
    return defaultFlow;
  }
}

/// Port of `ParallelGatewayBehavior.js`.
class SimParallelGatewayBehavior extends SimulatorBehavior {
  SimParallelGatewayBehavior(this.simulator, this.activityBehavior);

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;

  @override
  void enter(SimulatorContext context) {
    final scope = context.scope;
    final joiningScopes = _findJoiningScopes(context);
    if (joiningScopes.isNotEmpty) {
      for (final childScope in joiningScopes) {
        if (!identical(childScope, scope)) {
          simulator.destroyScope(childScope.complete(), scope);
        }
      }
      simulator.exit(
        element: context.element,
        scope: scope,
        initiator: context.initiator,
      );
    }
  }

  List<TokenScope> _findJoiningScopes(SimulatorContext enterContext) {
    final scope = enterContext.scope;
    final element = enterContext.element;
    final sequenceFlows = simFilterSequenceFlows(element.incoming);
    final parentScope = scope.parent;
    final elementScopes = simulator.findScopes(
      parent: parentScope,
      element: element,
    );

    final matching = <TokenScope>[];
    for (final flow in sequenceFlows) {
      TokenScope? hit;
      for (final candidate in elementScopes) {
        if (identical(candidate.initiator?.element, flow)) {
          hit = candidate;
          break;
        }
      }
      if (hit != null) matching.add(hit);
    }

    if (matching.length == sequenceFlows.length) {
      return matching;
    }
    return const <TokenScope>[];
  }

  @override
  void exit(SimulatorContext context) {
    activityBehavior.exit(context);
  }
}

/// Port of `InclusiveGatewayBehavior.js`.
class SimInclusiveGatewayBehavior extends SimulatorBehavior {
  SimInclusiveGatewayBehavior(this.simulator, this.activityBehavior);

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;

  @override
  void enter(SimulatorContext context) {
    _tryJoin(context);
  }

  @override
  void exit(SimulatorContext context) {
    final element = context.element;
    final scope = context.scope;
    final parentScope = scope.parent;
    if (parentScope == null) return;

    final outgoings = simFilterSequenceFlows(element.outgoing);
    if (outgoings.length > 1) {
      final cfg = simulator.getConfig(element);
      final rawActive = cfg['activeOutgoing'];
      List<DiagramConnection> selected = <DiagramConnection>[];
      if (rawActive is List) {
        for (final item in rawActive) {
          for (final o in outgoings) {
            if (identical(o, item) || o.id == item) {
              selected.add(o);
              break;
            }
          }
        }
      }

      if (selected.isEmpty && simulator.expressionEvaluator != null) {
        selected = _evaluateInclusiveConditionals(element, outgoings, scope);
      }

      if (selected.isEmpty && !simulator.strictGatewayConfig) {
        final defaultRef = getBusinessObject(element)?.get('default');
        final nonDefault = outgoings.where((flow) {
          if (defaultRef == null) return true;
          final flowBo = getBusinessObject(flow);
          return !identical(flowBo, defaultRef) &&
              !(defaultRef is ModdleElement &&
                  defaultRef.get('id') == flow.id);
        }).toList();
        selected = nonDefault.isNotEmpty ? nonDefault : outgoings;
      }

      if (selected.isEmpty) {
        throw StateError('no outgoing configured for InclusiveGateway ${element.id}');
      }

      for (final outgoing in selected) {
        simulator.enter(element: outgoing, scope: parentScope);
      }
    } else {
      activityBehavior.exit(context);
    }
  }

  List<DiagramConnection> _evaluateInclusiveConditionals(
    DiagramElement gateway,
    List<DiagramConnection> outgoings,
    TokenScope scope,
  ) {
    final evaluator = simulator.expressionEvaluator!;
    final gwBo = getBusinessObject(gateway);
    final defaultRef = gwBo?.get('default');
    DiagramConnection? defaultFlow;
    final matched = <DiagramConnection>[];

    for (final flow in outgoings) {
      final flowBo = getBusinessObject(flow);
      if (defaultRef != null &&
          (identical(flowBo, defaultRef) ||
              (defaultRef is ModdleElement &&
                  defaultRef.get('id') == flow.id))) {
        defaultFlow = flow;
        continue;
      }
      final cond = flowBo?.get('conditionExpression');
      final body = cond is ModdleElement ? (cond.get('body') as String?) : null;
      if (body != null && body.trim().isNotEmpty) {
        final result = evaluator.evaluateCondition(
          gatewayElement: gateway,
          flowElement: flow,
          conditionExpression: body,
          scope: scope,
        );
        if (result == true) matched.add(flow);
      }
    }

    if (matched.isEmpty && defaultFlow != null) {
      matched.add(defaultFlow);
    }
    return matched;
  }

  void _tryJoin(SimulatorContext context) {
    final exclude = context.exclude ?? <TokenScope>[];
    final scope = context.scope;
    final element = context.element;
    final parentScope = scope.parent;

    final incomingSequenceFlows = simFilterSequenceFlows(element.incoming);
    final gatewayScopes = simulator
        .findScopes(parent: parentScope, element: element)
        .where((s) => !exclude.contains(s))
        .toList();

    final incomingFlowsWithoutToken = incomingSequenceFlows
        .where(
          (flow) =>
              !gatewayScopes.any((s) => identical(s.initiator?.element, flow)),
        )
        .toList();
    final incomingFlowsWithToken = incomingSequenceFlows
        .where(
          (flow) =>
              gatewayScopes.any((s) => identical(s.initiator?.element, flow)),
        )
        .toList();

    final remainingScopes = _getRemainingScopes(context);
    final incomingScopes = remainingScopes
        .where(
          (s) => incomingFlowsWithoutToken
              .any((flow) => _canReachElement(context, s.element, flow)),
        )
        .toList();

    final requiredScopes = incomingScopes
        .where(
          (s) => !incomingFlowsWithToken
              .any((flow) => _canReachElement(context, s.element, flow)),
        )
        .toList();

    if (requiredScopes.isEmpty) {
      _join(context, incomingFlowsWithToken, gatewayScopes, exclude);
    }

    final remainingReceivedScopes = simulator
        .findScopes(parent: parentScope, element: element)
        .where((s) => !exclude.contains(s))
        .toList();

    if (remainingReceivedScopes.isEmpty ||
        !identical(remainingReceivedScopes.first, scope)) {
      return;
    }

    final event = simulator.waitForScopes(scope, requiredScopes);
    if (event == null) return;

    late final SimulatorSubscription subscription;
    subscription = simulator.subscribe(scope, event, (_) {
      subscription.remove();
      _tryJoin(
        SimulatorContext(
          element: element,
          scope: scope,
          initiator: context.initiator,
          exclude: exclude,
        ),
      );
      return const <TokenScope>[];
    });
  }

  List<TokenScope> _getRemainingScopes(SimulatorContext context) {
    final parentScope = context.scope.parent;
    return simulator.findScopes(
      predicate: (s) =>
          identical(s.parent, parentScope) &&
          !identical(s.element, context.element),
    );
  }

  void _join(
    SimulatorContext context,
    List<DiagramConnection> incomingFlowsWithToken,
    List<TokenScope> gatewayScopes,
    List<TokenScope> exclude,
  ) {
    final scope = context.scope;
    final consumeScopes = <TokenScope>[];
    for (final flow in incomingFlowsWithToken) {
      for (final s in gatewayScopes) {
        if (identical(s.initiator?.element, flow)) {
          consumeScopes.add(s);
          break;
        }
      }
    }

    for (final childScope in consumeScopes) {
      if (!identical(childScope, scope)) {
        simulator.destroyScope(childScope.complete(), scope);
      }
    }

    simulator.exit(
      element: context.element,
      scope: scope,
      initiator: context.initiator,
    );

    exclude.add(scope);

    final stayingScopes =
        gatewayScopes.where((s) => !consumeScopes.contains(s)).toList();

    if (stayingScopes.isNotEmpty) {
      final firstStaying = stayingScopes.first;
      _tryJoin(
        SimulatorContext(
          initiator: firstStaying.initiator,
          element: firstStaying.element,
          scope: firstStaying,
          exclude: exclude,
        ),
      );
    }
  }

  bool _canReachElement(
    SimulatorContext context,
    DiagramElement targetElement,
    DiagramElement currentElement, [
    Set<DiagramElement>? traversed,
  ]) {
    final seen = traversed ?? <DiagramElement>{};
    if (identical(context.element, currentElement)) return false;
    if (!seen.add(currentElement)) return false;
    if (identical(targetElement, currentElement)) return true;

    if (currentElement is DiagramConnection &&
        simIsSequenceFlow(currentElement)) {
      final src = currentElement.source;
      return src != null && _canReachElement(context, targetElement, src, seen);
    }

    if (simIsLinkCatch(currentElement)) {
      final linkName =
          simGetEventDefinition(currentElement, 'bpmn:LinkEventDefinition')
              ?.get('name');
      final parent = currentElement.parent;
      final siblings = parent is DiagramContainer
          ? parent.children
          : const <DiagramElement>[];
      for (final sib in siblings) {
        if (simIsLinkThrow(sib) &&
            simGetEventDefinition(sib, 'bpmn:LinkEventDefinition')
                    ?.get('name') ==
                linkName) {
          if (_canReachElement(context, targetElement, sib, seen)) {
            return true;
          }
        }
      }
      return false;
    }

    final incomingFlows = simFilterSequenceFlows(currentElement.incoming);
    for (final flow in incomingFlows) {
      if (_canReachElement(context, targetElement, flow, seen)) return true;
    }
    return false;
  }
}

/// Fallback behavior for unsupported elements (e.g. ComplexGateway) that emits
/// an explicit `UNSUPPORTED_SEMANTICS` diagnostic and exits transparently via
/// activity exit semantics so non-blocking walkthroughs continue.
class SimUnsupportedBehavior extends SimulatorBehavior {
  SimUnsupportedBehavior(this.simulator, this.activityBehavior);

  final SimulatorHost simulator;
  final SimActivityBehavior activityBehavior;

  @override
  void enter(SimulatorContext context) {
    final bo = getBusinessObject(context.element);
    simulator.reportDiagnosticOnce(
      key: 'unsupported:${context.element.id}',
      code: 'UNSUPPORTED_SEMANTICS',
      severity: BpmnSimulationDiagnosticSeverity.warning,
      elementId: context.element.id,
      message:
          '${bo?.moddleType ?? context.element.type} runtime semantics are outside visual token simulation scope; routing forward cleanly.',
    );
    simulator.exit(
      element: context.element,
      scope: context.scope,
      initiator: context.initiator,
    );
  }

  @override
  void exit(SimulatorContext context) {
    activityBehavior.exit(context);
  }
}
