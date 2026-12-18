import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import 'command_handler.dart';

final class _CommandStackAction {
  _CommandStackAction({required this.command, required this.context, this.id});

  final String command;
  final CommandContext context;
  int? id;
}

/// Transactional, undoable/redoable command execution stack modeled on
/// `diagram-js/lib/command/CommandStack.js`.
final class CommandStack {
  CommandStack(this._eventBus, {this.maxHistoryLength = 500}) {
    _eventBus.onMany(const <String>[
      'diagram.destroy',
      'diagram.clear',
    ], (_) => clear(emit: false));
  }

  final EventBus _eventBus;
  final int maxHistoryLength;

  final Map<String, CommandHandler> _handlerMap = <String, CommandHandler>{};
  final List<_CommandStackAction> _stack = <_CommandStackAction>[];
  int _stackIdx = -1;

  final List<_CommandStackAction> _activeActions = <_CommandStackAction>[];
  final List<DiagramElement> _dirty = <DiagramElement>[];
  final List<_CommandStackAction> _txActions = <_CommandStackAction>[];
  String? _trigger;
  bool _atomic = false;
  int? _transactionId;
  int _uid = 1;

  /// Optional observer invoked after each atomic user transaction commits,
  /// enabling optional collaboration adapters to capture durable operations
  /// without adding collaboration dependencies to `coim_diagram_core`.
  void Function(
    int transactionId,
    List<Map<String, Object?>> actions,
    List<DiagramElement> dirtyElements,
    String trigger,
  )?
  onTransactionCommitted;

  void register(String command, CommandHandler handler) {
    if (command.isEmpty) {
      throw ArgumentError.value(command, 'command', 'must be non-empty');
    }
    if (_handlerMap.containsKey(command)) {
      throw StateError('Overriding handler for command <$command>.');
    }
    _handlerMap[command] = handler;
  }

  void registerOrReplace(String command, CommandHandler handler) {
    if (command.isEmpty) {
      throw ArgumentError.value(command, 'command', 'must be non-empty');
    }
    _handlerMap[command] = handler;
  }

  bool hasHandler(String command) => _handlerMap.containsKey(command);

  /// Executes [command] with [context], grouping nested child commands into one
  /// undoable atomic action group.
  void execute(String command, [CommandContext? context]) {
    if (command.isEmpty) {
      throw ArgumentError.value(command, 'command', 'required');
    }
    final isRootExecute = _activeActions.isEmpty && _transactionId == null;
    final savedIdx = isRootExecute ? _stackIdx : null;
    final savedRedo = isRootExecute && _stackIdx + 1 < _stack.length
        ? List<_CommandStackAction>.of(_stack.sublist(_stackIdx + 1))
        : const <_CommandStackAction>[];

    _trigger ??= 'execute';
    final action = _CommandStackAction(
      command: command,
      context: context ?? <String, Object?>{},
      id: _transactionId,
    );
    _pushAction(action);
    final txId = action.id;
    var failed = false;
    try {
      _internalExecute(action, redo: false);
    } catch (_) {
      failed = true;
      if (isRootExecute && txId != null) {
        _rollbackGroup(txId, savedIdx!, savedRedo);
      }
      rethrow;
    } finally {
      if (failed) {
        if (_activeActions.isNotEmpty) {
          _activeActions.removeLast();
        }
        if (isRootExecute) {
          _dirty.clear();
          _trigger = null;
        }
      } else {
        _popAction();
      }
    }
  }

  /// Runs [body] inside a single atomic transaction grouped under one undo
  /// entry. If [body] throws, every command executed inside the transaction is
  /// automatically reverted before rethrowing.
  T runTransaction<T>(T Function() body) {
    if (_transactionId != null) {
      return body();
    }
    final txId = _createId();
    _transactionId = txId;
    _trigger ??= 'execute';
    final startIdx = _stackIdx;
    final savedRedo = _stackIdx + 1 < _stack.length
        ? List<_CommandStackAction>.of(_stack.sublist(_stackIdx + 1))
        : const <_CommandStackAction>[];
    try {
      final result = body();
      _transactionId = null;
      _enforceMaxHistory();
      if (_activeActions.isEmpty) {
        _flushIfIdle();
      }
      return result;
    } catch (_) {
      _transactionId = null;
      _activeActions.clear();
      _rollbackGroup(txId, startIdx, savedRedo);
      rethrow;
    }
  }

  /// Evaluates the raw rule/handler result for [command] with [context].
  Object? canExecuteResult(String command, [CommandContext? context]) {
    final ctx = context ?? <String, Object?>{};
    final action = _CommandStackAction(command: command, context: ctx);
    final handler = _handlerMap[command];
    var result = _fire(command, 'canExecute', <String, Object?>{
      'command': command,
      'context': ctx,
      'action': action,
    });
    if (result == null && handler != null) {
      result = handler.canExecute(ctx);
    }
    return result;
  }

  /// Checks whether [command] is allowed to execute with [context].
  bool canExecute(String command, [CommandContext? context]) {
    final result = canExecuteResult(command, context);
    if (result == false) return false;
    if (result != null) return true;
    return _handlerMap.containsKey(command);
  }

  void undo() {
    var action = _getUndoAction();
    if (action == null) return;
    _trigger = 'undo';
    _pushAction(action);
    var failed = false;
    try {
      while (action != null) {
        _internalUndo(action);
        final next = _getUndoAction();
        if (next == null || next.id != action.id) break;
        action = next;
      }
    } catch (_) {
      failed = true;
      rethrow;
    } finally {
      if (failed) {
        _activeActions.clear();
        _dirty.clear();
        _trigger = null;
      } else {
        _popAction();
      }
    }
  }

  void redo() {
    var action = _getRedoAction();
    if (action == null) return;
    _trigger = 'redo';
    _pushAction(action);
    var failed = false;
    try {
      while (action != null) {
        _internalExecute(action, redo: true);
        final next = _getRedoAction();
        if (next == null || next.id != action.id) break;
        action = next;
      }
    } catch (_) {
      failed = true;
      rethrow;
    } finally {
      if (failed) {
        _activeActions.clear();
        _dirty.clear();
        _trigger = null;
      } else {
        _popAction();
      }
    }
  }

  bool get canUndo => _getUndoAction() != null;
  bool get canRedo => _getRedoAction() != null;
  int get stackLength => _stack.length;
  int get stackIndex => _stackIdx;

  void clear({bool emit = true}) {
    _stack.clear();
    _stackIdx = -1;
    _dirty.clear();
    _txActions.clear();
    _activeActions.clear();
    _trigger = null;
    _transactionId = null;
    _atomic = false;
    if (emit) {
      _fire('changed', null, <String, Object?>{'trigger': 'clear'});
    }
  }

  _CommandStackAction? _getUndoAction() =>
      _stackIdx >= 0 && _stackIdx < _stack.length ? _stack[_stackIdx] : null;

  _CommandStackAction? _getRedoAction() =>
      _stackIdx + 1 >= 0 && _stackIdx + 1 < _stack.length
      ? _stack[_stackIdx + 1]
      : null;

  int _createId() => _uid++;

  void _atomicDo(void Function() fn) {
    _atomic = true;
    try {
      fn();
    } finally {
      _atomic = false;
    }
  }

  void _internalExecute(_CommandStackAction action, {required bool redo}) {
    final command = action.command;
    final context = action.context;
    final handler = _handlerMap[command];
    if (handler == null) {
      throw StateError('No command handler registered for <$command>.');
    }

    _pushAction(action);
    var failed = false;
    try {
      if (!redo) {
        _fire(command, 'preExecute', <String, Object?>{
          'command': command,
          'context': context,
        });
        handler.preExecute(context);
        _fire(command, 'preExecuted', <String, Object?>{
          'command': command,
          'context': context,
        });
      }

      _atomicDo(() {
        _fire(command, 'execute', <String, Object?>{
          'command': command,
          'context': context,
        });
        _markDirty(handler.execute(context));
        _executedAction(action, redo: redo);
        _fire(command, 'executed', <String, Object?>{
          'command': command,
          'context': context,
        });
      });

      if (!redo) {
        _fire(command, 'postExecute', <String, Object?>{
          'command': command,
          'context': context,
        });
        handler.postExecute(context);
        _fire(command, 'postExecuted', <String, Object?>{
          'command': command,
          'context': context,
        });
      }
    } catch (_) {
      failed = true;
      rethrow;
    } finally {
      if (failed) {
        if (_activeActions.isNotEmpty) {
          _activeActions.removeLast();
        }
      } else {
        _popAction();
      }
    }
  }

  void _rollbackGroup(
    int txId,
    int savedIdx,
    List<_CommandStackAction> savedRedo,
  ) {
    var revertedAny = false;
    while (_stackIdx >= 0 && _stack[_stackIdx].id == txId) {
      _internalUndo(_stack[_stackIdx]);
      revertedAny = true;
    }
    final cutIdx = _stackIdx + 1;
    if (cutIdx < _stack.length) {
      _stack.removeRange(cutIdx, _stack.length);
    }
    if (savedRedo.isNotEmpty) {
      _stack.addAll(savedRedo);
    }
    if (_stackIdx > savedIdx) {
      _stackIdx = savedIdx;
    }
    if (revertedAny) {
      _flushIfIdle();
    } else {
      _dirty.clear();
      _trigger = null;
    }
  }

  void _internalUndo(_CommandStackAction action) {
    final command = action.command;
    final context = action.context;
    final handler = _handlerMap[command];
    if (handler == null) {
      throw StateError('No command handler registered for <$command>.');
    }

    _atomicDo(() {
      _fire(command, 'revert', <String, Object?>{
        'command': command,
        'context': context,
      });
      _markDirty(handler.revert(context));
      _stackIdx--;
      _fire(command, 'reverted', <String, Object?>{
        'command': command,
        'context': context,
      });
    });
  }

  void _pushAction(_CommandStackAction action) {
    if (_atomic) {
      throw StateError(
        'Illegal CommandStack invocation in <execute> or <revert> phase '
        '(action: ${action.command}).',
      );
    }
    final baseId = _activeActions.isNotEmpty ? _activeActions.first.id : null;
    action.id ??= _transactionId ?? baseId ?? _createId();
    _activeActions.add(action);
  }

  void _popAction() {
    if (_activeActions.isNotEmpty) {
      _activeActions.removeLast();
    }
    if (_activeActions.isEmpty && _transactionId == null) {
      _flushIfIdle();
    }
  }

  void _flushIfIdle() {
    final uniqueDirty = <String, DiagramElement>{};
    for (final el in _dirty.reversed) {
      uniqueDirty.putIfAbsent(el.id, () => el);
    }
    final dirtyList = uniqueDirty.values.toList(growable: false);
    _dirty.clear();

    final trigger = _trigger;
    _trigger = null;

    final committedActions = List<_CommandStackAction>.of(_txActions);
    _txActions.clear();

    _eventBus.fire('elements.changed', <String, Object?>{
      'elements': dirtyList,
    });
    _fire('changed', null, <String, Object?>{'trigger': trigger});

    if (committedActions.isNotEmpty) {
      final txId = committedActions.first.id ?? 0;
      final serializedActions = committedActions
          .map(
            (a) => <String, Object?>{
              'command': a.command,
              'context': Map<String, Object?>.of(a.context),
            },
          )
          .toList(growable: false);
      final effectiveTrigger = trigger ?? 'execute';
      _eventBus.fire('commandStack.transaction.committed', <String, Object?>{
        'transactionId': txId,
        'actions': serializedActions,
        'dirtyElements': dirtyList,
        'trigger': effectiveTrigger,
      });
      onTransactionCommitted?.call(
        txId,
        serializedActions,
        dirtyList,
        effectiveTrigger,
      );
    }
  }

  void _markDirty(List<DiagramElement> elements) {
    if (elements.isEmpty) return;
    _dirty.addAll(elements);
  }

  void _executedAction(_CommandStackAction action, {required bool redo}) {
    _stackIdx++;
    if (!redo) {
      if (_stackIdx < _stack.length) {
        _stack.removeRange(_stackIdx, _stack.length);
      }
      _stack.add(action);
      _txActions.add(action);
      _enforceMaxHistory();
    } else {
      _txActions.add(action);
    }
  }

  void _enforceMaxHistory() {
    if (_transactionId != null || maxHistoryLength <= 0) return;
    var groupCount = 0;
    int? prevId;
    for (final a in _stack) {
      if (a.id != prevId) {
        groupCount++;
        prevId = a.id;
      }
    }
    // Trim oldest complete action ID groups without splitting an atomic group.
    while (groupCount > maxHistoryLength && _stack.isNotEmpty) {
      final oldestId = _stack.first.id;
      var removeCount = 0;
      while (removeCount < _stack.length &&
          _stack[removeCount].id == oldestId) {
        removeCount++;
      }
      if (removeCount >= _stack.length) break;
      _stack.removeRange(0, removeCount);
      _stackIdx -= removeCount;
      groupCount--;
    }
  }

  Object? _fire(
    String command,
    String? qualifier,
    Map<String, Object?> payload,
  ) {
    final names = qualifier != null
        ? <String>['$command.$qualifier', qualifier]
        : <String>[command];
    final event = _eventBus.createEvent('commandStack.${names.first}', payload);
    for (final name in names) {
      event.type = 'commandStack.$name';
      _eventBus.fire(event);
      if (event.cancelBubble ||
          event.defaultPrevented ||
          event.returnValue != null) {
        break;
      }
    }
    if (event.defaultPrevented) {
      return false;
    }
    return event.returnValue;
  }
}
