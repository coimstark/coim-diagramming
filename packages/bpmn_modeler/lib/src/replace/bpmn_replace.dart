import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../modeling/bpmn_element_factory.dart';
import '../modeling/bpmn_factory.dart';
import '../rules/bpmn_rules.dart';
import '../util/di_util.dart';
import '../util/element_size_util.dart';
import '../util/model_util.dart';
import 'moddle_copy.dart';
import 'replace_options.dart';

/// BPMN-specific element morphing service preserving semantic properties,
/// labels, DI colors, connections, and attachers (matching
/// `bpmn-js/lib/features/replace/BpmnReplace.js`).
class BpmnReplace {
  BpmnReplace({
    required this.eventBus,
    required this.bpmnFactory,
    required this.elementFactory,
    required this.moddleCopy,
    required this.modeling,
    required this.rules,
  });

  final EventBus eventBus;
  final BpmnFactory bpmnFactory;
  final BpmnElementFactory elementFactory;
  final ModdleCopy moddleCopy;
  final Modeling modeling;
  final BpmnRules rules;

  static bool _shouldToggleCollapsed(
    DiagramShape element,
    BpmnReplaceTarget targetElement,
  ) {
    final oldCollapsed = element.collapsed;
    final bool targetCollapsed;
    if (targetElement.collapsed != null) {
      targetCollapsed = targetElement.collapsed!;
    } else if (targetElement.isExpanded != null) {
      targetCollapsed = !targetElement.isExpanded!;
    } else {
      targetCollapsed = oldCollapsed;
    }
    return oldCollapsed != targetCollapsed;
  }

  /// Replaces [element] with a new BPMN element described by [targetElement].
  DiagramShape replaceElement(
    DiagramShape element,
    BpmnReplaceTarget targetElement, {
    Map<String, Object?>? hints,
  }) {
    final mutableHints = Map<String, Object?>.of(hints ?? const {});
    final type = targetElement.type;
    final oldBo = getBusinessObject(element)!;

    if (oldBo.moddleType == type &&
        oldBo.instanceOf('bpmn:SubProcess') &&
        _shouldToggleCollapsed(element, targetElement)) {
      modeling.toggleCollapse(element);
      return element;
    }

    var newBo = bpmnFactory.create<ModdleElement>(type);

    final oldDi = getDi(element);
    final newDiAttrs = <String, Object?>{};
    if (type == 'bpmn:ExclusiveGateway') {
      newDiAttrs['isMarkerVisible'] = true;
    }
    if (oldDi != null) {
      for (final prop in const <String>[
        'bioc:fill',
        'bioc:stroke',
        'color:background-color',
        'color:border-color',
        'color',
      ]) {
        final v = oldDi.get(prop);
        if (v != null) newDiAttrs[prop] = v;
      }
      final oldDiLabel = oldDi.get('label');
      if (oldDiLabel is ModdleElement) {
        final labelColor = oldDiLabel.get('color:color');
        if (labelColor is String && labelColor.isNotEmpty) {
          newDiAttrs['__labelColor'] = labelColor;
        }
      }
    }

    if (targetElement.cancelActivity != null) {
      newBo.set('cancelActivity', targetElement.cancelActivity);
    }
    if (targetElement.instantiate != null) {
      newBo.set('instantiate', targetElement.instantiate);
    }
    if (targetElement.eventGatewayType != null) {
      newBo.set('eventGatewayType', targetElement.eventGatewayType);
    }
    if (targetElement.triggeredByEvent != null) {
      newBo.set('triggeredByEvent', targetElement.triggeredByEvent);
    }
    if (targetElement.isInterrupting != null) {
      newBo.set('isInterrupting', targetElement.isInterrupting);
    }

    final elementProps = getModdlePropertyNames(oldBo.moddleDescriptor).toSet();
    final newElementProps = getModdlePropertyNames(
      newBo.moddleDescriptor,
      keepDefaultProperties: true,
    ).toSet();
    final copyProps = elementProps.intersection(newElementProps);

    final filteredProps = copyProps.where((propertyName) {
      if (propertyName == 'eventDefinitions') {
        return targetElement.eventDefinitionType != null &&
            hasEventDefinition(element, targetElement.eventDefinitionType!);
      }
      if (propertyName == 'loopCharacteristics') {
        return !isEventSubProcess(newBo);
      }
      if (newBo.hasProperty(propertyName)) {
        return false;
      }
      if (propertyName == 'processRef' && targetElement.isExpanded == false) {
        return false;
      }
      if (propertyName == 'triggeredByEvent') {
        return false;
      }
      if (propertyName == 'isForCompensation') {
        return !isEventSubProcess(newBo);
      }
      return true;
    }).toList();

    newBo = moddleCopy.copyElement(oldBo, newBo, propertyNames: filteredProps);

    String? newEventDefType;
    Map<String, Object?>? newEventDefAttrs;
    if (targetElement.eventDefinitionType != null &&
        !hasEventDefinition(newBo, targetElement.eventDefinitionType!)) {
      newEventDefType = targetElement.eventDefinitionType;
      newEventDefAttrs = targetElement.eventDefinitionAttrs;
    }

    bool? isExpandedOpt;
    var width = element.width;
    var height = element.height;
    var x = element.x;
    var y = element.y;

    if (oldBo.instanceOf('bpmn:Activity')) {
      if (oldBo.instanceOf('bpmn:SubProcess')) {
        isExpandedOpt = isExpanded(element);
      } else if (targetElement.isExpanded != null) {
        isExpandedOpt = targetElement.isExpanded;
        final defSize = getDefaultBpmnSize(
          newBo,
          null,
        );
        // If expanded SubProcess, use expanded size (350x200).
        final expandedSize = targetElement.isExpanded == true &&
                newBo.instanceOf('bpmn:SubProcess')
            ? defaultSubProcessSize
            : defSize;
        width = expandedSize.width;
        height = expandedSize.height;
        x = element.x - (width - element.width) / 2;
        y = element.y - (height - element.height) / 2;
      }

      if (isExpanded(element) &&
          !oldBo.instanceOf('bpmn:Task') &&
          isExpandedOpt == true) {
        width = element.width;
        height = element.height;
      }
    }

    if (oldBo.instanceOf('bpmn:SubProcess') &&
        !newBo.instanceOf('bpmn:SubProcess')) {
      mutableHints['moveChildren'] = false;
    }

    bool? isHorizontalOpt;
    if (oldBo.instanceOf('bpmn:Participant')) {
      if (targetElement.isExpanded == true) {
        newBo.set('processRef', bpmnFactory.create<ModdleElement>('bpmn:Process'));
      } else {
        mutableHints['moveChildren'] = false;
      }

      final isHorizontalPool = isHorizontal(element);
      isHorizontalOpt = isHorizontalPool;

      final defaultParticipantSize = getDefaultBpmnSize(newBo);
      width = isHorizontalPool ? element.width : defaultParticipantSize.width;
      height = isHorizontalPool ? defaultParticipantSize.height : element.height;
    }

    final isTargetResizable = (newBo.instanceOf('bpmn:SubProcess') &&
            (isExpandedOpt ?? false)) ||
        newBo.instanceOf('bpmn:Lane') ||
        newBo.instanceOf('bpmn:Participant') ||
        newBo.instanceOf('bpmn:TextAnnotation') ||
        newBo.instanceOf('bpmn:Group');
    if (!isTargetResizable) {
      final defSize = getDefaultBpmnSize(newBo);
      width = defSize.width;
      height = defSize.height;
    }

    if (oldBo.get('name') != null) {
      newBo.set('name', oldBo.get('name'));
    }

    if (isAnyBpmn(
          oldBo,
          const <String>[
            'bpmn:ExclusiveGateway',
            'bpmn:InclusiveGateway',
            'bpmn:Activity',
          ],
        ) &&
        isAnyBpmn(
          newBo,
          const <String>[
            'bpmn:ExclusiveGateway',
            'bpmn:InclusiveGateway',
            'bpmn:Activity',
          ],
        )) {
      final defFlow = oldBo.get('default');
      if (defFlow != null) {
        newBo.set('default', defFlow);
      }
    }

    if (type == 'bpmn:DataStoreReference' ||
        type == 'bpmn:DataObjectReference') {
      final defSize = getDefaultBpmnSize(newBo);
      width = defSize.width;
      height = defSize.height;
      x = element.x + (element.width - width) / 2;
    }

    final newShape = elementFactory.createBpmnShape(
      businessObject: newBo,
      x: x.roundToDouble(),
      y: y.roundToDouble(),
      width: width.roundToDouble(),
      height: height.roundToDouble(),
      isExpanded: isExpandedOpt,
      isHorizontal: isHorizontalOpt,
      eventDefinitionType: newEventDefType,
      eventDefinitionAttrs: newEventDefAttrs,
      collapsed: isExpandedOpt != null ? !isExpandedOpt : targetElement.collapsed,
    );

    final newDi = getDi(newShape);
    if (newDi != null) {
      for (final entry in newDiAttrs.entries) {
        if (entry.key == '__labelColor') {
          var lbl = newDi.get('label') as ModdleElement?;
          if (lbl == null) {
            lbl = bpmnFactory.createDiLabel();
            newDi.set('label', lbl);
          }
          lbl.set('color:color', entry.value);
        } else {
          newDi.set(entry.key, entry.value);
        }
      }
    }

    if (targetElement.host != null &&
        !oldBo.instanceOf('bpmn:BoundaryEvent') &&
        newBo.instanceOf('bpmn:BoundaryEvent')) {
      newShape.host = targetElement.host;
    }

    eventBus.fire('replace.start', <String, Object?>{
      'element': element,
      'attrs': targetElement,
      'hints': mutableHints,
    });

    mutableHints['targetElement'] = targetElement;
    mutableHints['preserveCenter'] = false;

    final replaced = modeling.replaceShape(
      element,
      newShape,
      hints: mutableHints,
    );

    eventBus.fire('replace.end', <String, Object?>{
      'element': element,
      'newElement': replaced,
      'hints': mutableHints,
    });

    return replaced;
  }
}
