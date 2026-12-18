import 'package:diagram_core/diagram_core.dart';

import '../headless_bpmn_modeler.dart' show BpmnModdleProfile;
import '../util/model_util.dart';
import 'element_template.dart';
import 'element_template_loader.dart';

/// Extensibility contract allowing third-party apps to supply Element Templates.
abstract class ElementTemplateProvider {
  const ElementTemplateProvider();

  List<ElementTemplate> getTemplates();
}

/// Manages registered Camunda 7 and Camunda 8 / Zeebe JSON Element Templates
/// with version indexing, upgrade lookup, and element applicability matching.
final class ElementTemplateRegistry {
  final Map<String, Map<int, ElementTemplate>> _byId =
      <String, Map<int, ElementTemplate>>{};
  final List<ElementTemplateProvider> _providers =
      <ElementTemplateProvider>[];

  /// Registers a single validated [ElementTemplate].
  void register(ElementTemplate template) {
    final versions = _byId.putIfAbsent(
      template.id,
      () => <int, ElementTemplate>{},
    );
    versions[template.version ?? -1] = template;
  }

  /// Registers multiple [templates].
  void registerAll(Iterable<ElementTemplate> templates) {
    for (final t in templates) {
      register(t);
    }
  }

  /// Parses [jsonSource] offline via [ElementTemplateLoader] and registers all
  /// valid templates.
  ElementTemplateLoadResult registerJson(
    String jsonSource, {
    ElementTemplateDialect? defaultDialect,
  }) {
    final res = ElementTemplateLoader.parseJson(
      jsonSource,
      defaultDialect: defaultDialect,
    );
    registerAll(res.templates);
    return res;
  }

  /// Registers a custom [ElementTemplateProvider] and loads its templates.
  void registerProvider(ElementTemplateProvider provider) {
    if (!_providers.contains(provider)) {
      _providers.add(provider);
    }
    registerAll(provider.getTemplates());
  }

  /// Unregisters [provider] and rebuilds provider-supplied templates while
  /// preserving manually registered templates.
  void unregisterProvider(ElementTemplateProvider provider) {
    _providers.remove(provider);
  }

  /// Clears all directly registered templates and re-reads active providers.
  void clear({bool keepProviders = false}) {
    _byId.clear();
    if (!keepProviders) {
      _providers.clear();
    } else {
      for (final p in _providers) {
        registerAll(p.getTemplates());
      }
    }
  }

  /// Returns every registered version of every template.
  List<ElementTemplate> get allVersions {
    final out = <ElementTemplate>[];
    for (final map in _byId.values) {
      out.addAll(map.values);
    }
    return List<ElementTemplate>.unmodifiable(out);
  }

  /// Returns the highest-version template per template `id`.
  List<ElementTemplate> get latestTemplates {
    final out = <ElementTemplate>[];
    for (final id in _byId.keys) {
      final latest = getLatest(id);
      if (latest != null) out.add(latest);
    }
    return out;
  }

  /// Looks up a template by [id] and optional [version] (defaults to latest).
  ElementTemplate? getById(String id, {int? version}) {
    final map = _byId[id];
    if (map == null || map.isEmpty) return null;
    if (version != null) {
      return map[version];
    }
    if (map.containsKey(-1) && map.length == 1) {
      return map[-1];
    }
    return getLatest(id);
  }

  /// Returns all registered versions for [id] sorted descending by version.
  List<ElementTemplate> getVersions(String id) {
    final map = _byId[id];
    if (map == null || map.isEmpty) return const <ElementTemplate>[];
    final list = map.values.toList()
      ..sort((a, b) => (b.version ?? -1).compareTo(a.version ?? -1));
    return list;
  }

  /// Returns the latest version registered for [id], or `null`.
  ElementTemplate? getLatest(String id) {
    final versions = getVersions(id);
    return versions.isEmpty ? null : versions.first;
  }

  /// Reads the applied template ID (`zeebe:modelerTemplate` or
  /// `camunda:modelerTemplate`) on [element] or `ModdleElement`.
  static String? readAppliedTemplateId(Object? element) {
    final bo = getBusinessObject(element);
    if (bo == null) return null;
    final zeebeId = bo.get('zeebe:modelerTemplate');
    if (zeebeId is String && zeebeId.isNotEmpty) return zeebeId;
    final camId = bo.get('camunda:modelerTemplate');
    if (camId is String && camId.isNotEmpty) return camId;
    return null;
  }

  /// Reads the applied template version (`zeebe:modelerTemplateVersion` or
  /// `camunda:modelerTemplateVersion`) on [element] or `ModdleElement`.
  static int? readAppliedTemplateVersion(Object? element) {
    final bo = getBusinessObject(element);
    if (bo == null) return null;
    final raw = bo.get('zeebe:modelerTemplateVersion') ??
        bo.get('camunda:modelerTemplateVersion');
    if (raw is int) return raw;
    if (raw is String) return int.tryParse(raw.trim());
    return null;
  }

  /// Resolves the registered [ElementTemplate] currently applied to [element].
  ElementTemplate? resolveForElement(Object? element) {
    final id = readAppliedTemplateId(element);
    if (id == null) return null;
    final version = readAppliedTemplateVersion(element);
    return getById(id, version: version) ?? getLatest(id);
  }

  /// Returns a newer registered version for [element]'s applied template if
  /// available, or `null`.
  ElementTemplate? getUpgradeFor(Object? element) {
    final id = readAppliedTemplateId(element);
    if (id == null) return null;
    final latest = getLatest(id);
    if (latest == null || latest.version == null) return null;
    final currentVersion = readAppliedTemplateVersion(element);
    if (currentVersion == null || latest.version! > currentVersion) {
      return latest;
    }
    return null;
  }

  /// Finds latest-version templates applicable to [element], optionally filtered
  /// by [profile].
  List<ElementTemplate> findApplicable(
    DiagramElement element, {
    BpmnModdleProfile? profile,
    bool includeDeprecated = false,
  }) {
    final bo = getBusinessObject(element);
    if (bo == null) return const <ElementTemplate>[];

    final out = <ElementTemplate>[];
    for (final t in latestTemplates) {
      if (!includeDeprecated && t.deprecated != null) continue;
      if (profile != null && !t.isCompatibleWithProfile(profile)) continue;
      if (t.appliesToElement(bo)) {
        out.add(t);
      }
    }
    out.sort((a, b) {
      final catCmp = (a.category?.name ?? '').compareTo(b.category?.name ?? '');
      if (catCmp != 0) return catCmp;
      return a.name.compareTo(b.name);
    });
    return out;
  }
}
