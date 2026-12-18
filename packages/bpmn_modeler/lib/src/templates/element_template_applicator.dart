import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../headless_bpmn_modeler.dart';
import '../modeling/bpmn_factory.dart';
import '../replace/replace_options.dart';
import '../util/di_util.dart';
import '../util/model_util.dart';
import 'element_template.dart';
import 'element_template_condition.dart';
import 'element_template_registry.dart';

/// Transactional engine applying, updating, validating, upgrading, unlinking,
/// and removing JSON Element Templates against a [HeadlessBpmnModeler].
final class ElementTemplateApplicator {
  ElementTemplateApplicator(this.modeler, this.registry);

  final HeadlessBpmnModeler modeler;
  final ElementTemplateRegistry registry;

  BpmnFactory get _factory => modeler.bpmnFactory;
  CommandStack get _commandStack => modeler.commandStack;

  void _ensureDialectPackage(ElementTemplateDialect dialect) {
    final moddle = modeler.moddle;
    switch (dialect) {
      case ElementTemplateDialect.camunda7:
        if (moddle.getPackage('camunda') == null) {
          moddle.registerPackage(camundaPackageDescriptor);
        }
      case ElementTemplateDialect.zeebe:
        if (moddle.getPackage('zeebe') == null) {
          moddle.registerPackage(zeebePackageDescriptor);
        }
    }
  }

  /// Reads the current value bound by [prop] on [element] (`DiagramElement` or
  /// `ModdleElement`).
  Object? readPropertyValue(
    Object? element,
    ElementTemplateProperty prop,
  ) {
    final bo = getBusinessObject(element);
    if (bo == null) return prop.value;
    final b = prop.binding;

    switch (b.type) {
      case 'property':
        final name = b.name ?? '';
        if (name == 'conditionExpression') {
          final expr = bo.get('conditionExpression') as ModdleElement?;
          return expr?.get('body');
        }
        return bo.get(name);

      case 'bpmn:Message#property':
        final msg = _findMessageRef(bo);
        return msg?.get(b.property ?? '');

      case 'bpmn:Message#zeebe:subscription#property':
        final msg = _findMessageRef(bo);
        final sub = msg != null
            ? _findExtension(msg, 'zeebe:Subscription')
            : _findExtension(bo, 'zeebe:Subscription');
        return sub?.get(b.property ?? '');

      case 'camunda:property':
        final propsEl = _findExtension(bo, 'camunda:Properties');
        final items = propsEl?.get('values') as List<Object?>? ?? const [];
        for (final item in items) {
          if (item is ModdleElement && item.get('name') == b.name) {
            return item.get('value');
          }
        }
        return null;

      case 'zeebe:property':
        final propsEl = _findExtension(bo, 'zeebe:Properties');
        final items = propsEl?.get('properties') as List<Object?>? ?? const [];
        for (final item in items) {
          if (item is ModdleElement && item.get('name') == b.name) {
            return item.get('value');
          }
        }
        return null;

      case 'camunda:inputParameter':
        final io = _findExtension(bo, 'camunda:InputOutput');
        final params = io?.get('inputParameters') as List<Object?>? ?? const [];
        for (final item in params) {
          if (item is ModdleElement && item.get('name') == b.name) {
            if (b.scriptFormat != null && b.scriptFormat!.isNotEmpty) {
              final def = item.get('definition') as ModdleElement?;
              if (def != null && def.instanceOf('camunda:Script')) {
                return def.get('value');
              }
            }
            return item.get('value');
          }
        }
        return null;

      case 'camunda:outputParameter':
        final io = _findExtension(bo, 'camunda:InputOutput');
        final params =
            io?.get('outputParameters') as List<Object?>? ?? const [];
        for (final item in params) {
          if (item is ModdleElement) {
            if (b.name != null && b.name!.isNotEmpty) {
              if (item.get('name') == b.name) {
                return item.get('value');
              }
            } else if (b.source != null) {
              final val = _readOutputParamSource(item);
              if (val == b.source) {
                return item.get('name');
              }
            }
          }
        }
        return null;

      case 'camunda:in':
        final ins = _findExtensions(bo, 'camunda:In');
        for (final item in ins) {
          if (b.target != null && item.get('target') == b.target) {
            return b.expression == 'true' || b.sourceExpression != null
                ? (item.get('sourceExpression') ?? item.get('source'))
                : (item.get('source') ?? item.get('sourceExpression'));
          }
          if (b.variables != null && item.get('variables') == b.variables) {
            return item.get('variables');
          }
        }
        return null;

      case 'camunda:in:businessKey':
        final ins = _findExtensions(bo, 'camunda:In');
        for (final item in ins) {
          final bk = item.get('businessKey') as String?;
          if (bk != null) return bk;
        }
        return null;

      case 'camunda:out':
        final outs = _findExtensions(bo, 'camunda:Out');
        for (final item in outs) {
          if (b.source != null && item.get('source') == b.source) {
            return item.get('target');
          }
          if (b.sourceExpression != null &&
              item.get('sourceExpression') == b.sourceExpression) {
            return item.get('target');
          }
        }
        return null;

      case 'camunda:executionListener':
        final listeners = _findExtensions(bo, 'camunda:ExecutionListener');
        for (final l in listeners) {
          if (l.get('event') == b.event) {
            final impl = b.implementationType ?? 'class';
            if (impl == 'script') {
              return (l.get('script') as ModdleElement?)?.get('value');
            }
            return l.get(impl);
          }
        }
        return null;

      case 'camunda:field':
        final fields = _findExtensions(bo, 'camunda:Field');
        for (final f in fields) {
          if (f.get('name') == b.name) {
            if (b.expression != null) return f.get('expression');
            return f.get('string') ?? f.get('stringValue') ?? f.get('expression');
          }
        }
        return null;

      case 'camunda:errorEventDefinition':
        final errs = _findExtensions(bo, 'camunda:ErrorEventDefinition');
        for (final err in errs) {
          final id = (err.get('errorRef') as ModdleElement?)?.get('id');
          if (b.errorRef == null || id == b.errorRef) {
            return err.get('expression');
          }
        }
        return null;

      case 'zeebe:taskDefinition:type':
        return _findExtension(bo, 'zeebe:TaskDefinition')?.get('type');

      case 'zeebe:taskDefinition':
        return _findExtension(bo, 'zeebe:TaskDefinition')
            ?.get(b.property ?? '');

      case 'zeebe:input':
        final io = _findExtension(bo, 'zeebe:IoMapping');
        final inputs = io?.get('inputParameters') as List<Object?>? ?? const [];
        for (final item in inputs) {
          if (item is ModdleElement && item.get('target') == b.name) {
            return item.get('source');
          }
        }
        return null;

      case 'zeebe:output':
        final io = _findExtension(bo, 'zeebe:IoMapping');
        final outputs =
            io?.get('outputParameters') as List<Object?>? ?? const [];
        for (final item in outputs) {
          if (item is ModdleElement && item.get('source') == b.source) {
            return item.get('target');
          }
        }
        return null;

      case 'zeebe:taskHeader':
        final headers = _findExtension(bo, 'zeebe:TaskHeaders');
        final values = headers?.get('values') as List<Object?>? ?? const [];
        for (final h in values) {
          if (h is ModdleElement && h.get('key') == b.key) {
            return h.get('value');
          }
        }
        return null;

      case 'zeebe:calledDecision':
        return _findExtension(bo, 'zeebe:CalledDecision')
            ?.get(b.property ?? '');

      case 'zeebe:calledElement':
        return _findExtension(bo, 'zeebe:CalledElement')
            ?.get(b.property ?? '');

      case 'zeebe:formDefinition':
        return _findExtension(bo, 'zeebe:FormDefinition')
            ?.get(b.property ?? '');

      case 'zeebe:script':
        return _findExtension(bo, 'zeebe:Script')?.get(b.property ?? '');

      case 'zeebe:userTask':
        return _findExtension(bo, 'zeebe:UserTask') != null;

      case 'zeebe:assignmentDefinition':
        return _findExtension(bo, 'zeebe:AssignmentDefinition')
            ?.get(b.property ?? '');

      case 'zeebe:taskSchedule':
        return _findExtension(bo, 'zeebe:TaskSchedule')
            ?.get(b.property ?? '');

      case 'zeebe:priorityDefinition':
        return _findExtension(bo, 'zeebe:PriorityDefinition')
            ?.get(b.property ?? '');

      case 'zeebe:adHoc':
        return _findExtension(bo, 'zeebe:AdHoc')?.get(b.property ?? '');

      default:
        return null;
    }
  }

  /// Reads a map of current values keyed by `prop.id` (and `effectiveKey`)
  /// for all properties in [template].
  Map<String, Object?> readAllValues(
    Object? element,
    ElementTemplate template,
  ) {
    final values = <String, Object?>{};
    for (var i = 0; i < template.properties.length; i++) {
      final prop = template.properties[i];
      final val = readPropertyValue(element, prop);
      final effective = val ?? prop.value;
      values[prop.effectiveKey(i)] = effective;
      if (prop.id != null) {
        values[prop.id!] = effective;
      }
    }
    return values;
  }

  /// Validates all active editable properties of [template] against [element],
  /// returning `propertyKey -> errorMessage`.
  Map<String, String> validateElement(
    Object? element,
    ElementTemplate template,
  ) {
    final values = readAllValues(element, template);
    final activeIds = computeActiveTemplateProperties(template, values);
    final errors = <String, String>{};
    for (var i = 0; i < template.properties.length; i++) {
      final prop = template.properties[i];
      final key = prop.effectiveKey(i);
      if (!activeIds.contains(key)) continue;
      final c = prop.constraints;
      if (c == null) continue;
      final msg = c.validate(values[key]);
      if (msg != null) {
        errors[key] = msg;
      }
    }
    return errors;
  }

  /// Applies [template] to [element] in a single atomic [CommandStack]
  /// transaction (morphing type if requested, cleaning old template bindings,
  /// setting `modelerTemplate*` attributes, and initializing defaults).
  DiagramShape applyTemplate(
    DiagramShape element,
    ElementTemplate template,
  ) {
    return _commandStack.runTransaction(() {
      _ensureDialectPackage(template.dialect);
      var target = element;

      final existingBo = getBusinessObject(target)!;
      final existingTemplate = registry.resolveForElement(existingBo);
      if (existingTemplate != null && existingTemplate.id != template.id) {
        _clearTemplateManagedData(target, existingTemplate);
      }

      // Morph element if template specifies a different BPMN type/eventDef.
      final et = template.elementType;
      if (et != null) {
        final curBo = getBusinessObject(target)!;
        final needsTypeMorph = curBo.moddleType != et.value;
        final needsEventMorph = et.eventDefinition != null &&
            !hasEventDefinition(curBo, et.eventDefinition!);
        if (needsTypeMorph || needsEventMorph) {
          target = modeler.modeling.replaceElement(
            target,
            BpmnReplaceTarget(
              type: et.value,
              eventDefinitionType: et.eventDefinition,
            ),
          );
        }
      }

      // Set template metadata attributes on businessObject.
      final bo = getBusinessObject(target)!;
      if (template.dialect == ElementTemplateDialect.zeebe) {
        modeler.modeling.updateProperties(target, <String, Object?>{
          'zeebe:modelerTemplate': template.id,
          'zeebe:modelerTemplateVersion': template.version,
          'zeebe:modelerTemplateIcon': template.icon?.contents,
          'camunda:modelerTemplate': null,
          'camunda:modelerTemplateVersion': null,
        });
      } else {
        modeler.modeling.updateProperties(target, <String, Object?>{
          'camunda:modelerTemplate': template.id,
          'camunda:modelerTemplateVersion': template.version,
          'zeebe:modelerTemplate': null,
          'zeebe:modelerTemplateVersion': null,
          'zeebe:modelerTemplateIcon': null,
        });
      }

      // Initialize property defaults for active properties.
      final initialValues = <String, Object?>{
        for (var i = 0; i < template.properties.length; i++)
          template.properties[i].effectiveKey(i):
              template.properties[i].value ??
                  readPropertyValue(bo, template.properties[i]),
      };
      for (var i = 0; i < template.properties.length; i++) {
        final prop = template.properties[i];
        if (prop.id != null) {
          initialValues[prop.id!] = initialValues[prop.effectiveKey(i)];
        }
      }
      final activeIds =
          computeActiveTemplateProperties(template, initialValues);

      for (var i = 0; i < template.properties.length; i++) {
        final prop = template.properties[i];
        if (!activeIds.contains(prop.effectiveKey(i))) continue;
        final val = prop.value;
        if (prop.optional && _isEmptyValue(val)) continue;
        if (val != null || !prop.optional) {
          _writeBinding(target, prop, val);
        }
      }

      return target;
    });
  }

  /// Updates a single template [property] to [value] on [element] and
  /// reconciles conditional sibling properties in one undoable transaction.
  void updateProperty(
    DiagramElement element,
    ElementTemplate template,
    ElementTemplateProperty property,
    Object? value,
  ) {
    _commandStack.runTransaction(() {
      _ensureDialectPackage(template.dialect);
      final bo = getBusinessObject(element);
      if (bo == null) return;

      final prevValues = readAllValues(bo, template);
      final prevActive = computeActiveTemplateProperties(template, prevValues);

      _writeBinding(element, property, value);

      final nextValues = readAllValues(bo, template);
      final nextActive = computeActiveTemplateProperties(template, nextValues);

      // Clear newly inactive conditional properties; initialize newly active.
      for (var i = 0; i < template.properties.length; i++) {
        final p = template.properties[i];
        if (identical(p, property)) continue;
        final key = p.effectiveKey(i);
        final wasActive = prevActive.contains(key);
        final nowActive = nextActive.contains(key);
        if (wasActive && !nowActive) {
          _clearBinding(element, p);
        } else if (!wasActive && nowActive) {
          if (readPropertyValue(bo, p) == null && p.value != null) {
            if (!(p.optional && _isEmptyValue(p.value))) {
              _writeBinding(element, p, p.value);
            }
          }
        }
      }
    });
  }

  /// Removes template metadata from [element] while preserving all BPMN /
  /// extension properties written by the template.
  void unlinkTemplate(DiagramElement element) {
    _commandStack.runTransaction(() {
      modeler.modeling.updateProperties(element, const <String, Object?>{
        'camunda:modelerTemplate': null,
        'camunda:modelerTemplateVersion': null,
        'zeebe:modelerTemplate': null,
        'zeebe:modelerTemplateVersion': null,
        'zeebe:modelerTemplateIcon': null,
      });
    });
  }

  /// Removes all template-owned bindings (keeping core `id`, `name`,
  /// `documentation`) and unlinks template metadata on [element].
  void removeTemplate(
    DiagramElement element, {
    ElementTemplate? template,
  }) {
    _commandStack.runTransaction(() {
      final resolved = template ?? registry.resolveForElement(element);
      if (resolved != null) {
        _clearTemplateManagedData(element, resolved);
      }
      unlinkTemplate(element);
    });
  }

  /// Upgrades [element] from its current template to [newTemplate], preserving
  /// user-edited property values whose `id` or binding key matches.
  DiagramShape upgradeTemplate(
    DiagramShape element,
    ElementTemplate newTemplate,
  ) {
    return _commandStack.runTransaction(() {
      final oldTemplate = registry.resolveForElement(element);
      final preservedById = <String, Object?>{};
      final preservedByBinding = <String, Object?>{};

      if (oldTemplate != null) {
        final bo = getBusinessObject(element);
        for (final prop in oldTemplate.properties) {
          if (!prop.editable ||
              prop.type == ElementTemplatePropertyType.hidden) {
            continue;
          }
          final val = readPropertyValue(bo, prop);
          if (val != null) {
            if (prop.id != null) {
              preservedById[prop.id!] = val;
            }
            preservedByBinding[prop.binding.canonicalKey] = val;
          }
        }
        _clearTemplateManagedData(element, oldTemplate);
      }

      final applied = applyTemplate(element, newTemplate);
      final bo = getBusinessObject(applied)!;

      for (final prop in newTemplate.properties) {
        if (!prop.editable || prop.type == ElementTemplatePropertyType.hidden) {
          continue;
        }
        Object? candidate;
        if (prop.id != null && preservedById.containsKey(prop.id)) {
          candidate = preservedById[prop.id];
        } else if (preservedByBinding.containsKey(prop.binding.canonicalKey)) {
          candidate = preservedByBinding[prop.binding.canonicalKey];
        }
        if (candidate != null) {
          if (prop.type == ElementTemplatePropertyType.dropdown &&
              prop.choices.isNotEmpty &&
              !prop.choices.any((c) => c.value == '$candidate')) {
            continue;
          }
          _writeBinding(applied, prop, candidate);
        }
      }

      // Reconcile conditions after restored values.
      final finalValues = readAllValues(bo, newTemplate);
      final activeIds =
          computeActiveTemplateProperties(newTemplate, finalValues);
      for (var i = 0; i < newTemplate.properties.length; i++) {
        final prop = newTemplate.properties[i];
        if (!activeIds.contains(prop.effectiveKey(i))) {
          _clearBinding(applied, prop);
        }
      }

      return applied;
    });
  }

  // ---- Internal Moddle Mutators ----

  static const Set<String> _preservedBpmnProperties = <String>{
    'id',
    'name',
    'documentation',
  };

  void _clearTemplateManagedData(
    DiagramElement element,
    ElementTemplate template,
  ) {
    for (final prop in template.properties) {
      if (prop.binding.type == 'property' &&
          _preservedBpmnProperties.contains(prop.binding.name)) {
        continue;
      }
      _clearBinding(element, prop);
    }
  }

  void _clearBinding(
    DiagramElement element,
    ElementTemplateProperty prop,
  ) {
    _writeBinding(element, prop, null, forceClear: true);
  }

  void _writeBinding(
    DiagramElement element,
    ElementTemplateProperty prop,
    Object? rawValue, {
    bool forceClear = false,
  }) {
    final bo = getBusinessObject(element);
    if (bo == null) return;
    final b = prop.binding;
    final shouldRemove = forceClear || (prop.optional && _isEmptyValue(rawValue));
    final strVal = rawValue == null ? null : '$rawValue';

    switch (b.type) {
      case 'property':
        final name = b.name ?? '';
        if (name.isEmpty) return;
        if (name == 'conditionExpression') {
          if (shouldRemove || strVal == null || strVal.isEmpty) {
            modeler.modeling.updateProperties(
              element,
              const <String, Object?>{'conditionExpression': null},
            );
          } else {
            final formal = _factory.create<ModdleElement>(
              'bpmn:FormalExpression',
              <String, Object?>{'body': strVal},
            )..moddleParent = bo;
            modeler.modeling.updateProperties(
              element,
              <String, Object?>{'conditionExpression': formal},
            );
          }
          return;
        }
        final propDesc = bo.moddleDescriptor.propertiesByName[name];
        Object? coerced = shouldRemove ? null : rawValue;
        if (!shouldRemove && propDesc?.type == 'Boolean') {
          coerced = rawValue == true || rawValue == 'true';
        } else if (!shouldRemove && rawValue != null && propDesc?.type == 'String') {
          coerced = strVal;
        }
        modeler.modeling.updateProperties(
          element,
          <String, Object?>{name: coerced},
        );

      case 'bpmn:Message#property':
        final msg = _ensureMessageRef(element, bo);
        if (msg == null) return;
        modeler.modeling.updateModdleProperties(
          element,
          msg,
          <String, Object?>{b.property!: shouldRemove ? null : strVal},
        );

      case 'bpmn:Message#zeebe:subscription#property':
        final msg = _findMessageRef(bo) ?? bo;
        if (shouldRemove) {
          final sub = _findExtension(msg, 'zeebe:Subscription');
          if (sub != null) {
            modeler.modeling.updateModdleProperties(
              element,
              sub,
              <String, Object?>{b.property!: null},
            );
          }
          return;
        }
        final sub = _ensureExtension(element, msg, 'zeebe:Subscription');
        modeler.modeling.updateModdleProperties(
          element,
          sub,
          <String, Object?>{b.property!: strVal},
        );

      case 'camunda:property':
        _upsertKvItem(
          element: element,
          bo: bo,
          containerType: 'camunda:Properties',
          listProp: 'values',
          itemType: 'camunda:Property',
          keyProp: 'name',
          valueProp: 'value',
          matchKey: b.name!,
          newValue: shouldRemove ? null : strVal,
        );

      case 'zeebe:property':
        _upsertKvItem(
          element: element,
          bo: bo,
          containerType: 'zeebe:Properties',
          listProp: 'properties',
          itemType: 'zeebe:Property',
          keyProp: 'name',
          valueProp: 'value',
          matchKey: b.name!,
          newValue: shouldRemove ? null : strVal,
        );

      case 'zeebe:taskHeader':
        _upsertKvItem(
          element: element,
          bo: bo,
          containerType: 'zeebe:TaskHeaders',
          listProp: 'values',
          itemType: 'zeebe:Header',
          keyProp: 'key',
          valueProp: 'value',
          matchKey: b.key!,
          newValue: shouldRemove ? null : strVal,
        );

      case 'zeebe:input':
        _upsertKvItem(
          element: element,
          bo: bo,
          containerType: 'zeebe:IoMapping',
          listProp: 'inputParameters',
          itemType: 'zeebe:Input',
          keyProp: 'target',
          valueProp: 'source',
          matchKey: b.name!,
          newValue: shouldRemove ? null : strVal,
        );

      case 'zeebe:output':
        _upsertKvItem(
          element: element,
          bo: bo,
          containerType: 'zeebe:IoMapping',
          listProp: 'outputParameters',
          itemType: 'zeebe:Output',
          keyProp: 'source',
          valueProp: 'target',
          matchKey: b.source!,
          newValue: shouldRemove ? null : strVal,
        );

      case 'camunda:inputParameter':
        _upsertCamundaInputParameter(
          element: element,
          bo: bo,
          name: b.name!,
          scriptFormat: b.scriptFormat,
          value: shouldRemove ? null : strVal,
        );

      case 'camunda:outputParameter':
        _upsertCamundaOutputParameter(
          element: element,
          bo: bo,
          b: b,
          value: shouldRemove ? null : strVal,
        );

      case 'camunda:in':
        _upsertCamundaIn(element, bo, b, shouldRemove ? null : strVal);

      case 'camunda:in:businessKey':
        _upsertCamundaInBusinessKey(element, bo, shouldRemove ? null : strVal);

      case 'camunda:out':
        _upsertCamundaOut(element, bo, b, shouldRemove ? null : strVal);

      case 'camunda:executionListener':
        _upsertCamundaListener(element, bo, b, shouldRemove ? null : strVal);

      case 'camunda:field':
        _upsertCamundaField(element, bo, b, shouldRemove ? null : strVal);

      case 'camunda:errorEventDefinition':
        _upsertCamundaErrorEventDef(element, bo, b, shouldRemove ? null : strVal);

      case 'zeebe:taskDefinition:type':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:TaskDefinition',
          'type',
          shouldRemove ? null : strVal,
        );

      case 'zeebe:taskDefinition':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:TaskDefinition',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:calledDecision':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:CalledDecision',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:calledElement':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:CalledElement',
          b.property!,
          shouldRemove ? null : (b.property!.startsWith('propagate') ? rawValue == true || rawValue == 'true' : strVal),
        );

      case 'zeebe:formDefinition':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:FormDefinition',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:script':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:Script',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:userTask':
        if (shouldRemove || rawValue == false || rawValue == 'false') {
          _removeExtension(element, bo, 'zeebe:UserTask');
        } else {
          _ensureExtension(element, bo, 'zeebe:UserTask');
        }

      case 'zeebe:assignmentDefinition':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:AssignmentDefinition',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:taskSchedule':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:TaskSchedule',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:priorityDefinition':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:PriorityDefinition',
          b.property!,
          shouldRemove ? null : strVal,
        );

      case 'zeebe:adHoc':
        _upsertSingleExtAttr(
          element,
          bo,
          'zeebe:AdHoc',
          b.property!,
          shouldRemove ? null : strVal,
        );
    }
  }

  static bool _isEmptyValue(Object? v) =>
      v == null || (v is String && v.isEmpty);

  static String? _readOutputParamSource(ModdleElement item) {
    final def = item.get('definition') as ModdleElement?;
    if (def != null && def.instanceOf('camunda:Script')) {
      return def.get('value') as String?;
    }
    return item.get('value') as String?;
  }

  static ModdleElement? _findMessageRef(ModdleElement bo) {
    final direct = bo.get('messageRef');
    if (direct is ModdleElement) return direct;
    final defs = bo.get('eventDefinitions') as List<Object?>? ?? const [];
    for (final d in defs) {
      if (d is ModdleElement && d.instanceOf('bpmn:MessageEventDefinition')) {
        final msgRef = d.get('messageRef');
        if (msgRef is ModdleElement) return msgRef;
      }
    }
    return null;
  }

  ModdleElement? _ensureMessageRef(DiagramElement element, ModdleElement bo) {
    final existing = _findMessageRef(bo);
    if (existing != null) return existing;

    ModdleElement? owner = bo.instanceOf('bpmn:ReceiveTask') ? bo : null;
    if (owner == null) {
      final defs = bo.get('eventDefinitions') as List<Object?>? ?? const [];
      for (final d in defs) {
        if (d is ModdleElement && d.instanceOf('bpmn:MessageEventDefinition')) {
          owner = d;
          break;
        }
      }
    }
    if (owner == null) return null;

    final rootDefs = modeler.definitions;
    final msg = _factory.create<ModdleElement>('bpmn:Message');
    if (rootDefs != null) {
      msg.moddleParent = rootDefs;
      modeler.modeling.updateModdleProperties(
        element,
        rootDefs,
        <String, Object?>{
          'rootElements': <Object?>[...rootDefs.rootElements, msg],
        },
      );
    }
    modeler.modeling.updateModdleProperties(
      element,
      owner,
      <String, Object?>{'messageRef': msg},
    );
    return msg;
  }

  static ModdleElement? _findExtension(ModdleElement bo, String type) {
    final ext = bo.get('extensionElements') as ModdleElement?;
    final values = ext?.get('values') as List<Object?>? ?? const [];
    for (final v in values) {
      if (v is ModdleElement && v.instanceOf(type)) return v;
    }
    return null;
  }

  static List<ModdleElement> _findExtensions(ModdleElement bo, String type) {
    final ext = bo.get('extensionElements') as ModdleElement?;
    final values = ext?.get('values') as List<Object?>? ?? const [];
    return values
        .whereType<ModdleElement>()
        .where((v) => v.instanceOf(type))
        .toList();
  }

  ModdleElement _ensureExtensionElements(
    DiagramElement element,
    ModdleElement bo,
  ) {
    final existing = bo.get('extensionElements') as ModdleElement?;
    if (existing != null) return existing;
    final created = _factory.create<ModdleElement>('bpmn:ExtensionElements')
      ..moddleParent = bo;
    modeler.modeling.updateModdleProperties(
      element,
      bo,
      <String, Object?>{'extensionElements': created},
    );
    return created;
  }

  ModdleElement _ensureExtension(
    DiagramElement element,
    ModdleElement bo,
    String type,
  ) {
    final existing = _findExtension(bo, type);
    if (existing != null) return existing;
    final ext = _ensureExtensionElements(element, bo);
    final created = _factory.create<ModdleElement>(type)..moddleParent = ext;
    final nextValues = <Object?>[
      ...(ext.get('values') as List<Object?>? ?? const []),
      created,
    ];
    modeler.modeling.updateModdleProperties(
      element,
      ext,
      <String, Object?>{'values': nextValues},
    );
    return created;
  }

  void _removeExtension(
    DiagramElement element,
    ModdleElement bo,
    String type,
  ) {
    final ext = bo.get('extensionElements') as ModdleElement?;
    if (ext == null) return;
    final values = ext.get('values') as List<Object?>? ?? const [];
    final nextValues = values
        .where((v) => v is! ModdleElement || !v.instanceOf(type))
        .toList();
    if (nextValues.length != values.length) {
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    }
  }

  void _upsertSingleExtAttr(
    DiagramElement element,
    ModdleElement bo,
    String type,
    String attr,
    Object? value,
  ) {
    if (value == null) {
      final existing = _findExtension(bo, type);
      if (existing != null) {
        modeler.modeling.updateModdleProperties(
          element,
          existing,
          <String, Object?>{attr: null},
        );
      }
      return;
    }
    final target = _ensureExtension(element, bo, type);
    modeler.modeling.updateModdleProperties(
      element,
      target,
      <String, Object?>{attr: value},
    );
  }

  void _upsertKvItem({
    required DiagramElement element,
    required ModdleElement bo,
    required String containerType,
    required String listProp,
    required String itemType,
    required String keyProp,
    required String valueProp,
    required String matchKey,
    required String? newValue,
  }) {
    final container = newValue == null
        ? _findExtension(bo, containerType)
        : _ensureExtension(element, bo, containerType);
    if (container == null) return;

    final list = List<Object?>.of(
      container.get(listProp) as List<Object?>? ?? const [],
    );
    ModdleElement? found;
    for (final item in list) {
      if (item is ModdleElement && item.get(keyProp) == matchKey) {
        found = item;
        break;
      }
    }

    if (newValue == null) {
      if (found != null) {
        list.remove(found);
        modeler.modeling.updateModdleProperties(
          element,
          container,
          <String, Object?>{listProp: list},
        );
      }
      return;
    }

    if (found != null) {
      modeler.modeling.updateModdleProperties(
        element,
        found,
        <String, Object?>{valueProp: newValue},
      );
    } else {
      final created = _factory.create<ModdleElement>(
        itemType,
        <String, Object?>{keyProp: matchKey, valueProp: newValue},
      )..moddleParent = container;
      list.add(created);
      modeler.modeling.updateModdleProperties(
        element,
        container,
        <String, Object?>{listProp: list},
      );
    }
  }

  void _upsertCamundaInputParameter({
    required DiagramElement element,
    required ModdleElement bo,
    required String name,
    required String? scriptFormat,
    required String? value,
  }) {
    final io = value == null
        ? _findExtension(bo, 'camunda:InputOutput')
        : _ensureExtension(element, bo, 'camunda:InputOutput');
    if (io == null) return;

    final params = List<Object?>.of(
      io.get('inputParameters') as List<Object?>? ?? const [],
    );
    ModdleElement? found;
    for (final item in params) {
      if (item is ModdleElement && item.get('name') == name) {
        found = item;
        break;
      }
    }

    if (value == null) {
      if (found != null) {
        params.remove(found);
        modeler.modeling.updateModdleProperties(
          element,
          io,
          <String, Object?>{'inputParameters': params},
        );
      }
      return;
    }

    final ModdleElement target;
    if (found == null) {
      target = _factory.create<ModdleElement>(
        'camunda:InputParameter',
        <String, Object?>{'name': name},
      )..moddleParent = io;
      params.add(target);
      modeler.modeling.updateModdleProperties(
        element,
        io,
        <String, Object?>{'inputParameters': params},
      );
    } else {
      target = found;
    }

    if (scriptFormat != null && scriptFormat.isNotEmpty) {
      final script = _factory.create<ModdleElement>(
        'camunda:Script',
        <String, Object?>{
          'scriptFormat': scriptFormat,
          'value': value,
        },
      )..moddleParent = target;
      modeler.modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{'value': null, 'definition': script},
      );
    } else {
      modeler.modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{'value': value, 'definition': null},
      );
    }
  }

  void _upsertCamundaOutputParameter({
    required DiagramElement element,
    required ModdleElement bo,
    required ElementTemplateBinding b,
    required String? value,
  }) {
    final io = value == null
        ? _findExtension(bo, 'camunda:InputOutput')
        : _ensureExtension(element, bo, 'camunda:InputOutput');
    if (io == null) return;

    final params = List<Object?>.of(
      io.get('outputParameters') as List<Object?>? ?? const [],
    );
    ModdleElement? found;
    for (final item in params) {
      if (item is ModdleElement) {
        if (b.name != null && b.name!.isNotEmpty && item.get('name') == b.name) {
          found = item;
          break;
        }
        if (b.source != null && _readOutputParamSource(item) == b.source) {
          found = item;
          break;
        }
      }
    }

    if (value == null || value.isEmpty) {
      if (found != null) {
        params.remove(found);
        modeler.modeling.updateModdleProperties(
          element,
          io,
          <String, Object?>{'outputParameters': params},
        );
      }
      return;
    }

    final targetName = b.name != null && b.name!.isNotEmpty ? b.name! : value;
    final targetSource = b.name != null && b.name!.isNotEmpty
        ? value
        : (b.source ?? '');

    final ModdleElement target;
    if (found == null) {
      target = _factory.create<ModdleElement>('camunda:OutputParameter')
        ..moddleParent = io;
      params.add(target);
      modeler.modeling.updateModdleProperties(
        element,
        io,
        <String, Object?>{'outputParameters': params},
      );
    } else {
      target = found;
    }

    if (b.scriptFormat != null && b.scriptFormat!.isNotEmpty) {
      final script = _factory.create<ModdleElement>(
        'camunda:Script',
        <String, Object?>{
          'scriptFormat': b.scriptFormat!,
          'value': targetSource,
        },
      )..moddleParent = target;
      modeler.modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{
          'name': targetName,
          'value': null,
          'definition': script,
        },
      );
    } else {
      modeler.modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{
          'name': targetName,
          'value': targetSource,
          'definition': null,
        },
      );
    }
  }

  void _removeExtInstance(
    DiagramElement element,
    ModdleElement bo,
    ModdleElement target,
  ) {
    final ext = bo.get('extensionElements') as ModdleElement?;
    if (ext == null) return;
    final nextValues = List<Object?>.of(
      ext.get('values') as List<Object?>? ?? const [],
    )..remove(target);
    modeler.modeling.updateModdleProperties(
      element,
      ext,
      <String, Object?>{'values': nextValues},
    );
  }

  void _upsertCamundaIn(
    DiagramElement element,
    ModdleElement bo,
    ElementTemplateBinding b,
    String? value,
  ) {
    final ins = _findExtensions(bo, 'camunda:In');
    ModdleElement? found;
    for (final item in ins) {
      if ((b.target != null && item.get('target') == b.target) ||
          (b.variables != null && item.get('variables') == b.variables)) {
        found = item;
        break;
      }
    }

    if (value == null) {
      if (found != null) _removeExtInstance(element, bo, found);
      return;
    }

    final isExpr = b.expression == 'true' || b.sourceExpression != null;
    final ModdleElement target;
    if (found == null) {
      final ext = _ensureExtensionElements(element, bo);
      target = _factory.create<ModdleElement>('camunda:In')..moddleParent = ext;
      if (b.target != null) target.set('target', b.target);
      if (b.variables != null) target.set('variables', b.variables);
      final nextValues = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        target,
      ];
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    } else {
      target = found;
    }
    modeler.modeling.updateModdleProperties(
      element,
      target,
      b.variables != null
          ? <String, Object?>{'variables': value}
          : isExpr
              ? <String, Object?>{'sourceExpression': value}
              : <String, Object?>{'source': value},
    );
  }

  void _upsertCamundaInBusinessKey(
    DiagramElement element,
    ModdleElement bo,
    String? value,
  ) {
    final ins = _findExtensions(bo, 'camunda:In');
    ModdleElement? found;
    for (final item in ins) {
      if (item.get('businessKey') != null) {
        found = item;
        break;
      }
    }
    if (value == null) {
      if (found != null) _removeExtInstance(element, bo, found);
      return;
    }
    if (found == null) {
      final ext = _ensureExtensionElements(element, bo);
      found = _factory.create<ModdleElement>(
        'camunda:In',
        <String, Object?>{'businessKey': value},
      )..moddleParent = ext;
      final nextValues = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        found,
      ];
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    } else {
      modeler.modeling.updateModdleProperties(
        element,
        found,
        <String, Object?>{'businessKey': value},
      );
    }
  }

  void _upsertCamundaOut(
    DiagramElement element,
    ModdleElement bo,
    ElementTemplateBinding b,
    String? value,
  ) {
    final outs = _findExtensions(bo, 'camunda:Out');
    ModdleElement? found;
    for (final item in outs) {
      if ((b.source != null && item.get('source') == b.source) ||
          (b.sourceExpression != null &&
              item.get('sourceExpression') == b.sourceExpression)) {
        found = item;
        break;
      }
    }
    if (value == null) {
      if (found != null) _removeExtInstance(element, bo, found);
      return;
    }
    final ModdleElement target;
    if (found == null) {
      final ext = _ensureExtensionElements(element, bo);
      target = _factory.create<ModdleElement>('camunda:Out')..moddleParent = ext;
      if (b.source != null) target.set('source', b.source);
      if (b.sourceExpression != null) {
        target.set('sourceExpression', b.sourceExpression);
      }
      target.set('target', value);
      final nextValues = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        target,
      ];
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    } else {
      modeler.modeling.updateModdleProperties(
        element,
        found,
        <String, Object?>{'target': value},
      );
    }
  }

  void _upsertCamundaListener(
    DiagramElement element,
    ModdleElement bo,
    ElementTemplateBinding b,
    String? value,
  ) {
    final eventName = b.event ?? 'start';
    final impl = b.implementationType ?? 'class';
    final listeners = _findExtensions(bo, 'camunda:ExecutionListener');
    ModdleElement? found;
    for (final l in listeners) {
      if (l.get('event') == eventName) {
        found = l;
        break;
      }
    }

    if (value == null) {
      if (found != null) _removeExtInstance(element, bo, found);
      return;
    }

    final ModdleElement target;
    if (found == null) {
      final ext = _ensureExtensionElements(element, bo);
      target = _factory.create<ModdleElement>(
        'camunda:ExecutionListener',
        <String, Object?>{'event': eventName},
      )..moddleParent = ext;
      final nextValues = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        target,
      ];
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    } else {
      target = found;
    }

    if (impl == 'script') {
      final script = _factory.create<ModdleElement>(
        'camunda:Script',
        <String, Object?>{
          'scriptFormat': b.scriptFormat ?? 'javascript',
          'value': value,
        },
      )..moddleParent = target;
      modeler.modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{
          'script': script,
          'class': null,
          'expression': null,
          'delegateExpression': null,
        },
      );
    } else {
      modeler.modeling.updateModdleProperties(
        element,
        target,
        <String, Object?>{
          impl: value,
          if (impl != 'class') 'class': null,
          if (impl != 'expression') 'expression': null,
          if (impl != 'delegateExpression') 'delegateExpression': null,
          'script': null,
        },
      );
    }
  }

  void _upsertCamundaField(
    DiagramElement element,
    ModdleElement bo,
    ElementTemplateBinding b,
    String? value,
  ) {
    final fields = _findExtensions(bo, 'camunda:Field');
    ModdleElement? found;
    for (final f in fields) {
      if (f.get('name') == b.name) {
        found = f;
        break;
      }
    }

    if (value == null) {
      if (found != null) _removeExtInstance(element, bo, found);
      return;
    }

    final useExpression = b.expression == 'true';
    final ModdleElement target;
    if (found == null) {
      final ext = _ensureExtensionElements(element, bo);
      target = _factory.create<ModdleElement>(
        'camunda:Field',
        <String, Object?>{'name': b.name},
      )..moddleParent = ext;
      final nextValues = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        target,
      ];
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    } else {
      target = found;
    }

    modeler.modeling.updateModdleProperties(
      element,
      target,
      useExpression
          ? <String, Object?>{'expression': value, 'string': null, 'stringValue': null}
          : <String, Object?>{'string': value, 'expression': null, 'stringValue': null},
    );
  }

  void _upsertCamundaErrorEventDef(
    DiagramElement element,
    ModdleElement bo,
    ElementTemplateBinding b,
    String? value,
  ) {
    final errs = _findExtensions(bo, 'camunda:ErrorEventDefinition');
    ModdleElement? found;
    for (final e in errs) {
      final errId = (e.get('errorRef') as ModdleElement?)?.get('id');
      if (b.errorRef == null || errId == b.errorRef) {
        found = e;
        break;
      }
    }

    if (value == null) {
      if (found != null) _removeExtInstance(element, bo, found);
      return;
    }

    ModdleElement? errRoot;
    if (b.errorRef != null && modeler.definitions != null) {
      for (final root in modeler.definitions!.rootElements) {
        if (root.instanceOf('bpmn:Error') && root.get('id') == b.errorRef) {
          errRoot = root;
          break;
        }
      }
      if (errRoot == null) {
        errRoot = _factory.create<ModdleElement>(
          'bpmn:Error',
          <String, Object?>{'id': b.errorRef, 'name': b.errorRef},
        )..moddleParent = modeler.definitions;
        modeler.modeling.updateModdleProperties(
          element,
          modeler.definitions!,
          <String, Object?>{
            'rootElements': <Object?>[
              ...modeler.definitions!.rootElements,
              errRoot,
            ],
          },
        );
      }
    }

    if (found == null) {
      final ext = _ensureExtensionElements(element, bo);
      final created = _factory.create<ModdleElement>(
        'camunda:ErrorEventDefinition',
        <String, Object?>{
          'expression': value,
          'errorRef': ?errRoot,
        },
      )..moddleParent = ext;
      final nextValues = <Object?>[
        ...(ext.get('values') as List<Object?>? ?? const []),
        created,
      ];
      modeler.modeling.updateModdleProperties(
        element,
        ext,
        <String, Object?>{'values': nextValues},
      );
    } else {
      modeler.modeling.updateModdleProperties(
        element,
        found,
        <String, Object?>{
          'expression': value,
          'errorRef': ?errRoot,
        },
      );
    }
  }
}
