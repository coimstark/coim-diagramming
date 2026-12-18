import 'descriptor.dart';
import 'ids.dart';
import 'moddle_element.dart';
import 'ns.dart';
import 'registry.dart';

/// Factory signature used to instantiate typed [ModdleElement] subclasses.
typedef ModdleElementFactory = ModdleElement Function(
  Moddle model,
  EffectiveTypeDescriptor descriptor,
  Map<String, Object?>? attrs,
);

/// Core Moddle runtime managing metamodel packages, effective type descriptors,
/// typed element instantiation, and generic extension elements.
class Moddle {
  Moddle(
    Iterable<ModdlePackageDescriptor> packages, {
    Map<String, ModdleElementFactory>? factories,
    Map<String, String>? nsMap,
    IdGenerator? ids,
  })  : _registry = ModdleRegistry(packages),
        nsMap = Map<String, String>.from(nsMap ?? const <String, String>{}),
        ids = ids ?? IdGenerator() {
    if (factories != null) {
      _factories.addAll(factories);
    }
  }

  final ModdleRegistry _registry;
  final Map<String, ModdleElementFactory> _factories =
      <String, ModdleElementFactory>{};

  /// Optional custom `uri -> prefix` overrides matching JS `moddle` config.
  final Map<String, String> nsMap;

  /// Associated ID generator / claim registry.
  final IdGenerator ids;

  /// Registers a custom [ModdlePackageDescriptor] at runtime (for dynamic
  /// vendor extensions).
  void registerPackage(ModdlePackageDescriptor pkg) {
    _registry.registerPackage(pkg);
  }

  /// Registers a typed Dart factory for [typeName] (e.g. `'custom:Widget'`).
  void registerFactory(String typeName, ModdleElementFactory factory) {
    _factories[typeName] = factory;
  }

  /// Creates an instance of [typeName] with optional initial [attrs].
  T create<T extends ModdleElement>(
    String typeName, [
    Map<String, Object?>? attrs,
  ]) {
    final descriptor = getTypeDescriptor(typeName);
    final factory = _factories[descriptor.name];
    final element = factory != null
        ? factory(this, descriptor, attrs)
        : ModdleElement(
            moddleModel: this,
            moddleDescriptor: descriptor,
            initialValues: attrs,
          );
    return element as T;
  }

  /// Creates a generic extension element outside the registered metamodel.
  ModdleAnyElement createAny(
    String name,
    String? namespaceUri, [
    Map<String, Object?>? properties,
  ]) {
    return ModdleAnyElement(
      moddleModel: this,
      name: name,
      namespaceUri: namespaceUri,
      properties: properties,
    );
  }

  /// Returns the [EffectiveTypeDescriptor] for [typeName].
  EffectiveTypeDescriptor getTypeDescriptor(String typeName) {
    return _registry.getEffectiveDescriptor(typeName);
  }

  /// Returns whether [typeName] is registered in the metamodel.
  bool hasTypeDescriptor(String typeName) {
    return _registry.getRegisteredType(parseNameNs(typeName).name) != null;
  }

  /// Looks up a registered package by URI or prefix.
  ModdlePackageDescriptor? getPackage(String uriOrPrefix) =>
      _registry.getPackage(uriOrPrefix);

  /// Returns all registered packages.
  List<ModdlePackageDescriptor> getPackages() => _registry.packages;

  /// Returns `true` if [element] is an instance of [typeName].
  bool hasType(ModdleElement element, String typeName) =>
      element.instanceOf(typeName);
}
