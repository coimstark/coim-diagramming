import 'package:diagram_core/diagram_core.dart';

import 'scope_states.dart';
import 'scope_traits.dart';
import 'sim_utils.dart';

/// Lifecycle state summary for [TokenScope], compatible with high-level UI
/// queries while backing full upstream [ScopeState] state-machine transitions.
enum TokenScopeState {
  running,
  waiting,
  completed,
  failed,
  terminated,
}

/// Severity for diagnostics reported by [BpmnTokenSimulator].
enum BpmnSimulationDiagnosticSeverity {
  info,
  warning,
  error,
}

/// Diagnostic explaining deadlocks, scope termination, or runtime execution
/// semantics outside the scope of visual token simulation.
final class BpmnSimulationDiagnostic {
  const BpmnSimulationDiagnostic({
    required this.code,
    required this.severity,
    required this.message,
    this.elementId,
  });

  final String code;
  final BpmnSimulationDiagnosticSeverity severity;
  final String message;
  final String? elementId;

  @override
  String toString() =>
      '[${severity.name}:$code] ${elementId ?? '<diagram>'}: $message';
}

/// Active event subscription bound to a [TokenScope].
class SimulatorSubscription {
  SimulatorSubscription({
    required this.scope,
    required this.event,
    required this.element,
    required this.triggerFn,
    required this.onRemove,
  });

  final TokenScope scope;
  final SimulatorEvent event;
  final DiagramElement? element;
  final List<TokenScope> Function(TokenScope? initiator) triggerFn;
  final void Function(SimulatorSubscription subscription) onRemove;

  bool removed = false;

  void remove() {
    if (removed) return;
    removed = true;
    onRemove(this);
  }
}

/// Extensible condition evaluator contract for conditional sequence flows during
/// simulation when no manual gateway override is active.
abstract interface class BpmnExpressionEvaluator {
  /// Returns `true` if [conditionExpression] holds for [gatewayElement] /
  /// [flowElement], `false` if it does not hold, or `null` to defer to manual /
  /// default simulation routing.
  bool? evaluateCondition({
    required DiagramElement gatewayElement,
    required DiagramConnection flowElement,
    required String conditionExpression,
    required TokenScope scope,
  });
}

/// User-initiated simulation action recorded for deterministic history and
/// replay.
final class BpmnSimulationAction {
  const BpmnSimulationAction({
    required this.kind,
    required this.elementId,
    this.scopeId,
    this.flowIds = const <String>[],
    this.wait,
  });

  /// Action kind: `'triggerStart'`, `'signal'`, `'triggerSubscription'`,
  /// `'setGatewayChoice'`, `'setInclusiveChoices'`, or `'waitAtElement'`.
  final String kind;
  final String elementId;
  final String? scopeId;
  final List<String> flowIds;
  final bool? wait;

  Map<String, Object?> toJson() => <String, Object?>{
        'kind': kind,
        'elementId': elementId,
        if (scopeId != null) 'scopeId': scopeId,
        if (flowIds.isNotEmpty) 'flowIds': flowIds,
        if (wait != null) 'wait': wait,
      };

  static BpmnSimulationAction fromJson(Map<String, Object?> json) {
    final rawFlows = json['flowIds'];
    return BpmnSimulationAction(
      kind: json['kind'] as String,
      elementId: json['elementId'] as String,
      scopeId: json['scopeId'] as String?,
      flowIds: rawFlows is List
          ? rawFlows.whereType<String>().toList()
          : const <String>[],
      wait: json['wait'] as bool?,
    );
  }
}

/// Execution scope created for a Process, Participant, SubProcess, Transaction,
/// FlowNode, or SequenceFlow in the token simulator, mirroring upstream
/// `bpmn-js-token-simulation/lib/simulator/Scope.js`.
class TokenScope {
  TokenScope({
    required this.id,
    required this.element,
    this.parent,
    this.initiator,
    this.colorIndex = 0,
    this.arrivingFlowId,
  }) : _scopeState = ScopeStates.activated {
    parent?.children.add(this);
  }

  final String id;
  final DiagramElement element;
  final TokenScope? parent;
  final TokenScope? initiator;
  final int colorIndex;
  String? arrivingFlowId;

  ScopeState _scopeState;
  final Set<SimulatorSubscription> subscriptions = <SimulatorSubscription>{};
  final List<TokenScope> children = <TokenScope>[];

  TokenScope? failInitiator;
  TokenScope? cancelInitiator;
  TokenScope? terminateInitiator;
  TokenScope? destroyInitiator;

  /// Optional per-scope message flow state used by `ActivityBehavior`.
  List<({DiagramConnection? incoming, DiagramConnection? outgoing})>?
      messageContexts;
  DiagramConnection? expectedIncoming;

  /// Current upstream [ScopeState] state-machine node.
  ScopeState get scopeState => _scopeState;

  bool hasTrait(int trait) => _scopeState.hasTrait(trait);

  bool get running => hasTrait(ScopeTraits.running);
  bool get destroyed => hasTrait(ScopeTraits.destroyed);
  bool get completed => hasTrait(ScopeTraits.completed);
  bool get canceled => hasTrait(ScopeTraits.canceled);
  bool get failed => hasTrait(ScopeTraits.failed);
  bool get active => hasTrait(ScopeTraits.active);
  bool get compensableState => hasTrait(ScopeTraits.compensable);
  bool get isActive => active && !destroyed;

  /// High-level enum view compatible with previous SDK callers.
  TokenScopeState get state {
    if (hasTrait(ScopeTraits.terminated)) return TokenScopeState.terminated;
    if (hasTrait(ScopeTraits.failed) || hasTrait(ScopeTraits.canceled)) {
      return TokenScopeState.failed;
    }
    if (hasTrait(ScopeTraits.completed)) return TokenScopeState.completed;
    if (subscriptions.any((s) => !s.event.persistent)) {
      return TokenScopeState.waiting;
    }
    return TokenScopeState.running;
  }

  TokenScope start() {
    _scopeState = _scopeState.start();
    return this;
  }

  TokenScope makeCompensable() {
    _scopeState = _scopeState.compensable();
    return this;
  }

  TokenScope fail([TokenScope? initiator]) {
    if (!failed) {
      _scopeState = _scopeState.fail();
      failInitiator = initiator;
    }
    return this;
  }

  TokenScope cancel([TokenScope? initiator]) {
    if (!canceled) {
      _scopeState = _scopeState.cancel();
      cancelInitiator = initiator;
    }
    return this;
  }

  TokenScope terminate([TokenScope? initiator]) {
    _scopeState = _scopeState.terminate();
    terminateInitiator = initiator;
    return this;
  }

  TokenScope complete() {
    _scopeState = _scopeState.complete();
    return this;
  }

  TokenScope destroy([TokenScope? initiator]) {
    _scopeState = _scopeState.destroy();
    destroyInitiator = initiator;
    return this;
  }

  /// Total non-destroyed child token scopes inside this scope (upstream `Scope.getTokens`).
  int getTokens() => children.where((c) => !c.destroyed).length;

  /// Non-destroyed child token scopes currently located on [el] (upstream
  /// `Scope.getTokensByElement`).
  int getTokensByElement(DiagramElement el) =>
      children.where((c) => !c.destroyed && identical(c.element, el)).length;
}

/// Immutable trace record emitted on every simulation step.
final class SimulationTraceEvent {
  const SimulationTraceEvent({
    required this.type,
    required this.elementId,
    required this.scopeId,
    required this.stepIndex,
    this.detail,
  });

  /// Action name (`'enter'`, `'exit'`, `'signal'`, `'createScope'`,
  /// `'destroyScope'`, or `'trace'`).
  final String type;
  final String elementId;
  final String? scopeId;
  final int stepIndex;
  final String? detail;

  /// Canonical `action:elementId:scopeId` representation matching upstream
  /// `SimulatorSpec.js` traces.
  String toCanonical() => '$type:$elementId:${scopeId ?? 'null'}';

  @override
  String toString() =>
      '[$stepIndex] $type($elementId, scope=$scopeId${detail != null ? ', $detail' : ''})';
}

/// Immutable snapshot of the current visual simulation state.
final class BpmnSimulationSnapshot {
  const BpmnSimulationSnapshot({
    required this.isRunning,
    required this.isPaused,
    required this.stepCount,
    required this.activeElementIds,
    required this.completedElementIds,
    required this.tokenCountsByElement,
    required this.scopes,
    required this.trace,
    this.isDeadlocked = false,
    this.diagnostics = const <BpmnSimulationDiagnostic>[],
    this.primaryScopeColorByElement = const <String, int>{},
    this.triggerableElementIds = const <String>{},
    this.activeInstanceCount = 0,
    this.history = const <BpmnSimulationAction>[],
  });

  final bool isRunning;
  final bool isPaused;
  final int stepCount;
  final Set<String> activeElementIds;
  final Set<String> completedElementIds;
  final Map<String, int> tokenCountsByElement;
  final List<TokenScope> scopes;
  final List<SimulationTraceEvent> trace;
  final bool isDeadlocked;
  final List<BpmnSimulationDiagnostic> diagnostics;
  final Map<String, int> primaryScopeColorByElement;
  final Set<String> triggerableElementIds;
  final int activeInstanceCount;
  final List<BpmnSimulationAction> history;
}
