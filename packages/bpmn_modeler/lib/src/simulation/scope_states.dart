import 'scope_traits.dart';

/// Error thrown when attempting an invalid lifecycle transition on a [ScopeState].
class IllegalScopeTransitionError extends StateError {
  IllegalScopeTransitionError(this.stateName, this.target)
      : super('illegal transition: $stateName -> $target');

  final String stateName;
  final String target;
}

/// Finite-state descriptor for a [TokenScope] lifecycle phase, matching
/// `bpmn-js-token-simulation/lib/simulator/ScopeStates.js`.
class ScopeState {
  ScopeState(this.name, this.traits);

  final String name;
  final int traits;

  ScopeState? _start;
  ScopeState? _cancel;
  ScopeState? _complete;
  ScopeState? _destroy;
  ScopeState? _fail;
  ScopeState? _terminate;
  ScopeState? _compensable;

  void _configure({
    ScopeState? start,
    ScopeState? cancel,
    ScopeState? complete,
    ScopeState? destroy,
    ScopeState? fail,
    ScopeState? terminate,
    ScopeState? compensable,
  }) {
    _start = start;
    _cancel = cancel;
    _complete = complete;
    _destroy = destroy;
    _fail = fail;
    _terminate = terminate;
    _compensable = compensable;
  }

  /// Returns `true` if all bits in [trait] (any overlap) match this state.
  bool hasTrait(int trait) => (traits & trait) != 0;

  ScopeState start() =>
      _start ?? (throw IllegalScopeTransitionError(name, 'start'));

  ScopeState complete() =>
      _complete ?? (throw IllegalScopeTransitionError(name, 'complete'));

  ScopeState destroy() =>
      _destroy ?? (throw IllegalScopeTransitionError(name, 'destroy'));

  ScopeState cancel() =>
      _cancel ?? (throw IllegalScopeTransitionError(name, 'cancel'));

  ScopeState fail() =>
      _fail ?? (throw IllegalScopeTransitionError(name, 'fail'));

  ScopeState terminate() =>
      _terminate ?? (throw IllegalScopeTransitionError(name, 'terminate'));

  ScopeState compensable() =>
      _compensable ?? (throw IllegalScopeTransitionError(name, 'compensable'));

  @override
  String toString() => 'ScopeState($name)';
}

bool _initialized = false;

void _ensureInitialized() {
  if (_initialized) return;
  _initialized = true;

  _canceling._configure(
    destroy: _failed,
    complete: _canceling,
    terminate: _terminating,
  );
  _completing._configure(
    destroy: _completed,
    cancel: _canceling,
    terminate: _terminating,
  );
  _terminating._configure(
    destroy: _terminated,
  );
  _failing._configure(
    cancel: _canceling,
    complete: _completing,
    destroy: _failed,
    terminate: _terminating,
  );

  _compensableCompleting._configure(
    destroy: _compensableCompleted,
    terminate: _terminating,
    compensable: _compensableCompleting,
  );
  _compensableFailing._configure(
    complete: _compensableCompleting,
    terminate: _terminating,
    destroy: _failed,
  );
  _compensableCompleted._configure(
    cancel: _canceling,
    fail: _compensableFailing,
    destroy: _completed,
    compensable: _compensableCompleted,
  );
  _compensableRunning._configure(
    cancel: _canceling,
    complete: _compensableCompleting,
    compensable: _compensableRunning,
    destroy: _compensableCompleted,
    fail: _compensableFailing,
    terminate: _terminating,
  );

  _running._configure(
    cancel: _canceling,
    complete: _completing,
    compensable: _compensableRunning,
    destroy: _terminated,
    fail: _failing,
    terminate: _terminating,
  );
  _activated._configure(
    start: _running,
    destroy: _terminated,
  );
}

final ScopeState _failed = ScopeState(
  'failed',
  ScopeTraits.destroyed | ScopeTraits.failed,
);

final ScopeState _terminated = ScopeState(
  'terminated',
  ScopeTraits.destroyed | ScopeTraits.terminated | ScopeTraits.completed,
);

final ScopeState _completed = ScopeState(
  'completed',
  ScopeTraits.destroyed | ScopeTraits.completed,
);

final ScopeState _terminating = ScopeState(
  'terminating',
  ScopeTraits.ending | ScopeTraits.terminated | ScopeTraits.completed,
);

final ScopeState _canceling = ScopeState(
  'canceling',
  ScopeTraits.ending | ScopeTraits.failed | ScopeTraits.canceled,
);

final ScopeState _completing = ScopeState(
  'completing',
  ScopeTraits.ending | ScopeTraits.completed,
);

final ScopeState _failing = ScopeState(
  'failing',
  ScopeTraits.ending | ScopeTraits.failed,
);

final ScopeState _compensableCompleted = ScopeState(
  'compensable:completed',
  ScopeTraits.ended | ScopeTraits.completed,
);

final ScopeState _compensableCompleting = ScopeState(
  'compensable:completing',
  ScopeTraits.ending | ScopeTraits.completed,
);

final ScopeState _compensableFailing = ScopeState(
  'compensable:failing',
  ScopeTraits.ending | ScopeTraits.failed,
);

final ScopeState _compensableRunning = ScopeState(
  'compensable:running',
  ScopeTraits.running | ScopeTraits.compensable,
);

final ScopeState _running = ScopeState(
  'running',
  ScopeTraits.running,
);

final ScopeState _activated = ScopeState(
  'activated',
  ScopeTraits.activated,
);

/// Canonical [ScopeState] instances mirroring upstream `ScopeStates`.
abstract final class ScopeStates {
  static ScopeState get activated {
    _ensureInitialized();
    return _activated;
  }

  static ScopeState get running {
    _ensureInitialized();
    return _running;
  }

  static ScopeState get canceling {
    _ensureInitialized();
    return _canceling;
  }

  static ScopeState get completing {
    _ensureInitialized();
    return _completing;
  }

  static ScopeState get completed {
    _ensureInitialized();
    return _completed;
  }

  static ScopeState get failing {
    _ensureInitialized();
    return _failing;
  }

  static ScopeState get failed {
    _ensureInitialized();
    return _failed;
  }

  static ScopeState get terminating {
    _ensureInitialized();
    return _terminating;
  }

  static ScopeState get terminated {
    _ensureInitialized();
    return _terminated;
  }

  static ScopeState get compensableRunning {
    _ensureInitialized();
    return _compensableRunning;
  }

  static ScopeState get compensableCompleting {
    _ensureInitialized();
    return _compensableCompleting;
  }

  static ScopeState get compensableCompleted {
    _ensureInitialized();
    return _compensableCompleted;
  }

  static ScopeState get compensableFailing {
    _ensureInitialized();
    return _compensableFailing;
  }
}
