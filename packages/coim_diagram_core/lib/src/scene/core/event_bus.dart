/// Event object passed to [EventBus] listeners, matching `diagram-js`
/// `Event` semantics.
final class DiagramEvent {
  DiagramEvent(this.type, [Map<String, Object?>? payload])
    : data = payload ?? <String, Object?>{};

  String type;
  final Map<String, Object?> data;

  bool cancelBubble = false;
  bool defaultPrevented = false;
  Object? returnValue;

  Object? operator [](String key) => data[key];
  void operator []=(String key, Object? value) => data[key] = value;

  void stopPropagation() {
    cancelBubble = true;
  }

  void preventDefault() {
    defaultPrevented = true;
  }
}

/// Callback registered on [EventBus]. Returning `false` stops propagation and
/// prevents the default action; returning any other non-null value stops
/// propagation and sets [DiagramEvent.returnValue].
typedef DiagramEventCallback = Object? Function(DiagramEvent event);

final class _ListenerEntry {
  _ListenerEntry({
    required this.priority,
    required this.callback,
    this.originalCallback,
  });

  final int priority;
  final DiagramEventCallback callback;
  final DiagramEventCallback? originalCallback;
  bool removed = false;
}

/// Priority-ordered publish/subscribe event bus modeled on `diagram-js`
/// `EventBus`.
final class EventBus {
  EventBus() {
    on('diagram.destroy', (_) => _destroy(), priority: 1);
  }

  static const int defaultPriority = 1000;

  final Map<String, List<_ListenerEntry>> _listeners =
      <String, List<_ListenerEntry>>{};

  /// Registers [callback] for [event] at [priority] (higher runs first).
  /// Returns a cancellation closure.
  void Function() on(
    String event,
    DiagramEventCallback callback, {
    int priority = defaultPriority,
  }) {
    final entry = _ListenerEntry(priority: priority, callback: callback);
    final list = _listeners.putIfAbsent(event, () => <_ListenerEntry>[]);
    var insertIdx = list.length;
    for (var i = 0; i < list.length; i++) {
      if (list[i].priority < priority) {
        insertIdx = i;
        break;
      }
    }
    list.insert(insertIdx, entry);
    return () => off(event, callback);
  }

  /// Registers [callback] for every event name in [events].
  void Function() onMany(
    Iterable<String> events,
    DiagramEventCallback callback, {
    int priority = defaultPriority,
  }) {
    final eventList = events.toList(growable: false);
    for (final e in eventList) {
      on(e, callback, priority: priority);
    }
    return () {
      for (final e in eventList) {
        off(e, callback);
      }
    };
  }

  /// Registers a one-shot listener for [event].
  void Function() once(
    String event,
    DiagramEventCallback callback, {
    int priority = defaultPriority,
  }) {
    late final DiagramEventCallback wrapped;
    wrapped = (DiagramEvent e) {
      off(event, wrapped);
      return callback(e);
    };
    final entry = _ListenerEntry(
      priority: priority,
      callback: wrapped,
      originalCallback: callback,
    );
    final list = _listeners.putIfAbsent(event, () => <_ListenerEntry>[]);
    var insertIdx = list.length;
    for (var i = 0; i < list.length; i++) {
      if (list[i].priority < priority) {
        insertIdx = i;
        break;
      }
    }
    list.insert(insertIdx, entry);
    return () => off(event, wrapped);
  }

  /// Unregisters [callback] from [event], or all listeners for [event] when
  /// [callback] is omitted.
  void off(String event, [DiagramEventCallback? callback]) {
    final list = _listeners[event];
    if (list == null) return;
    if (callback == null) {
      for (final entry in list) {
        entry.removed = true;
      }
      _listeners.remove(event);
      return;
    }
    list.removeWhere((entry) {
      final matches =
          identical(entry.callback, callback) ||
          identical(entry.originalCallback, callback);
      if (matches) {
        entry.removed = true;
      }
      return matches;
    });
    if (list.isEmpty) {
      _listeners.remove(event);
    }
  }

  /// Creates a [DiagramEvent] without immediately dispatching it.
  DiagramEvent createEvent(String type, [Map<String, Object?>? data]) =>
      DiagramEvent(type, data);

  /// Fires [typeOrEvent] with optional [data] payload and returns the listener
  /// result (`false` if default was prevented).
  Object? fire(Object typeOrEvent, [Map<String, Object?>? data]) {
    final event = typeOrEvent is DiagramEvent
        ? typeOrEvent
        : DiagramEvent(typeOrEvent as String, data);

    final list = _listeners[event.type];
    if (list == null || list.isEmpty) {
      return event.defaultPrevented ? false : event.returnValue;
    }

    // Iterate over a snapshot while respecting mid-dispatch removals via tombstone flag.
    final snapshot = List<_ListenerEntry>.of(list);
    for (final entry in snapshot) {
      if (event.cancelBubble) break;
      if (entry.removed) continue;
      final res = entry.callback(event);
      if (res == false) {
        event.returnValue = false;
        event.defaultPrevented = true;
        event.cancelBubble = true;
        break;
      }
      if (res != null) {
        event.returnValue = res;
        event.cancelBubble = true;
        break;
      }
    }

    if (event.defaultPrevented) {
      return false;
    }
    return event.returnValue;
  }

  /// Dispatches an `'error'` event on the bus, returning `true` if any listener
  /// handled and prevented default error propagation.
  bool handleError(Object error, [StackTrace? stackTrace]) {
    final res = fire('error', <String, Object?>{
      'error': error,
      'stackTrace': stackTrace,
    });
    return res == false;
  }

  void _destroy() {
    for (final list in _listeners.values) {
      for (final entry in list) {
        entry.removed = true;
      }
    }
    _listeners.clear();
  }
}
