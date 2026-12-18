import 'dart:collection';
import 'dart:convert';

import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../headless_bpmn_modeler.dart';
import '../util/model_util.dart';
import 'scope_traits.dart';
import 'sim_behaviors.dart';
import 'sim_utils.dart';
import 'token_scope.dart';

final class _SimulationJob {
  _SimulationJob({
    required this.scope,
    required this.run,
  });

  final TokenScope scope;
  final void Function() run;
}

class _SimulatorBridge implements SimulatorHost {
  _SimulatorBridge(this.owner);

  final BpmnTokenSimulator owner;

  @override
  ElementRegistry get elementRegistry => owner.modeler.elementRegistry;

  @override
  BpmnExpressionEvaluator? get expressionEvaluator => owner.expressionEvaluator;

  @override
  bool get pauseAtTasks => owner.pauseAtTasks;

  @override
  bool get simulateMultiInstance => owner.simulateMultiInstance;

  @override
  int get defaultMultiInstanceCount => owner.defaultMultiInstanceCount;

  @override
  bool get strictGatewayConfig => owner.strictGatewayConfig;

  @override
  Map<String, Object?> getConfig(Object elementOrId) =>
      owner.getConfig(elementOrId);

  @override
  void setConfig(Object elementOrId, Map<String, Object?> updated) =>
      owner.setConfig(elementOrId, updated);

  @override
  TokenScope signal({
    required DiagramElement element,
    TokenScope? parentScope,
    TokenScope? initiator,
    TokenScope? scope,
    DiagramElement? startEvent,
    TokenScope? hostScope,
    List<DiagramElement>? startNodes,
  }) =>
      owner._dispatchSignal(
        element: element,
        parentScope: parentScope,
        initiator: initiator,
        scope: scope,
        startEvent: startEvent,
        hostScope: hostScope,
        startNodes: startNodes,
      );

  @override
  TokenScope enter({
    required DiagramElement element,
    required TokenScope scope,
    TokenScope? initiator,
  }) =>
      owner._dispatchEnter(
        element: element,
        scope: scope,
        initiator: initiator,
      );

  @override
  void exit({
    required DiagramElement element,
    required TokenScope scope,
    TokenScope? initiator,
  }) =>
      owner._dispatchExit(
        element: element,
        scope: scope,
        initiator: initiator,
      );

  @override
  List<TokenScope> trigger({
    required Object eventOrElement,
    required TokenScope scope,
    TokenScope? initiator,
  }) =>
      owner.trigger(
        eventOrElement: eventOrElement,
        scope: scope,
        initiator: initiator,
      );

  @override
  SimulatorSubscription subscribe(
    TokenScope scope,
    Object eventOrElement,
    List<TokenScope> Function(TokenScope? initiator) triggerFn,
  ) =>
      owner.subscribe(scope, eventOrElement, triggerFn);

  @override
  void destroyScope(TokenScope scope, [TokenScope? initiator]) =>
      owner.destroyScope(scope, initiator);

  @override
  List<TokenScope> findScopes({
    DiagramElement? element,
    DiagramElement? waitsOnElement,
    TokenScope? parent,
    int? trait = ScopeTraits.running,
    Object? subscribedTo,
    bool Function(TokenScope scope)? predicate,
  }) =>
      owner.findScopes(
        element: element,
        waitsOnElement: waitsOnElement,
        parent: parent,
        trait: trait,
        subscribedTo: subscribedTo,
        predicate: predicate,
      );

  @override
  TokenScope? findScope({
    DiagramElement? element,
    DiagramElement? waitsOnElement,
    TokenScope? parent,
    int? trait = ScopeTraits.running,
    Object? subscribedTo,
    bool Function(TokenScope scope)? predicate,
  }) =>
      owner.findScope(
        element: element,
        waitsOnElement: waitsOnElement,
        parent: parent,
        trait: trait,
        subscribedTo: subscribedTo,
        predicate: predicate,
      );

  @override
  List<SimulatorSubscription> findSubscriptions({
    Object? eventOrElement,
    DiagramElement? element,
    List<DiagramElement>? elements,
    TokenScope? scope,
  }) =>
      owner.findSubscriptions(
        eventOrElement: eventOrElement,
        element: element,
        elements: elements,
        scope: scope,
      );

  @override
  SimulatorSubscription? findSubscription({
    Object? eventOrElement,
    DiagramElement? element,
    List<DiagramElement>? elements,
    TokenScope? scope,
  }) =>
      owner.findSubscription(
        eventOrElement: eventOrElement,
        element: element,
        elements: elements,
        scope: scope,
      );

  @override
  SimulatorEvent? waitForScopes(TokenScope scope, List<TokenScope> scopes) =>
      owner.waitForScopes(scope, scopes);

  @override
  void recordMultiInstanceTrace(DiagramElement element, TokenScope scope) =>
      owner._recordMultiInstanceTrace(element, scope);

  @override
  void reportDiagnosticOnce({
    required String key,
    required String code,
    required BpmnSimulationDiagnosticSeverity severity,
    required String message,
    String? elementId,
  }) =>
      owner._recordDiagnosticOnce(
        key: key,
        code: code,
        severity: severity,
        message: message,
        elementId: elementId,
      );
}

/// Native Pure-Dart BPMN 2.0 visual token simulator faithfully implementing the
/// complete `bpmn-js-token-simulation@1.1.0` core scope/subscription/behavior
/// architecture, extended with step-by-step execution, deterministic action
/// replay, scope color indices, deadlock diagnostics, and optional
/// [BpmnExpressionEvaluator] integration.
class BpmnTokenSimulator {
  BpmnTokenSimulator(
    this.modeler, {
    this.pauseAtTasks = false,
    this.pauseAtCatchEvents = true,
    this.defaultMultiInstanceCount = 3,
    this.simulateMultiInstance = true,
    this.autoDrain = false,
    this.strictGatewayConfig = false,
    this.expressionEvaluator,
  }) {
    _bridge = _SimulatorBridge(this);
    _scopeBehavior = SimScopeBehavior(_bridge);
    _transactionBehavior = SimTransactionBehavior(_bridge, _scopeBehavior);
    _eventBehaviors = SimEventBehaviors(_bridge, _scopeBehavior);
    _activityBehavior = SimActivityBehavior(
      _bridge,
      _scopeBehavior,
      _transactionBehavior,
    );

    _registerBuiltInBehaviors();

    modeler.eventBus.on('import.done', (_) {
      clearConfiguration();
      reset();
      return null;
    });
    modeler.eventBus.on('diagram.clear', (_) {
      clearConfiguration();
      reset();
      return null;
    });
  }

  final HeadlessBpmnModeler modeler;

  /// When `true`, Tasks wait via a `'continue'` subscription until signaled.
  bool pauseAtTasks;

  /// When `true` (default, matching upstream), IntermediateCatchEvents and
  /// ReceiveTasks pause until signaled or matched by Message/Signal/Link; when
  /// `false`, catch events auto-advance during `step` / `runUntilIdle`.
  bool pauseAtCatchEvents;

  /// Number of `mi#` trace details emitted for `MultiInstanceLoopCharacteristics`.
  final int defaultMultiInstanceCount;

  /// Set `false` for strict upstream `bpmn-js-token-simulation` trace parity.
  final bool simulateMultiInstance;

  /// When `true`, `trigger`, `triggerStart`, and `signal` drain all queued jobs
  /// immediately (matching upstream synchronous execution).
  bool autoDrain;

  /// Set `true` to match upstream `Simulator.js` strict gateway requirement
  /// (no implicit fallback when `activeOutgoing` is unset).
  final bool strictGatewayConfig;

  /// Optional condition evaluator consulted on conditional SequenceFlows when no
  /// manual gateway choice is configured.
  BpmnExpressionEvaluator? expressionEvaluator;

  late final _SimulatorBridge _bridge;
  late final SimScopeBehavior _scopeBehavior;
  late final SimTransactionBehavior _transactionBehavior;
  late final SimEventBehaviors _eventBehaviors;
  late final SimActivityBehavior _activityBehavior;

  final Map<String, SimulatorBehavior> _behaviors =
      <String, SimulatorBehavior>{};
  final Map<String, Map<String, Object?>> _configuration =
      <String, Map<String, Object?>>{};
  final Queue<_SimulationJob> _queue = Queue<_SimulationJob>();
  final Set<TokenScope> _scopes = <TokenScope>{};
  final Set<SimulatorSubscription> _subscriptions = <SimulatorSubscription>{};
  final Map<String, List<void Function(Map<String, Object?> payload)>>
      _eventListeners =
      <String, List<void Function(Map<String, Object?> payload)>>{};
  final Set<DiagramElement> _changedElements = <DiagramElement>{};

  final List<SimulationTraceEvent> _trace = <SimulationTraceEvent>[];
  final Set<String> _completedElements = <String>{};
  final List<BpmnSimulationDiagnostic> _diagnostics =
      <BpmnSimulationDiagnostic>[];
  final Set<String> _reportedDiagnosticKeys = <String>{};
  final List<BpmnSimulationAction> _history = <BpmnSimulationAction>[];
  final List<void Function(BpmnSimulationSnapshot)> _listeners =
      <void Function(BpmnSimulationSnapshot)>[];

  int _scopeCounter = 0;
  int _instanceCounter = 0;
  int _stepCount = 0;
  bool _isPaused = false;
  bool _isDraining = false;
  bool _rootScopesInitialized = false;
  bool _replaying = false;

  bool get isPaused => _isPaused;
  bool get hasPendingSteps => _queue.isNotEmpty;
  List<BpmnSimulationAction> get history =>
      List<BpmnSimulationAction>.unmodifiable(_history);

  void _registerBuiltInBehaviors() {
    final processBehavior = SimProcessBehavior(_bridge, _scopeBehavior);
    registerBehavior('bpmn:Process', processBehavior);
    registerBehavior('bpmn:Participant', processBehavior);

    final startBehavior = SimStartEventBehavior(_bridge, _activityBehavior);
    registerBehavior('bpmn:StartEvent', startBehavior);

    for (final activityType in const <String>[
      'bpmn:BusinessRuleTask',
      'bpmn:CallActivity',
      'bpmn:ManualTask',
      'bpmn:ScriptTask',
      'bpmn:ServiceTask',
      'bpmn:Task',
      'bpmn:UserTask',
    ]) {
      registerBehavior(activityType, _activityBehavior);
    }

    final subProcessBehavior = SimSubProcessBehavior(
      _bridge,
      _activityBehavior,
      _scopeBehavior,
      _transactionBehavior,
    );
    registerBehavior('bpmn:SubProcess', subProcessBehavior);
    registerBehavior('bpmn:Transaction', subProcessBehavior);
    registerBehavior('bpmn:AdHocSubProcess', subProcessBehavior);

    registerBehavior(
      'bpmn:BoundaryEvent',
      SimBoundaryEventBehavior(_bridge, _activityBehavior, _scopeBehavior),
    );

    final catchBehavior =
        SimIntermediateCatchEventBehavior(_bridge, _activityBehavior);
    registerBehavior('bpmn:IntermediateCatchEvent', catchBehavior);
    registerBehavior('bpmn:ReceiveTask', catchBehavior);

    final throwBehavior = SimIntermediateThrowEventBehavior(
      _bridge,
      _activityBehavior,
      _eventBehaviors,
    );
    registerBehavior('bpmn:IntermediateThrowEvent', throwBehavior);
    registerBehavior('bpmn:SendTask', throwBehavior);

    registerBehavior(
      'bpmn:EndEvent',
      SimEndEventBehavior(_scopeBehavior, throwBehavior),
    );
    registerBehavior('bpmn:SequenceFlow', SimSequenceFlowBehavior(_bridge));
    registerBehavior('bpmn:MessageFlow', SimMessageFlowBehavior(_bridge));
    registerBehavior(
      'bpmn:EventBasedGateway',
      SimEventBasedGatewayBehavior(_bridge),
    );
    registerBehavior(
      'bpmn:ExclusiveGateway',
      SimExclusiveGatewayBehavior(_bridge, _scopeBehavior),
    );
    registerBehavior(
      'bpmn:ParallelGateway',
      SimParallelGatewayBehavior(_bridge, _activityBehavior),
    );
    registerBehavior(
      'bpmn:InclusiveGateway',
      SimInclusiveGatewayBehavior(_bridge, _activityBehavior),
    );
    registerBehavior(
      'bpmn:ComplexGateway',
      SimUnsupportedBehavior(_bridge, _activityBehavior),
    );
  }

  /// Registers a custom [SimulatorBehavior] for BPMN element type [elementType].
  void registerBehavior(String elementType, SimulatorBehavior behavior) {
    _behaviors[elementType] = behavior;
  }

  SimulatorBehavior? _behaviorFor(DiagramElement element) {
    final bo = getBusinessObject(element);
    final specificType = bo?.moddleType ?? element.type;
    final direct = _behaviors[specificType];
    if (direct != null) return direct;
    // Check known supertypes in specificity order if subclasses are added.
    for (final entry in _behaviors.entries) {
      if (isBpmn(element, entry.key)) return entry.value;
    }
    return null;
  }

  /// Subscribes to internal simulator events (`'trace'`, `'tick'`, `'reset'`,
  /// `'createScope'`, `'destroyScope'`, `'scopeChanged'`, `'elementChanged'`).
  void on(String event, void Function(Map<String, Object?> payload) callback) {
    _eventListeners
        .putIfAbsent(
          event,
          () => <void Function(Map<String, Object?>)>[],
        )
        .add(callback);
  }

  void off(String event, void Function(Map<String, Object?> payload) callback) {
    _eventListeners[event]?.remove(callback);
  }

  void _emit(
    String event, [
    Map<String, Object?> payload = const <String, Object?>{},
  ]) {
    final listeners = _eventListeners[event];
    if (listeners == null || listeners.isEmpty) return;
    for (final cb
        in List<void Function(Map<String, Object?>)>.of(listeners)) {
      cb(payload);
    }
  }

  void addListener(void Function(BpmnSimulationSnapshot snapshot) listener) {
    if (!_listeners.contains(listener)) {
      _listeners.add(listener);
    }
  }

  void removeListener(void Function(BpmnSimulationSnapshot snapshot) listener) {
    _listeners.remove(listener);
  }

  /// Clears stored per-element configuration (`wait`, `activeOutgoing`).
  void clearConfiguration() {
    _configuration.clear();
  }

  Map<String, Object?> getConfig(Object elementOrId) {
    final key = elementOrId is DiagramElement
        ? elementOrId.id
        : elementOrId.toString();
    return _configuration[key] ?? const <String, Object?>{};
  }

  void setConfig(Object elementOrId, Map<String, Object?> updated) {
    final key = elementOrId is DiagramElement
        ? elementOrId.id
        : elementOrId.toString();
    final existing = _configuration[key] ?? <String, Object?>{};
    _configuration[key] = <String, Object?>{
      ...existing,
      ...updated,
    };
    if (elementOrId is DiagramElement) {
      _elementChanged(elementOrId);
    }
    _notifyListeners();
  }

  void waitAtElement(DiagramElement element, [bool wait = true]) {
    _recordAction(
      BpmnSimulationAction(
        kind: 'waitAtElement',
        elementId: element.id,
        wait: wait,
      ),
    );
    setConfig(element, <String, Object?>{'wait': wait});
  }

  /// Configures the next outgoing sequence flow [outgoingFlowId] taken at
  /// Exclusive gateway [gatewayId].
  void setGatewayChoice(String gatewayId, String outgoingFlowId) {
    final flow = modeler.elementRegistry.get(outgoingFlowId);
    setConfig(gatewayId, <String, Object?>{
      'activeOutgoing': flow ?? outgoingFlowId,
    });
    _recordAction(
      BpmnSimulationAction(
        kind: 'setGatewayChoice',
        elementId: gatewayId,
        flowIds: <String>[outgoingFlowId],
      ),
    );
  }

  /// Configures multiple active outgoing sequence flow IDs for an
  /// InclusiveGateway [gatewayId] split.
  void setInclusiveGatewayChoices(String gatewayId, List<String> outgoingFlowIds) {
    final resolved = <Object>[
      for (final id in outgoingFlowIds)
        modeler.elementRegistry.get(id) ?? id,
    ];
    setConfig(gatewayId, <String, Object?>{'activeOutgoing': resolved});
    _recordAction(
      BpmnSimulationAction(
        kind: 'setInclusiveChoices',
        elementId: gatewayId,
        flowIds: List<String>.of(outgoingFlowIds),
      ),
    );
  }

  /// Resets active tokens, scopes, subscriptions, diagnostics, and trace history.
  /// Mirrors upstream `Simulator.reset()` while preserving UI config unless
  /// [clearActionHistory] is true.
  void reset({bool clearActionHistory = true}) {
    for (final scope in _scopes.toList()) {
      destroyScope(scope);
    }
    _scopes.clear();
    _subscriptions.clear();
    _queue.clear();
    _trace.clear();
    _completedElements.clear();
    _diagnostics.clear();
    _reportedDiagnosticKeys.clear();
    _changedElements.clear();
    _scopeCounter = 0;
    _instanceCounter = 0;
    _stepCount = 0;
    _isPaused = false;
    _rootScopesInitialized = false;
    if (clearActionHistory && !_replaying) {
      _history.clear();
    }
    _ensureRootScopesInitialized();
    _emit('tick');
    _emit('reset');
    _notifyListeners();
  }

  void pause() {
    _isPaused = true;
    _notifyListeners();
  }

  void resume() {
    _isPaused = false;
    _notifyListeners();
  }

  void _ensureRootScopesInitialized() {
    if (_rootScopesInitialized) return;
    _rootScopesInitialized = true;
    _initializeRootScopes();
  }

  void _initializeRootScopes() {
    for (final element in modeler.elementRegistry.getAll()) {
      if (!isAnyBpmn(
        element,
        const <String>['bpmn:Process', 'bpmn:Participant'],
      )) {
        continue;
      }
      if (element is! DiagramContainer) continue;
      final container = element as DiagramContainer;

      final scope = createScope(element: element, emitEvent: false);

      final startEvents = container.children.where(simIsStartEvent).toList();
      final implicitStarts =
          container.children.where(simIsImplicitStartEvent).toList();

      for (final startEvent in startEvents) {
        final event = getEvent(startEvent).copyWith(interrupting: false);
        subscribe(scope, event, (initiator) {
          return <TokenScope>[
            _dispatchSignal(
              element: element,
              startEvent: startEvent,
              initiator: initiator,
            ),
          ];
        });
      }

      if (startEvents.isEmpty) {
        for (final implicitStart in implicitStarts) {
          final event = getNoneEvent(implicitStart);
          subscribe(scope, event, (initiator) {
            return <TokenScope>[
              _dispatchSignal(
                element: element,
                initiator: initiator,
              ),
            ];
          });
        }
      }
    }
  }

  SimulatorEvent getNoneEvent(DiagramElement element) => SimulatorEvent(
        element: element,
        interrupting: false,
        boundary: false,
        hasIref: true,
        iref: element.id,
        type: 'none',
      );

  SimulatorEvent getEvent(Object elementOrEvent) {
    if (elementOrEvent is SimulatorEvent) return elementOrEvent;
    final element = elementOrEvent as DiagramElement;

    final interrupting = simIsInterrupting(element);
    final boundary = simIsBoundaryEvent(element);
    final iref = _createInternalRef(element);

    final defs = simGetEventDefinitions(element);
    if (defs.isEmpty) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: simIsImplicitMessageCatch(element) ? 'message' : 'none',
      );
    }

    final def = defs.first;
    if (def.instanceOf('bpmn:LinkEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'link',
        name: def.get('name') as String?,
      );
    }
    if (def.instanceOf('bpmn:SignalEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'signal',
        hasRef: true,
        ref: def.get('signalRef'),
      );
    }
    if (def.instanceOf('bpmn:TimerEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'timer',
      );
    }
    if (def.instanceOf('bpmn:ConditionalEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'condition',
      );
    }
    if (def.instanceOf('bpmn:EscalationEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'escalation',
        hasRef: true,
        ref: def.get('escalationRef'),
      );
    }
    if (def.instanceOf('bpmn:CancelEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'cancel',
      );
    }
    if (def.instanceOf('bpmn:ErrorEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'error',
        hasRef: true,
        ref: def.get('errorRef'),
      );
    }
    if (def.instanceOf('bpmn:MessageEventDefinition')) {
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'message',
        hasRef: true,
        ref: def.get('messageRef'),
      );
    }
    if (def.instanceOf('bpmn:CompensateEventDefinition')) {
      DiagramElement? ref;
      final activityRef = def.get('activityRef');
      if (activityRef is ModdleElement) {
        final actId = activityRef.get('id') as String?;
        if (actId != null) {
          ref = modeler.elementRegistry.get(actId);
        }
      }
      if (ref == null) {
        if (simIsStartEvent(element) && simIsEventSubProcess(element.parent)) {
          final parentSub = element.parent;
          final outer =
              parentSub is DiagramElement ? (parentSub as DiagramElement).parent : null;
          if (outer is DiagramElement) ref = outer as DiagramElement;
        } else if (simIsBoundaryEvent(element)) {
          if (element is DiagramShape) ref = element.host;
        } else {
          final p = element.parent;
          if (p is DiagramElement) ref = p as DiagramElement;
        }
      }
      return SimulatorEvent(
        element: element,
        interrupting: interrupting,
        boundary: boundary,
        hasIref: iref != null,
        iref: iref,
        type: 'compensate',
        hasRef: true,
        ref: ref,
        persistent: true,
      );
    }

    return SimulatorEvent(
      element: element,
      interrupting: interrupting,
      boundary: boundary,
      hasIref: iref != null,
      iref: iref,
      type: 'none',
    );
  }

  String? _createInternalRef(DiagramElement element) {
    if (simIsStartEvent(element) ||
        isBpmn(element, 'bpmn:IntermediateCatchEvent') ||
        isBpmn(element, 'bpmn:ReceiveTask') ||
        simIsSpecialBoundaryEvent(element)) {
      final bo = getBusinessObject(element);
      final name = bo?.get('name') as String?;
      return (name != null && name.isNotEmpty) ? name : element.id;
    }
    return null;
  }

  TokenScope createScope({
    required DiagramElement element,
    TokenScope? parent,
    TokenScope? initiator,
    bool emitEvent = true,
  }) {
    _ensureRootScopesInitialized();
    if (emitEvent) {
      _traceEvent('createScope', element, parent);
    }
    final int colorIndex;
    if (parent != null) {
      colorIndex = parent.colorIndex;
    } else if (emitEvent) {
      colorIndex = _instanceCounter++;
    } else {
      colorIndex = 0;
    }

    final scope = TokenScope(
      id: 'scope_${++_scopeCounter}',
      element: element,
      parent: parent,
      initiator: initiator,
      colorIndex: colorIndex,
      arrivingFlowId: initiator != null && simIsSequenceFlow(initiator.element)
          ? initiator.element.id
          : null,
    );

    _scopes.add(scope);

    if (emitEvent) {
      _emit('createScope', <String, Object?>{'scope': scope});
    }

    _elementChanged(element);
    if (parent != null) {
      _elementChanged(parent.element);
    }
    return scope;
  }

  TokenScope _initializeScope({
    required DiagramElement element,
    TokenScope? parent,
    TokenScope? initiator,
  }) {
    final scope = createScope(
      element: element,
      parent: parent,
      initiator: initiator,
    );

    final attachers = element is DiagramShape
        ? element.attachers
        : const <DiagramShape>[];

    final children = simGetChildren(element, modeler.elementRegistry);
    for (final childElement in children) {
      if (simIsEventSubProcess(childElement)) {
        final starts = simGetChildren(childElement, modeler.elementRegistry)
            .where((el) => simIsStartEvent(el) && !simIsCompensationEvent(el))
            .toList();
        for (final startEvent in starts) {
          subscribe(scope, startEvent, (init) {
            return <TokenScope>[
              _dispatchSignal(
                element: childElement,
                parentScope: scope,
                startEvent: startEvent,
                initiator: init,
              ),
            ];
          });
        }
      }
    }

    for (final attacher in attachers) {
      if (simIsBoundaryEvent(attacher) && !simIsCompensationEvent(attacher)) {
        subscribe(scope, attacher, (init) {
          return <TokenScope>[
            _dispatchSignal(
              element: attacher,
              parentScope: scope.parent,
              hostScope: scope,
              initiator: init,
            ),
          ];
        });
      }
    }

    return scope;
  }

  void destroyScope(TokenScope scope, [TokenScope? initiator]) {
    if (scope.destroyed) return;
    scope.destroy(initiator);

    for (final subscription in scope.subscriptions.toList()) {
      final trait = simEffectiveSubscriptionTrait(subscription.event);
      if (!scope.hasTrait(trait)) {
        unsubscribe(subscription);
      }
    }

    if (scope.destroyed) {
      for (final childScope in List<TokenScope>.of(scope.children)) {
        if (!childScope.destroyed) {
          destroyScope(childScope, initiator);
        }
      }

      if (!identical(scope.scopeState.name, 'activated') ||
          _trace.isNotEmpty) {
        // Root template scopes torn down on reset when no run occurred don't
        // need destroy traces, whereas live simulation scopes always record.
        if (scope.running ||
            scope.completed ||
            scope.failed ||
            scope.canceled ||
            scope.parent != null ||
            scope.initiator != null) {
          _traceEvent('destroyScope', scope.element, scope);
        }
      }

      _scopes.remove(scope);
      if (scope.completed &&
          !scope.failed &&
          !scope.canceled &&
          (!scope.hasTrait(ScopeTraits.terminated) ||
              identical(scope, initiator)) &&
          !isBpmn(scope.element, 'bpmn:SequenceFlow') &&
          !isBpmn(scope.element, 'bpmn:MessageFlow') &&
          !isBpmn(scope.element, 'bpmn:Process') &&
          !isBpmn(scope.element, 'bpmn:Participant')) {
        _completedElements.add(scope.element.id);
      }
      _emit('destroyScope', <String, Object?>{'scope': scope});
    }

    _elementChanged(scope.element);
    if (scope.parent != null) {
      _elementChanged(scope.parent!.element);
    }
  }

  SimulatorSubscription subscribe(
    TokenScope scope,
    Object eventOrElement,
    List<TokenScope> Function(TokenScope? initiator) triggerFn,
  ) {
    final event = getEvent(eventOrElement);
    late final SimulatorSubscription subscription;
    subscription = SimulatorSubscription(
      scope: scope,
      event: event,
      element: event.element,
      triggerFn: triggerFn,
      onRemove: unsubscribe,
    );
    _subscriptions.add(subscription);
    scope.subscriptions.add(subscription);
    if (event.element != null) {
      _elementChanged(event.element!);
    }
    return subscription;
  }

  void unsubscribe(SimulatorSubscription subscription) {
    subscription.removed = true;
    _subscriptions.remove(subscription);
    subscription.scope.subscriptions.remove(subscription);
    if (subscription.event.element != null) {
      _elementChanged(subscription.event.element!);
    }
  }

  List<TokenScope> trigger({
    required Object eventOrElement,
    required TokenScope scope,
    TokenScope? initiator,
  }) {
    _ensureRootScopesInitialized();
    final event = getEvent(eventOrElement);
    final subs = scope.subscriptions;

    var matching =
        subs.where((s) => simEventsMatch(event, s.event)).toList();

    if (event.type == 'error' || event.type == 'escalation') {
      final refMatching =
          matching.where((s) => simRefsMatch(event, s.event)).toList();
      final allBoundaryAndRefBoundary =
          matching.every((s) => s.event.boundary) &&
              refMatching.any((s) => s.event.boundary);
      final anyNonBoundaryRef = refMatching.any((s) => !s.event.boundary);
      if (allBoundaryAndRefBoundary || anyNonBoundaryRef) {
        matching = refMatching;
      }
    }

    final nonInterrupting =
        matching.where((s) => !s.event.interrupting).toList();
    final interrupting =
        matching.where((s) => s.event.interrupting).toList();

    if (interrupting.isEmpty) {
      final triggeredScopes = <TokenScope>[];
      for (final sub in nonInterrupting) {
        triggeredScopes.addAll(sub.triggerFn(initiator));
      }
      if (autoDrain && !_isPaused) {
        _drainQueue();
      } else {
        _notifyListeners();
      }
      return triggeredScopes;
    }

    final interrupt = interrupting.firstWhere(
      (s) => !s.event.boundary,
      orElse: () => interrupting.first,
    );

    final remaining = subs
        .where(
          (s) =>
              s.event.persistent ||
              (s.event.boundary && !interrupt.event.boundary),
        )
        .toSet();

    for (final s in subs.toList()) {
      if (!remaining.contains(s)) {
        s.remove();
      }
    }

    final result = interrupt.triggerFn(initiator);
    if (autoDrain && !_isPaused) {
      _drainQueue();
    } else {
      _notifyListeners();
    }
    return result;
  }

  List<SimulatorSubscription> findSubscriptions({
    Object? eventOrElement,
    DiagramElement? element,
    List<DiagramElement>? elements,
    TokenScope? scope,
  }) {
    _ensureRootScopesInitialized();
    final targetElements =
        elements ?? (element != null ? <DiagramElement>[element] : null);
    final event = eventOrElement != null ? getEvent(eventOrElement) : null;

    return _subscriptions.where((s) {
      if (event != null && !simEventsMatch(event, s.event)) return false;
      if (targetElements != null && !targetElements.contains(s.element)) {
        return false;
      }
      if (scope != null && !identical(scope, s.scope)) return false;
      return true;
    }).toList();
  }

  SimulatorSubscription? findSubscription({
    Object? eventOrElement,
    DiagramElement? element,
    List<DiagramElement>? elements,
    TokenScope? scope,
  }) {
    final matches = findSubscriptions(
      eventOrElement: eventOrElement,
      element: element,
      elements: elements,
      scope: scope,
    );
    return matches.isEmpty ? null : matches.first;
  }

  List<TokenScope> findScopes({
    DiagramElement? element,
    DiagramElement? waitsOnElement,
    TokenScope? parent,
    int? trait = ScopeTraits.running,
    Object? subscribedTo,
    bool Function(TokenScope scope)? predicate,
  }) {
    _ensureRootScopesInitialized();
    if (predicate != null) {
      return _scopes.where(predicate).toList();
    }
    return _scopes.where((scope) {
      if (element != null && !identical(scope.element, element)) return false;
      if (parent != null && !identical(scope.parent, parent)) return false;
      if (waitsOnElement != null &&
          scope.getTokensByElement(waitsOnElement) <= 0) {
        return false;
      }
      if (trait != null && !scope.hasTrait(trait)) return false;
      if (subscribedTo != null) {
        final hasSub = findSubscriptions(
          eventOrElement: subscribedTo,
          scope: scope,
        ).isNotEmpty;
        if (!hasSub) return false;
      }
      return true;
    }).toList();
  }

  TokenScope? findScope({
    DiagramElement? element,
    DiagramElement? waitsOnElement,
    TokenScope? parent,
    int? trait = ScopeTraits.running,
    Object? subscribedTo,
    bool Function(TokenScope scope)? predicate,
  }) {
    final matches = findScopes(
      element: element,
      waitsOnElement: waitsOnElement,
      parent: parent,
      trait: trait,
      subscribedTo: subscribedTo,
      predicate: predicate,
    );
    return matches.isEmpty ? null : matches.first;
  }

  SimulatorEvent? waitForScopes(TokenScope scope, List<TokenScope> scopes) {
    if (scopes.isEmpty) return null;

    const event = SimulatorEvent(
      type: 'all-completed',
      persistent: false,
    );
    final remaining = Set<TokenScope>.of(scopes);
    late void Function(Map<String, Object?> payload) listener;
    listener = (payload) {
      final destroyedScope = payload['scope'] as TokenScope?;
      if (destroyedScope != null) {
        remaining.remove(destroyedScope);
      }
      if (remaining.isEmpty) {
        off('destroyScope', listener);
        trigger(scope: scope, eventOrElement: event);
      }
    };
    on('destroyScope', listener);
    return event;
  }

  TokenScope _dispatchSignal({
    required DiagramElement element,
    TokenScope? parentScope,
    TokenScope? initiator,
    TokenScope? scope,
    DiagramElement? startEvent,
    TokenScope? hostScope,
    List<DiagramElement>? startNodes,
  }) {
    final resolvedScope = scope ??
        _initializeScope(
          element: element,
          parent: parentScope,
          initiator: initiator,
        );

    _enqueue(resolvedScope, () {
      if (!resolvedScope.running) {
        resolvedScope.start();
      }
      _traceEvent('signal', element, resolvedScope);
      _behaviorFor(element)?.signal(
        SimulatorContext(
          element: element,
          scope: resolvedScope,
          parentScope: parentScope,
          initiator: initiator,
          startEvent: startEvent,
          hostScope: hostScope,
          startNodes: startNodes,
        ),
      );
      if (resolvedScope.parent != null) {
        _emit('scopeChanged', <String, Object?>{'scope': resolvedScope.parent});
      }
    });

    return resolvedScope;
  }

  TokenScope _dispatchEnter({
    required DiagramElement element,
    required TokenScope scope,
    TokenScope? initiator,
  }) {
    final resolvedInitiator = initiator ?? scope;
    final childScope = _initializeScope(
      element: element,
      parent: scope,
      initiator: resolvedInitiator,
    );

    _enqueue(childScope, () {
      if (!childScope.running) {
        childScope.start();
      }
      _traceEvent('enter', element, scope);
      _behaviorFor(element)?.enter(
        SimulatorContext(
          element: element,
          scope: childScope,
          parentScope: scope,
          initiator: resolvedInitiator,
        ),
      );
      if (childScope.parent != null) {
        _emit('scopeChanged', <String, Object?>{'scope': childScope.parent});
      }
    });

    return childScope;
  }

  void _dispatchExit({
    required DiagramElement element,
    required TokenScope scope,
    TokenScope? initiator,
  }) {
    final resolvedInitiator = initiator ?? scope;
    _enqueue(scope, () {
      _traceEvent('exit', element, scope);
      if (!isBpmn(element, 'bpmn:SequenceFlow') &&
          !isBpmn(element, 'bpmn:MessageFlow') &&
          !isBpmn(element, 'bpmn:Process') &&
          !isBpmn(element, 'bpmn:Participant')) {
        _completedElements.add(element.id);
      }
      _behaviorFor(element)?.exit(
        SimulatorContext(
          element: element,
          scope: scope,
          initiator: resolvedInitiator,
        ),
      );
      if (scope.running) {
        scope.complete();
      }
      destroyScope(scope, resolvedInitiator);
      if (scope.parent != null) {
        _emit('scopeChanged', <String, Object?>{'scope': scope.parent});
      }
    });
  }

  void _enqueue(TokenScope scope, void Function() run) {
    _queue.add(_SimulationJob(scope: scope, run: run));
  }

  /// Launches a new concurrent process instance starting from [startEvent]
  /// (or an implicit start node inside a Process/Participant).
  TokenScope triggerStart(DiagramElement startEvent) {
    _ensureRootScopesInitialized();
    _recordAction(
      BpmnSimulationAction(kind: 'triggerStart', elementId: startEvent.id),
    );

    final sub = findSubscription(element: startEvent);
    if (sub != null) {
      final triggered = trigger(eventOrElement: sub.event, scope: sub.scope);
      if (triggered.isNotEmpty) return triggered.first;
    }

    // Fallback for programmatic implicit start node or dynamically added start.
    final owner = _findProcessOrParticipantParent(startEvent);
    if (owner is DiagramElement) {
      final scope = _dispatchSignal(
        element: owner as DiagramElement,
        startEvent: simIsStartEvent(startEvent) ? startEvent : null,
        startNodes: simIsStartEvent(startEvent)
            ? null
            : <DiagramElement>[startEvent],
      );
      if (autoDrain && !_isPaused) {
        _drainQueue();
      } else {
        _notifyListeners();
      }
      return scope;
    }

    final fallback = _initializeScope(element: startEvent);
    if (autoDrain && !_isPaused) {
      _drainQueue();
    } else {
      _notifyListeners();
    }
    return fallback;
  }

  /// Fires a specific [subscription] cleanly (used by differential runner and
  /// interactive event triggers).
  List<TokenScope> triggerSubscription(
    SimulatorSubscription subscription, {
    TokenScope? initiator,
  }) {
    _recordAction(
      BpmnSimulationAction(
        kind: 'triggerSubscription',
        elementId: subscription.element?.id ?? subscription.scope.element.id,
        scopeId: subscription.scope.id,
      ),
    );
    return trigger(
      eventOrElement: subscription.event,
      scope: subscription.scope,
      initiator: initiator,
    );
  }

  /// Signals a waiting element (paused Task, IntermediateCatchEvent,
  /// ReceiveTask, BoundaryEvent, or outgoing MessageFlow).
  bool signal(DiagramElement element, {TokenScope? scope}) {
    _ensureRootScopesInitialized();

    if (simIsMessageFlow(element)) {
      _recordAction(
        BpmnSimulationAction(
          kind: 'signal',
          elementId: element.id,
          scopeId: scope?.id,
        ),
      );
      _dispatchSignal(element: element, scope: scope);
      if (autoDrain && !_isPaused) {
        _drainQueue();
      } else {
        _notifyListeners();
      }
      return true;
    }

    final matchingSub = findSubscription(element: element, scope: scope);
    if (matchingSub != null) {
      _recordAction(
        BpmnSimulationAction(
          kind: 'signal',
          elementId: element.id,
          scopeId: scope?.id,
        ),
      );
      trigger(eventOrElement: matchingSub.event, scope: matchingSub.scope);
      return true;
    }

    return false;
  }

  /// Executes one queued job when running (or unconditionally with
  /// [ignorePause] set to `true`).
  bool step({bool ignorePause = false}) {
    if (!ignorePause && _isPaused) return false;

    if (_queue.isEmpty && !pauseAtCatchEvents) {
      // Auto-advance waiting IntermediateCatchEvent / ReceiveTask when configured.
      for (final sub in _subscriptions.toList()) {
        final el = sub.element;
        if (el != null &&
            (isBpmn(el, 'bpmn:IntermediateCatchEvent') ||
                isBpmn(el, 'bpmn:ReceiveTask')) &&
            !identical(sub.scope.state, TokenScopeState.completed) &&
            !sub.scope.hasTrait(ScopeTraits.activated)) {
          trigger(eventOrElement: sub.event, scope: sub.scope);
          return true;
        }
      }
    }

    if (_queue.isEmpty) return false;

    final job = _queue.removeFirst();
    final wasDraining = _isDraining;
    _isDraining = true;
    try {
      if (!job.scope.destroyed) {
        _stepCount++;
        job.run();
      }
    } finally {
      _isDraining = wasDraining;
    }

    if (!pauseAtCatchEvents && _queue.isEmpty) {
      for (final sub in _subscriptions.toList()) {
        final el = sub.element;
        if (el != null &&
            (isBpmn(el, 'bpmn:IntermediateCatchEvent') ||
                isBpmn(el, 'bpmn:ReceiveTask')) &&
            !sub.scope.hasTrait(ScopeTraits.activated)) {
          trigger(eventOrElement: sub.event, scope: sub.scope);
          break;
        }
      }
    }

    if (_queue.isEmpty) {
      _emit('tick');
    }
    _notifyListeners();
    return true;
  }

  /// Runs queued steps until the queue is empty, paused, or [maxSteps] reached.
  int runUntilIdle({int maxSteps = 2000}) {
    var executed = 0;
    while (!_isPaused && executed < maxSteps) {
      if (_queue.isEmpty) {
        if (!pauseAtCatchEvents) {
          final advanced = _autoTriggerCatchSubscription();
          if (advanced) {
            executed++;
            continue;
          }
        }
        break;
      }
      if (!step()) break;
      executed++;
    }
    return executed;
  }

  void _drainQueue() {
    if (_isDraining) return;
    _isDraining = true;
    try {
      var guard = 0;
      while (_queue.isNotEmpty && !_isPaused && guard < 10000) {
        final job = _queue.removeFirst();
        if (!job.scope.destroyed) {
          _stepCount++;
          job.run();
        }
        guard++;
      }
      if (_queue.isEmpty) {
        _emit('tick');
      }
      _notifyListeners();
    } finally {
      _isDraining = false;
    }
  }

  bool _autoTriggerCatchSubscription() {
    for (final sub in _subscriptions.toList()) {
      final el = sub.element;
      if (el == null || sub.scope.hasTrait(ScopeTraits.activated)) continue;
      if (isBpmn(el, 'bpmn:IntermediateCatchEvent') ||
          isBpmn(el, 'bpmn:ReceiveTask')) {
        trigger(eventOrElement: sub.event, scope: sub.scope);
        return true;
      }
    }
    return false;
  }

  /// Deterministic history replay up to [actionCount] actions from a clean
  /// reset (preserving configuration cleared before replay).
  void replayTo(int actionCount) {
    final targetActions = _history.take(actionCount).toList();
    _replaying = true;
    try {
      clearConfiguration();
      reset(clearActionHistory: false);
      for (final action in targetActions) {
        _applyAction(action);
        runUntilIdle();
      }
    } finally {
      _replaying = false;
      _notifyListeners();
    }
  }

  /// Serializes recorded user actions cleanly for reproducible sharing/tests.
  String exportHistoryJson() => jsonEncode(
        _history.map((a) => a.toJson()).toList(),
      );

  /// Replays a previously exported JSON action log deterministically.
  void replayFromJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<Object?>;
    final actions = decoded
        .whereType<Map<String, Object?>>()
        .map(BpmnSimulationAction.fromJson)
        .toList();
    _history
      ..clear()
      ..addAll(actions);
    replayTo(actions.length);
  }

  void _applyAction(BpmnSimulationAction action) {
    final el = modeler.elementRegistry.get(action.elementId);
    switch (action.kind) {
      case 'setGatewayChoice':
        if (action.flowIds.isNotEmpty) {
          setGatewayChoice(action.elementId, action.flowIds.first);
        }
      case 'setInclusiveChoices':
        setInclusiveGatewayChoices(action.elementId, action.flowIds);
      case 'waitAtElement':
        if (el != null) waitAtElement(el, action.wait ?? true);
      case 'triggerStart':
        if (el != null) triggerStart(el);
      case 'signal':
        if (el != null) {
          final targetScope = action.scopeId != null
              ? _scopes.cast<TokenScope?>().firstWhere(
                    (s) => s?.id == action.scopeId,
                    orElse: () => null,
                  )
              : null;
          signal(el, scope: targetScope);
        }
      case 'triggerSubscription':
        if (el != null) {
          final sub = findSubscription(element: el);
          if (sub != null) {
            triggerSubscription(sub);
          }
        }
    }
  }

  void _recordAction(BpmnSimulationAction action) {
    if (_replaying) return;
    _history.add(action);
  }

  BpmnSimulationSnapshot get snapshot {
    _ensureRootScopesInitialized();

    final tokenCounts = <String, int>{};
    final activeIds = <String>{};
    final primaryColorByElement = <String, int>{};
    final triggerableIds = <String>{};
    var activeInstances = 0;

    for (final s in _scopes) {
      if (s.destroyed || s.hasTrait(ScopeTraits.activated)) continue;
      if (isAnyBpmn(
        s.element,
        const <String>['bpmn:Process', 'bpmn:Participant'],
      )) {
        activeInstances++;
        continue;
      }
      if (s.hasTrait(ScopeTraits.ended)) continue;
      final id = s.element.id;
      activeIds.add(id);
      tokenCounts[id] = (tokenCounts[id] ?? 0) + 1;
      primaryColorByElement.putIfAbsent(id, () => s.colorIndex);
    }

    for (final sub in _subscriptions) {
      final el = sub.element;
      if (el == null) continue;
      if (sub.event.type == 'compensate' ||
          sub.event.type == 'exit' ||
          sub.event.type == 'pre-exit') {
        continue;
      }
      triggerableIds.add(el.id);
    }

    if (_queue.isEmpty) {
      final deadlockedGateways = _detectDeadlockedJoins();
      for (final gwId in deadlockedGateways) {
        _recordDiagnosticOnce(
          key: 'deadlock:$gwId',
          code: 'DEADLOCK',
          severity: BpmnSimulationDiagnosticSeverity.error,
          elementId: gwId,
          message:
              'Joining gateway "$gwId" has waiting token(s) on some incoming '
              'SequenceFlows while sibling branches have not arrived.',
        );
      }
    }

    final deadlocked =
        _queue.isEmpty && _detectDeadlockedJoins().isNotEmpty;

    return BpmnSimulationSnapshot(
      isRunning: activeIds.isNotEmpty || _queue.isNotEmpty || activeInstances > 0,
      isPaused: _isPaused,
      stepCount: _stepCount,
      activeElementIds: Set<String>.unmodifiable(activeIds),
      completedElementIds: Set<String>.unmodifiable(_completedElements),
      tokenCountsByElement: Map<String, int>.unmodifiable(tokenCounts),
      scopes: List<TokenScope>.unmodifiable(_scopes),
      trace: List<SimulationTraceEvent>.unmodifiable(_trace),
      isDeadlocked: deadlocked,
      diagnostics: List<BpmnSimulationDiagnostic>.unmodifiable(_diagnostics),
      primaryScopeColorByElement:
          Map<String, int>.unmodifiable(primaryColorByElement),
      triggerableElementIds: Set<String>.unmodifiable(triggerableIds),
      activeInstanceCount: activeInstances,
      history: List<BpmnSimulationAction>.unmodifiable(_history),
    );
  }

  List<String> _detectDeadlockedJoins() {
    final waitingFlowsByGateway = <String, Set<String>>{};
    for (final s in _scopes) {
      if (s.destroyed || s.hasTrait(ScopeTraits.activated)) continue;
      if (isAnyBpmn(
        s.element,
        const <String>['bpmn:ParallelGateway', 'bpmn:InclusiveGateway'],
      )) {
        final flowId = s.arrivingFlowId;
        if (flowId != null) {
          waitingFlowsByGateway
              .putIfAbsent(s.element.id, () => <String>{})
              .add(flowId);
        }
      }
    }

    final stuckGateways = <String>[];
    for (final entry in waitingFlowsByGateway.entries) {
      final gw = modeler.elementRegistry.get(entry.key);
      if (gw == null) continue;
      final incomingFlows = simFilterSequenceFlows(gw.incoming);
      if (incomingFlows.length > 1 &&
          entry.value.length < incomingFlows.length) {
        final nonGatewayActive = _scopes.any(
          (s) =>
              !s.destroyed &&
              !s.hasTrait(ScopeTraits.activated) &&
              !s.hasTrait(ScopeTraits.ended) &&
              !isAnyBpmn(
                s.element,
                const <String>[
                  'bpmn:Process',
                  'bpmn:Participant',
                  'bpmn:ParallelGateway',
                  'bpmn:InclusiveGateway',
                ],
              ),
        );
        if (!nonGatewayActive) {
          stuckGateways.add(entry.key);
        }
      }
    }
    return stuckGateways;
  }

  DiagramContainer? _findProcessOrParticipantParent(DiagramElement el) {
    DiagramContainer? current = el.parent;
    while (current != null) {
      if (current is DiagramRoot ||
          isBpmn(current, 'bpmn:Participant') ||
          isBpmn(current, 'bpmn:Process')) {
        return current;
      }
      current = current is DiagramElement
          ? (current as DiagramElement).parent
          : null;
    }
    return modeler.canvas.rootElement;
  }

  void _recordMultiInstanceTrace(DiagramElement element, TokenScope scope) {
    for (var i = 0; i < defaultMultiInstanceCount; i++) {
      _trace.add(
        SimulationTraceEvent(
          type: 'trace',
          elementId: element.id,
          scopeId: scope.id,
          stepIndex: _stepCount,
          detail: 'mi#${i + 1}/$defaultMultiInstanceCount',
        ),
      );
    }
  }

  void _recordDiagnosticOnce({
    required String key,
    required String code,
    required BpmnSimulationDiagnosticSeverity severity,
    required String message,
    String? elementId,
  }) {
    if (!_reportedDiagnosticKeys.add(key)) return;
    _diagnostics.add(
      BpmnSimulationDiagnostic(
        code: code,
        severity: severity,
        message: message,
        elementId: elementId,
      ),
    );
  }

  void _traceEvent(String action, DiagramElement? element, TokenScope? scope) {
    final evt = SimulationTraceEvent(
      type: action,
      elementId: element?.id ?? 'null',
      scopeId: scope?.id,
      stepIndex: _stepCount,
    );
    _trace.add(evt);
    _emit('trace', <String, Object?>{
      'action': action,
      'element': element,
      'scope': scope,
    });
  }

  void _elementChanged(DiagramElement element) {
    _changedElements.add(element);
    if (_queue.isEmpty) {
      _emit('tick');
    }
  }

  void _notifyListeners() {
    if (_listeners.isEmpty) return;
    final snap = snapshot;
    for (final listener
        in List<void Function(BpmnSimulationSnapshot)>.of(_listeners)) {
      listener(snap);
    }
  }
}
