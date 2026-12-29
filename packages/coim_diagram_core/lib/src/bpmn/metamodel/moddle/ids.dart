import 'dart:math';

/// Unique ID generator and claim registry compatible with `bpmn-io/ids`.
final class IdGenerator {
  IdGenerator({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  final Map<String, Object?> _claimed = <String, Object?>{};

  static const String _alphabet = '0123456789abcdefghijklmnopqrstuvwxyz';

  /// Generates a fresh unclaimed random ID string.
  String next([Object? element]) {
    String id;
    do {
      id = _generateToken(7);
    } while (_claimed.containsKey(id));
    _claimed[id] = element ?? true;
    return id;
  }

  /// Generates a fresh unclaimed ID prefixed with [prefix] (e.g. `'Task_'`).
  String nextPrefixed(String prefix, [Object? element]) {
    String id;
    do {
      id = '$prefix${_generateToken(7)}';
    } while (_claimed.containsKey(id));
    _claimed[id] = element ?? true;
    return id;
  }

  /// Claims an existing [id] for [element].
  void claim(String id, [Object? element]) {
    _claimed[id] = element ?? true;
  }

  /// Returns `true` if [id] is currently claimed.
  bool assigned(String id) => _claimed.containsKey(id);

  /// Returns the element associated with [id], if claimed with an element.
  Object? operator [](String id) => _claimed[id];

  /// Releases a claimed [id].
  void unclaim(String id) {
    _claimed.remove(id);
  }

  /// Clears all claimed IDs.
  void clear() {
    _claimed.clear();
  }

  String _generateToken(int length) {
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      buffer.write(_alphabet[_random.nextInt(_alphabet.length)]);
    }
    return buffer.toString();
  }
}
