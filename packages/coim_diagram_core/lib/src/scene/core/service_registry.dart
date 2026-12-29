/// Lightweight, strongly typed service container enabling clean extension
/// registration across the generic engine, diagram domains, and user modules.
final class DiagramServices {
  final Map<Type, Object> _byType = <Type, Object>{};
  final Map<String, Object> _byName = <String, Object>{};

  /// Registers a singleton service [instance] by its static type [T] and
  /// optional string [name].
  void register<T extends Object>(T instance, {String? name}) {
    _byType[T] = instance;
    if (name != null) {
      _byName[name] = instance;
    }
  }

  /// Registers a named service without overriding an existing type slot unless
  /// specified.
  void registerNamed(String name, Object instance) {
    _byName[name] = instance;
  }

  /// Retrieves service of type [T] (throws [StateError] if absent).
  T get<T extends Object>() {
    final instance = _byType[T];
    if (instance == null) {
      throw StateError('Service of type $T is not registered.');
    }
    return instance as T;
  }

  /// Retrieves service of type [T], or `null` if not registered.
  T? tryGet<T extends Object>() => _byType[T] as T?;

  /// Retrieves a service by [name], or `null` if not registered.
  T? tryGetByName<T extends Object>(String name) => _byName[name] as T?;

  bool has<T extends Object>() => _byType.containsKey(T);
}

/// Extension module contract for registering and wiring diagram services.
abstract interface class DiagramModule {
  /// Registers provided services into [services].
  void register(DiagramServices services);

  /// Wires event listeners, rules, or command handlers after registration.
  void initialize(DiagramServices services) {}
}
