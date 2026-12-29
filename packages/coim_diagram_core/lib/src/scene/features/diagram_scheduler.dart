import 'dart:async';

import '../core/event_bus.dart';

/// Diagram-scoped asynchronous task scheduler with task deduplication by ID and
/// automatic cancellation on `diagram.destroy` / `diagram.clear` (native Dart
/// replacement for `diagram-js/lib/features/scheduler/Scheduler.js`).
class DiagramScheduler {
  DiagramScheduler(EventBus eventBus) {
    eventBus.onMany(const <String>[
      'diagram.destroy',
      'diagram.clear',
    ], (_) => cancelAll());
  }

  final Map<String, Timer> _timersById = <String, Timer>{};
  final Set<Timer> _anonymousTimers = <Timer>{};

  int get pendingCount => _timersById.length + _anonymousTimers.length;

  /// Schedules [task] to execute after [delay]. When [id] is provided, any
  /// previously scheduled pending task with the same [id] is cancelled first.
  Future<T> schedule<T>(
    FutureOr<T> Function() task, {
    String? id,
    Duration delay = Duration.zero,
  }) {
    if (id != null) {
      _timersById.remove(id)?.cancel();
    }

    final completer = Completer<T>();
    late final Timer timer;
    timer = Timer(delay, () {
      if (id != null) {
        if (identical(_timersById[id], timer)) {
          _timersById.remove(id);
        }
      } else {
        _anonymousTimers.remove(timer);
      }

      if (completer.isCompleted) return;
      try {
        final result = task();
        if (result is Future<T>) {
          result.then(
            (val) {
              if (!completer.isCompleted) completer.complete(val);
            },
            onError: (Object err, StackTrace st) {
              if (!completer.isCompleted) completer.completeError(err, st);
            },
          );
        } else {
          completer.complete(result);
        }
      } catch (err, st) {
        if (!completer.isCompleted) completer.completeError(err, st);
      }
    });

    if (id != null) {
      _timersById[id] = timer;
    } else {
      _anonymousTimers.add(timer);
    }

    return completer.future;
  }

  /// Cancels any pending task scheduled under [id].
  bool cancel(String id) {
    final timer = _timersById.remove(id);
    if (timer == null) return false;
    timer.cancel();
    return true;
  }

  /// Cancels all pending scheduled tasks.
  void cancelAll() {
    for (final timer in _timersById.values) {
      timer.cancel();
    }
    _timersById.clear();
    for (final timer in _anonymousTimers) {
      timer.cancel();
    }
    _anonymousTimers.clear();
  }
}
