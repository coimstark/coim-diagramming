import 'dart:convert';

import 'element_template.dart';

/// Offline JSON loader and schema validator for Camunda 7 and Camunda 8 / Zeebe
/// Element Templates.
abstract final class ElementTemplateLoader {
  static const Set<String> _supportedBindingTypes = <String>{
    'property',
    'bpmn:Message#property',
    'bpmn:Message#zeebe:subscription#property',
    'camunda:property',
    'camunda:inputParameter',
    'camunda:outputParameter',
    'camunda:in',
    'camunda:in:businessKey',
    'camunda:out',
    'camunda:executionListener',
    'camunda:field',
    'camunda:errorEventDefinition',
    'zeebe:taskDefinition',
    'zeebe:taskDefinition:type',
    'zeebe:input',
    'zeebe:output',
    'zeebe:taskHeader',
    'zeebe:property',
    'zeebe:calledDecision',
    'zeebe:calledElement',
    'zeebe:formDefinition',
    'zeebe:script',
    'zeebe:userTask',
    'zeebe:assignmentDefinition',
    'zeebe:taskSchedule',
    'zeebe:priorityDefinition',
    'zeebe:adHoc',
  };

  /// Parses either a JSON array or a single JSON object into validated
  /// [ElementTemplate] definitions.
  static ElementTemplateLoadResult parseJson(
    String jsonSource, {
    ElementTemplateDialect? defaultDialect,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(jsonSource);
    } on FormatException catch (e) {
      return ElementTemplateLoadResult(
        templates: const <ElementTemplate>[],
        issues: <ElementTemplateValidationIssue>[
          ElementTemplateValidationIssue(
            path: r'$',
            message: 'Invalid JSON: ${e.message}',
          ),
        ],
      );
    }

    if (decoded is List) {
      return parseList(decoded, defaultDialect: defaultDialect);
    }
    if (decoded is Map) {
      return parseList(<Object?>[decoded], defaultDialect: defaultDialect);
    }

    return const ElementTemplateLoadResult(
      templates: <ElementTemplate>[],
      issues: <ElementTemplateValidationIssue>[
        ElementTemplateValidationIssue(
          path: r'$',
          message: 'Expected a template JSON object or array of templates.',
        ),
      ],
    );
  }

  /// Parses a decoded JSON list of raw template maps.
  static ElementTemplateLoadResult parseList(
    List<Object?> rawTemplates, {
    ElementTemplateDialect? defaultDialect,
  }) {
    final templates = <ElementTemplate>[];
    final issues = <ElementTemplateValidationIssue>[];

    for (var i = 0; i < rawTemplates.length; i++) {
      final raw = rawTemplates[i];
      final path = '[$i]';
      if (raw is! Map) {
        issues.add(
          ElementTemplateValidationIssue(
            path: path,
            message: 'Template entry must be a JSON object.',
          ),
        );
        continue;
      }
      final res = parseOne(
        raw.cast<String, Object?>(),
        pathPrefix: path,
        defaultDialect: defaultDialect,
      );
      templates.addAll(res.templates);
      issues.addAll(res.issues);
    }

    return ElementTemplateLoadResult(templates: templates, issues: issues);
  }

  /// Parses and validates a single decoded template JSON object.
  static ElementTemplateLoadResult parseOne(
    Map<String, Object?> map, {
    String pathPrefix = r'$',
    ElementTemplateDialect? defaultDialect,
  }) {
    final issues = <ElementTemplateValidationIssue>[];

    void error(String relPath, String msg) {
      issues.add(
        ElementTemplateValidationIssue(
          path: '$pathPrefix.$relPath',
          message: msg,
        ),
      );
    }

    void warn(String relPath, String msg) {
      issues.add(
        ElementTemplateValidationIssue(
          path: '$pathPrefix.$relPath',
          message: msg,
          severity: 'warning',
        ),
      );
    }

    final id = (map['id'] as String?)?.trim() ?? '';
    if (id.isEmpty) {
      error('id', 'Template "id" must be a non-empty string.');
    }

    final name = (map['name'] as String?)?.trim() ?? '';
    if (name.isEmpty) {
      error('name', 'Template "name" must be a non-empty string.');
    }

    int? version;
    if (map.containsKey('version') && map['version'] != null) {
      final rawVer = map['version'];
      if (rawVer is int) {
        version = rawVer;
      } else {
        error('version', 'Template "version" must be an integer.');
      }
    }

    final rawAppliesTo = map['appliesTo'];
    final appliesTo = <String>[];
    if (rawAppliesTo is! List || rawAppliesTo.isEmpty) {
      error(
        'appliesTo',
        'Template "appliesTo" must be a non-empty array of BPMN types.',
      );
    } else {
      for (final item in rawAppliesTo) {
        if (item is String && item.trim().isNotEmpty) {
          appliesTo.add(item.trim());
        } else {
          error(
            'appliesTo',
            'Every entry in "appliesTo" must be a non-empty string.',
          );
        }
      }
    }

    ElementTemplateElementType? elementType;
    if (map.containsKey('elementType') && map['elementType'] != null) {
      final rawEt = map['elementType'];
      if (rawEt is! Map) {
        error('elementType', '"elementType" must be an object with "value".');
      } else {
        final etValue = (rawEt['value'] as String?)?.trim() ?? '';
        if (etValue.isEmpty || !etValue.contains(':')) {
          error(
            'elementType.value',
            '"elementType.value" must be a qualified BPMN type (e.g. "bpmn:ServiceTask").',
          );
        } else {
          elementType = ElementTemplateElementType(
            value: etValue,
            eventDefinition: (rawEt['eventDefinition'] as String?)?.trim(),
          );
        }
      }
    }

    ElementTemplateCategory? category;
    if (map['category'] is Map) {
      final c = (map['category'] as Map).cast<String, Object?>();
      final cId = (c['id'] as String?)?.trim() ?? '';
      final cName = (c['name'] as String?)?.trim() ?? cId;
      if (cId.isNotEmpty || cName.isNotEmpty) {
        category = ElementTemplateCategory(id: cId, name: cName);
      }
    }

    ElementTemplateIcon? icon;
    if (map['icon'] is Map) {
      final ic = (map['icon'] as Map).cast<String, Object?>();
      final contents = ic['contents'] as String? ?? '';
      if (contents.isNotEmpty) {
        icon = ElementTemplateIcon(contents: contents);
      }
    }

    ElementTemplateDeprecation? deprecated;
    final rawDep = map['deprecated'];
    if (rawDep == true) {
      deprecated = const ElementTemplateDeprecation();
    } else if (rawDep is Map) {
      final d = rawDep.cast<String, Object?>();
      deprecated = ElementTemplateDeprecation(
        message: d['message'] as String?,
        documentationRef: d['documentationRef'] as String?,
      );
    }

    final engines = <String, String>{};
    if (map['engines'] is Map) {
      (map['engines'] as Map).forEach((k, v) {
        if (k is String && v != null) {
          engines[k] = '$v';
        }
      });
    }

    final groups = <ElementTemplateGroup>[];
    final groupIds = <String>{};
    if (map['groups'] is List) {
      final rawGroups = map['groups'] as List;
      for (var gi = 0; gi < rawGroups.length; gi++) {
        final rg = rawGroups[gi];
        if (rg is! Map) {
          error('groups[$gi]', 'Group must be an object.');
          continue;
        }
        final gm = rg.cast<String, Object?>();
        final gid = (gm['id'] as String?)?.trim() ?? '';
        final glabel = (gm['label'] as String?)?.trim() ?? gid;
        if (gid.isEmpty) {
          error('groups[$gi].id', 'Group "id" must not be empty.');
          continue;
        }
        groupIds.add(gid);
        groups.add(
          ElementTemplateGroup(
            id: gid,
            label: glabel,
            openByDefault: gm['openByDefault'] != false,
            tooltip: gm['tooltip'] as String?,
          ),
        );
      }
    }

    final properties = <ElementTemplateProperty>[];
    final propertyIds = <String>{};
    var sawCamunda = false;
    var sawZeebe = false;

    final rawProps = map['properties'];
    if (rawProps is! List) {
      error('properties', 'Template "properties" must be an array.');
    } else {
      for (var pi = 0; pi < rawProps.length; pi++) {
        final rp = rawProps[pi];
        final pPath = 'properties[$pi]';
        if (rp is! Map) {
          error(pPath, 'Property definition must be an object.');
          continue;
        }
        final pm = rp.cast<String, Object?>();
        final pId = (pm['id'] as String?)?.trim();
        if (pId != null && pId.isNotEmpty) {
          propertyIds.add(pId);
        }

        final propType = _parsePropertyType(pm['type'] as String?);
        if (propType == null) {
          error('$pPath.type', 'Unsupported property type "${pm['type']}".');
          continue;
        }

        final choices = <ElementTemplateChoice>[];
        if (pm['choices'] is List) {
          for (final rc in pm['choices'] as List) {
            if (rc is Map) {
              final cm = rc.cast<String, Object?>();
              choices.add(
                ElementTemplateChoice(
                  name: '${cm['name'] ?? cm['value'] ?? ''}',
                  value: '${cm['value'] ?? ''}',
                ),
              );
            }
          }
        }
        if (propType == ElementTemplatePropertyType.dropdown &&
            choices.isEmpty) {
          error(
            '$pPath.choices',
            'Dropdown property "${pId ?? pm['label'] ?? pi}" requires non-empty "choices".',
          );
        }

        final rawBinding = pm['binding'];
        if (rawBinding is! Map) {
          error('$pPath.binding', 'Property requires a "binding" object.');
          continue;
        }
        final bm = rawBinding.cast<String, Object?>();
        final bType = (bm['type'] as String?)?.trim() ?? '';
        if (!_supportedBindingTypes.contains(bType)) {
          error('$pPath.binding.type', 'Unsupported binding type "$bType".');
          continue;
        }

        if (bType.startsWith('camunda:')) sawCamunda = true;
        if (bType.startsWith('zeebe:') || bType.contains('#zeebe:')) {
          sawZeebe = true;
        }

        final binding = ElementTemplateBinding(
          type: bType,
          name: bm['name'] as String?,
          property: bm['property'] as String?,
          source: bm['source'] as String?,
          sourceExpression: bm['sourceExpression'] as String?,
          target: bm['target'] as String?,
          variables: bm['variables'] as String?,
          expression: bm['expression']?.toString(),
          scriptFormat: bm['scriptFormat'] as String?,
          event: bm['event'] as String?,
          implementationType: bm['implementationType'] as String?,
          key: bm['key'] as String?,
          errorRef: bm['errorRef'] as String?,
        );

        final bindingErr = _validateBinding(binding);
        if (bindingErr != null) {
          error('$pPath.binding', bindingErr);
        }

        ElementTemplateConstraints? constraints;
        if (pm['constraints'] is Map) {
          constraints = _parseConstraints(
            (pm['constraints'] as Map).cast<String, Object?>(),
            '$pPath.constraints',
            error,
          );
        }

        ElementTemplateCondition? condition;
        if (pm['condition'] is Map) {
          condition = _parseCondition(
            (pm['condition'] as Map).cast<String, Object?>(),
          );
        }

        final groupRef = (pm['group'] as String?)?.trim();
        if (groupRef != null &&
            groupRef.isNotEmpty &&
            groups.isNotEmpty &&
            !groupIds.contains(groupRef)) {
          warn('$pPath.group', 'Unknown group reference "$groupRef".');
        }

        properties.add(
          ElementTemplateProperty(
            id: pId,
            label: pm['label'] as String?,
            description: pm['description'] as String?,
            type: propType,
            value: pm['value'],
            optional: pm['optional'] == true,
            editable: pm['editable'] != false,
            feel: _parseFeelMode(pm['feel'] as String?),
            language: pm['language'] as String?,
            group: groupRef,
            choices: choices,
            constraints: constraints,
            condition: condition,
            binding: binding,
          ),
        );
      }
    }

    if (sawCamunda && sawZeebe) {
      error(
        'properties',
        'Template cannot mix camunda:* and zeebe:* bindings.',
      );
    }

    // Warn on condition references to unknown property IDs.
    void checkConditionRefs(ElementTemplateCondition? cond, String path) {
      if (cond == null) return;
      if (cond.property != null && !propertyIds.contains(cond.property)) {
        warn(path, 'Condition references unknown property "${cond.property}".');
      }
      final all = cond.allMatch;
      if (all != null) {
        for (var i = 0; i < all.length; i++) {
          checkConditionRefs(all[i], '$path.allMatch[$i]');
        }
      }
    }

    for (var pi = 0; pi < properties.length; pi++) {
      checkConditionRefs(properties[pi].condition, 'properties[$pi].condition');
    }

    final schema = map[r'$schema'] as String?;
    final dialect = _detectDialect(
      schema: schema,
      sawCamunda: sawCamunda,
      sawZeebe: sawZeebe,
      fallback: defaultDialect,
    );

    if (issues.any((i) => i.isError)) {
      return ElementTemplateLoadResult(
        templates: const <ElementTemplate>[],
        issues: issues,
      );
    }

    return ElementTemplateLoadResult(
      templates: <ElementTemplate>[
        ElementTemplate(
          id: id,
          name: name,
          version: version,
          schema: schema,
          dialect: dialect,
          description: map['description'] as String?,
          documentationRef: map['documentationRef'] as String?,
          category: category,
          icon: icon,
          appliesTo: appliesTo,
          elementType: elementType,
          engines: engines,
          deprecated: deprecated,
          groups: groups,
          properties: properties,
          rawJson: Map<String, Object?>.unmodifiable(map),
        ),
      ],
      issues: issues,
    );
  }

  static ElementTemplateDialect _detectDialect({
    required String? schema,
    required bool sawCamunda,
    required bool sawZeebe,
    required ElementTemplateDialect? fallback,
  }) {
    if (sawZeebe && !sawCamunda) return ElementTemplateDialect.zeebe;
    if (sawCamunda && !sawZeebe) return ElementTemplateDialect.camunda7;
    if (schema != null) {
      final lower = schema.toLowerCase();
      if (lower.contains('zeebe')) return ElementTemplateDialect.zeebe;
      if (lower.contains('element-template')) {
        return ElementTemplateDialect.camunda7;
      }
    }
    return fallback ?? ElementTemplateDialect.camunda7;
  }

  static ElementTemplatePropertyType? _parsePropertyType(String? raw) {
    return switch (raw) {
      'String' || 'string' => ElementTemplatePropertyType.string,
      'Text' || 'text' => ElementTemplatePropertyType.text,
      'Boolean' || 'boolean' => ElementTemplatePropertyType.boolean,
      'Dropdown' || 'dropdown' => ElementTemplatePropertyType.dropdown,
      'Hidden' || 'hidden' => ElementTemplatePropertyType.hidden,
      _ => null,
    };
  }

  static ElementTemplateFeelMode _parseFeelMode(String? raw) {
    return switch (raw) {
      'optional' => ElementTemplateFeelMode.optional,
      'required' => ElementTemplateFeelMode.requiredMode,
      'static' => ElementTemplateFeelMode.staticMode,
      _ => ElementTemplateFeelMode.none,
    };
  }

  static String? _validateBinding(ElementTemplateBinding b) {
    bool empty(String? s) => s == null || s.trim().isEmpty;

    switch (b.type) {
      case 'property':
      case 'camunda:property':
      case 'zeebe:property':
      case 'zeebe:input':
        if (empty(b.name)) {
          return 'Binding "${b.type}" requires a non-empty "name".';
        }
        return null;
      case 'zeebe:output':
        if (empty(b.source)) {
          return 'Binding "zeebe:output" requires a non-empty "source".';
        }
        return null;
      case 'zeebe:taskHeader':
        if (empty(b.key)) {
          return 'Binding "zeebe:taskHeader" requires a non-empty "key".';
        }
        return null;
      case 'zeebe:taskDefinition':
      case 'zeebe:calledDecision':
      case 'zeebe:calledElement':
      case 'zeebe:formDefinition':
      case 'zeebe:script':
      case 'zeebe:assignmentDefinition':
      case 'zeebe:taskSchedule':
      case 'zeebe:priorityDefinition':
      case 'zeebe:adHoc':
      case 'bpmn:Message#property':
      case 'bpmn:Message#zeebe:subscription#property':
        if (empty(b.property)) {
          return 'Binding "${b.type}" requires a non-empty "property".';
        }
        return null;
      case 'camunda:executionListener':
        if (empty(b.event)) {
          return 'Binding "camunda:executionListener" requires "event".';
        }
        return null;
      case 'camunda:outputParameter':
        if (empty(b.source) && empty(b.name)) {
          return 'Binding "camunda:outputParameter" requires "source" or "name".';
        }
        return null;
      default:
        return null;
    }
  }

  static ElementTemplateConstraints _parseConstraints(
    Map<String, Object?> map,
    String path,
    void Function(String, String) reportError,
  ) {
    ElementTemplatePatternConstraint? pattern;
    final rawPat = map['pattern'];
    if (rawPat is String) {
      try {
        RegExp(rawPat);
        pattern = ElementTemplatePatternConstraint(value: rawPat);
      } on FormatException catch (e) {
        reportError('$path.pattern', 'Invalid pattern RegExp: ${e.message}');
      }
    } else if (rawPat is Map) {
      final pm = rawPat.cast<String, Object?>();
      final val = pm['value'] as String? ?? '';
      try {
        RegExp(val);
        pattern = ElementTemplatePatternConstraint(
          value: val,
          message: pm['message'] as String?,
        );
      } on FormatException catch (e) {
        reportError(
          '$path.pattern.value',
          'Invalid pattern RegExp: ${e.message}',
        );
      }
    }

    return ElementTemplateConstraints(
      notEmpty: map['notEmpty'] == true,
      minLength: map['minLength'] is int ? map['minLength'] as int : null,
      maxLength: map['maxLength'] is int ? map['maxLength'] as int : null,
      pattern: pattern,
    );
  }

  static ElementTemplateCondition _parseCondition(Map<String, Object?> map) {
    List<ElementTemplateCondition>? allMatch;
    if (map['allMatch'] is List) {
      allMatch = <ElementTemplateCondition>[
        for (final item in map['allMatch'] as List)
          if (item is Map) _parseCondition(item.cast<String, Object?>()),
      ];
    }

    return ElementTemplateCondition(
      property: map['property'] as String?,
      equals: map['equals'],
      hasEquals: map.containsKey('equals'),
      oneOf: map['oneOf'] is List
          ? List<Object?>.unmodifiable(map['oneOf'] as List)
          : null,
      isActive: map['isActive'] is bool ? map['isActive'] as bool : null,
      allMatch: allMatch,
    );
  }
}
