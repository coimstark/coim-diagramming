import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../modeling/bpmn_factory.dart';
import '../replace/moddle_copy.dart';
import '../util/annotation_util.dart';
import '../util/di_util.dart';
import '../util/drilldown_util.dart';
import '../util/model_util.dart';

/// Detached deep snapshot stored in [CopyDescriptor.businessObject] so repeated
/// pastes or copy-after-delete remain completely independent of live graph
/// instances.
final class BpmnCopySnapshot {
  BpmnCopySnapshot({
    required this.businessObject,
    this.di,
    this.processRef,
    this.categoryValue,
    this.category,
    this.defaultFlowSourceId,
    this.referencedRootElement,
    this.subProcessPlaneParentId,
  });

  final ModdleElement businessObject;
  final ModdleElement? di;
  final ModdleElement? processRef;
  final ModdleElement? categoryValue;
  final ModdleElement? category;
  final String? defaultFlowSourceId;
  final ModdleElement? referencedRootElement;
  final String? subProcessPlaneParentId;
}

/// BPMN-specific copy/paste integration for `diagram_core`'s [CopyPaste]
/// service (matching `bpmn-js/lib/features/copy-paste/BpmnCopyPaste.js`).
///
/// Preserves semantic properties, extension elements/attributes, DI styling,
/// external labels, `default` sequence flows, boundary `attachedToRef`,
/// Participant `processRef`, Group `categoryValueRef`, and root element
/// references (`messageRef`, `errorRef`, `escalationRef`, `signalRef`), while
/// assigning fresh unique BPMN IDs on every paste.
class BpmnCopyPaste {
  BpmnCopyPaste({
    required this.eventBus,
    required this.bpmnFactory,
    required this.moddleCopy,
    required this.moddle,
    required this.elementRegistry,
    required this.getDefinitions,
  }) {
    _registerHooks();
  }

  final EventBus eventBus;
  final BpmnFactory bpmnFactory;
  final ModdleCopy moddleCopy;
  final BpmnModdle moddle;
  final ElementRegistry elementRegistry;
  final BpmnDefinitions? Function() getDefinitions;

  void _registerHooks() {
    // Include connected TextAnnotations and collapsed SubProcess plane children
    // in the copied closure.
    eventBus.on('copyPaste.createTree', (event) {
      final elements =
          (event['elements'] as Iterable?)?.cast<DiagramElement>() ?? const [];
      final enclosed =
          (event['enclosedElements'] as Iterable?)?.cast<DiagramElement>() ??
              elements;
      final extra = event['extraElements'] as List<DiagramElement>?;
      if (extra == null) return null;

      for (final el in enclosed) {
        if (isBpmn(el, 'bpmn:SubProcess')) {
          final annotations = collectElementsAnnotations(<DiagramElement>[el]);
          for (final entry in annotations) {
            extra.add(entry.annotation);
            extra.addAll(entry.associations);
          }
          if (!isExpanded(el)) {
            final plane = elementRegistry.get(getPlaneIdFromShape(el));
            if (plane is DiagramContainer) {
              extra.addAll((plane as DiagramContainer).children);
            }
          }
        }
      }
      return null;
    });

    // Attach JSON-safe metadata for cross-document JSON clipboard export/import
    // and track collapsed SubProcess plane children parented on the plane root.
    eventBus.on('copyPaste.copyElement', (event) {
      final desc = event['descriptor'];
      final el = event['element'];
      final elements =
          (event['elements'] as Iterable?)?.cast<DiagramElement>() ?? const [];
      if (desc is! CopyDescriptor || el is! DiagramElement) return null;

      if (el is DiagramLabel) {
        return null;
      }

      final bo = getBusinessObject(el);
      if (bo == null) return null;

      final di = getDi(el);
      final meta = <String, Object?>{
        'moddleType': bo.moddleType,
        if (bo.get('name') is String) 'name': bo.get('name'),
        if (bo.hasProperty('text') && bo.get('text') is String)
          'text': bo.get('text'),
        if (di != null && di.hasProperty('isExpanded'))
          'isExpanded': di.get('isExpanded'),
        if (di != null && di.hasProperty('isHorizontal'))
          'isHorizontal': di.get('isHorizontal'),
        if (bo.hasProperty('cancelActivity'))
          'cancelActivity': bo.get('cancelActivity'),
        if (bo.hasProperty('isInterrupting'))
          'isInterrupting': bo.get('isInterrupting'),
        if (bo.hasProperty('triggeredByEvent'))
          'triggeredByEvent': bo.get('triggeredByEvent'),
        if (bo.hasProperty('isForCompensation'))
          'isForCompensation': bo.get('isForCompensation'),
        if (bo.hasProperty('associationDirection'))
          'associationDirection': bo.get('associationDirection'),
        if (getEventDefinition(bo) case final ModdleElement def)
          'eventDefinitionType': def.moddleType,
        if (getFillColor(el) case final String fill) 'fill': fill,
        if (getStrokeColor(el) case final String stroke) 'stroke': stroke,
      };
      desc.metadata['bpmnCopy'] = meta;

      final parent = el.parent;
      if (parent != null && isPlane(parent)) {
        final parentShapeId = getShapeIdFromPlane(parent);
        final referenced = elements.any((e) => e.id == parentShapeId);
        if (referenced) {
          desc.metadata['bpmnSubProcessPlaneParentId'] = parentShapeId;
        }
      }
      return null;
    }, priority: 750);

    // Wire labels, collapsed SubProcess plane children, `attachedToRef`,
    // `default` flow references, and root element references during paste.
    eventBus.on('copyPaste.pasteElement', (event) {
      final desc = event['descriptor'];
      final el = event['element'];
      final cache =
          (event['cache'] as Map?)?.cast<String, DiagramElement>() ?? const {};
      if (desc is! CopyDescriptor || el is! DiagramElement) return null;

      if (el is DiagramLabel) {
        final target = el.labelTarget;
        if (target != null) {
          _unclaimTempIds(el);
          el.businessObject = target.businessObject;
          el.di = target.di;
          el.id = '${target.id}_label';
        }
        return null;
      }

      final planeParentId =
          desc.metadata['bpmnSubProcessPlaneParentId'] as String?;
      if (planeParentId != null) {
        final subShape = cache[planeParentId];
        if (subShape is DiagramContainer) {
          el.parent = subShape as DiagramContainer;
          el.hidden = true;
        }
      }
      return null;
    });

    eventBus.on('copyPaste.pasteElements', (event) {
      final descriptors =
          (event['descriptors'] as List?)?.cast<CopyDescriptor>() ?? const [];
      final cache =
          (event['cache'] as Map?)?.cast<String, DiagramElement>() ?? const {};

      for (final d in descriptors) {
        final pastedEl = cache[d.sourceId];
        if (pastedEl == null || pastedEl is DiagramLabel) continue;
        final bo = getBusinessObject(pastedEl);
        if (bo == null) continue;

        final snap = d.businessObject;
        if (snap is BpmnCopySnapshot) {
          if (snap.defaultFlowSourceId != null) {
            final pastedFlow = cache[snap.defaultFlowSourceId!];
            final flowBo = getBusinessObject(pastedFlow);
            if (flowBo != null &&
                bo.moddleDescriptor.propertiesByName.containsKey('default')) {
              bo.set('default', flowBo);
            }
          }
          if (snap.referencedRootElement != null) {
            _attachOrCopyRootElementRef(bo, snap.referencedRootElement!);
          }
        }

        if (pastedEl is DiagramShape &&
            pastedEl.host != null &&
            bo.instanceOf('bpmn:BoundaryEvent')) {
          final hostBo = getBusinessObject(pastedEl.host);
          if (hostBo != null) {
            bo.set('attachedToRef', hostBo);
          }
        }
      }
      return null;
    }, priority: 750);
  }

  ModdleElement _cloneModdle(ModdleElement source, {required bool clone}) {
    final target = clone
        ? moddle.create<ModdleElement>(source.moddleType)
        : bpmnFactory.create<ModdleElement>(source.moddleType);
    final copied = moddleCopy.copyElement(source, target, clone: clone);
    if (!clone) {
      bpmnFactory.ensureId(copied);
    }
    return copied;
  }

  /// Snapshot callback wired into `CopyPaste.businessObjectSnapshotter`.
  Object? snapshot(DiagramElement source) {
    if (source is DiagramLabel) return null;
    final bo = getBusinessObject(source);
    if (bo == null) return null;
    final di = getDi(source);

    final clonedBo = _cloneModdle(bo, clone: true);
    final clonedDi = di != null ? _cloneModdle(di, clone: true) : null;
    clonedDi?.set('bpmnElement', clonedBo);

    ModdleElement? clonedProcessRef;
    if (isBpmn(bo, 'bpmn:Participant')) {
      final procRef = bo.get('processRef');
      if (procRef is ModdleElement) {
        clonedProcessRef = _cloneModdle(procRef, clone: true);
      }
    }

    ModdleElement? clonedCatVal;
    ModdleElement? clonedCat;
    if (isBpmn(bo, 'bpmn:Group')) {
      final catVal = bo.get('categoryValueRef');
      if (catVal is ModdleElement) {
        clonedCatVal = _cloneModdle(catVal, clone: true);
        if (catVal.moddleParent is ModdleElement) {
          clonedCat = _cloneModdle(catVal.moddleParent!, clone: true);
        }
      }
    }

    String? defaultFlowId;
    if (bo.hasProperty('default')) {
      final def = bo.get('default');
      if (def is ModdleElement) {
        defaultFlowId = def.get('id') as String?;
      }
    }

    final rootRef = _getReferencedRootElement(bo);

    return BpmnCopySnapshot(
      businessObject: clonedBo,
      di: clonedDi,
      processRef: clonedProcessRef,
      categoryValue: clonedCatVal,
      category: clonedCat,
      defaultFlowSourceId: defaultFlowId,
      referencedRootElement: rootRef,
    );
  }

  /// Cloner callback wired into `CopyPaste.businessObjectCloner`.
  Object? clone(CopyDescriptor descriptor, DiagramElement newElement) {
    if (descriptor.kind == 'label') return null;

    // Unclaim any temporary IDs allocated when DiagramElementFactory built
    // the shell element before cloner ran.
    _unclaimTempIds(newElement);

    final snap = descriptor.businessObject;
    if (snap is BpmnCopySnapshot) {
      final newBo = _cloneWithoutId(snap.businessObject);
      final newDi = snap.di != null
          ? _cloneWithoutId(snap.di!)
          : (newBo.instanceOf('bpmn:SequenceFlow') ||
                  newBo.instanceOf('bpmn:MessageFlow') ||
                  newBo.instanceOf('bpmn:Association') ||
                  newBo.instanceOf('bpmn:DataAssociation')
              ? bpmnFactory.createDiEdge(newBo)
              : bpmnFactory.createDiShape(newBo));

      newDi.set('bpmnElement', newBo);
      if (newBo.moddleDescriptor.propertiesByName.containsKey('name') &&
          snap.businessObject.get('name') != null) {
        newBo.set('name', snap.businessObject.get('name'));
      }
      if (newDi.moddleDescriptor.propertiesByName.containsKey('isExpanded') &&
          snap.di?.hasProperty('isExpanded') == true) {
        newDi.set('isExpanded', snap.di!.get('isExpanded'));
      }
      if (snap.processRef != null &&
          newBo.moddleDescriptor.propertiesByName.containsKey('processRef')) {
        final procCopy = _cloneWithoutId(snap.processRef!);
        newBo.set('processRef', procCopy);
      }
      if (snap.categoryValue != null &&
          newBo.moddleDescriptor.propertiesByName
              .containsKey('categoryValueRef')) {
        final catValCopy = _cloneWithoutId(snap.categoryValue!);
        if (snap.category != null) {
          final catCopy = _cloneWithoutId(snap.category!);
          catValCopy.moddleParent = catCopy;
          (catCopy.get('categoryValue') as List<Object?>).add(catValCopy);
        }
        newBo.set('categoryValueRef', catValCopy);
      }

      final newId = newBo.get('id') as String?;
      if (newId != null && newId.isNotEmpty) {
        newElement.id = newId;
      }
      newElement.di = newDi;
      return newBo;
    }

    // Fallback for JSON-imported cross-document descriptors.
    final meta = descriptor.metadata['bpmnCopy'];
    if (meta is Map) {
      final type = (meta['moddleType'] as String?) ?? descriptor.type;
      final newBo = bpmnFactory.create<ModdleElement>(type);
      final newDi = descriptor.kind == 'connection'
          ? bpmnFactory.createDiEdge(newBo)
          : bpmnFactory.createDiShape(newBo);
      final boProps = newBo.moddleDescriptor.propertiesByName;
      final diProps = newDi.moddleDescriptor.propertiesByName;
      if (meta['name'] is String && boProps.containsKey('name')) {
        newBo.set('name', meta['name']);
      }
      if (meta['text'] is String && boProps.containsKey('text')) {
        newBo.set('text', meta['text']);
      }
      if (meta['isExpanded'] is bool && diProps.containsKey('isExpanded')) {
        newDi.set('isExpanded', meta['isExpanded']);
      }
      if (meta['isHorizontal'] is bool && diProps.containsKey('isHorizontal')) {
        newDi.set('isHorizontal', meta['isHorizontal']);
      }
      if (meta['cancelActivity'] is bool &&
          boProps.containsKey('cancelActivity')) {
        newBo.set('cancelActivity', meta['cancelActivity']);
      }
      if (meta['isInterrupting'] is bool &&
          boProps.containsKey('isInterrupting')) {
        newBo.set('isInterrupting', meta['isInterrupting']);
      }
      if (meta['triggeredByEvent'] is bool &&
          boProps.containsKey('triggeredByEvent')) {
        newBo.set('triggeredByEvent', meta['triggeredByEvent']);
      }
      if (meta['isForCompensation'] is bool &&
          boProps.containsKey('isForCompensation')) {
        newBo.set('isForCompensation', meta['isForCompensation']);
      }
      if (meta['associationDirection'] is String &&
          boProps.containsKey('associationDirection')) {
        newBo.set('associationDirection', meta['associationDirection']);
      }
      if (meta['eventDefinitionType'] is String &&
          boProps.containsKey('eventDefinitions')) {
        final def = bpmnFactory.create<ModdleElement>(
          meta['eventDefinitionType'] as String,
        );
        def.moddleParent = newBo;
        (newBo.get('eventDefinitions') as List<Object?>).add(def);
      }
      if (newBo.instanceOf('bpmn:Participant') &&
          meta['isExpanded'] != false) {
        newBo.set('processRef', bpmnFactory.create<ModdleElement>('bpmn:Process'));
      }
      if (meta['fill'] is String) {
        newDi.set('color:background-color', meta['fill']);
        newDi.set('bioc:fill', meta['fill']);
      }
      if (meta['stroke'] is String) {
        newDi.set('color:border-color', meta['stroke']);
        newDi.set('bioc:stroke', meta['stroke']);
      }
      final newId = newBo.get('id') as String?;
      if (newId != null && newId.isNotEmpty) {
        newElement.id = newId;
      }
      newElement.di = newDi;
      return newBo;
    }

    return newElement.businessObject;
  }

  ModdleElement _cloneWithoutId(ModdleElement source) {
    final target = bpmnFactory.create<ModdleElement>(source.moddleType);
    final freshId = target.get('id');
    // Unclaim freshId temporarily? Actually keep freshId if not already used,
    // and ensure `id` isn't overwritten by source's ID when copyElement runs
    // (copyElement copies with clone: false, and since source's ID may not be
    // claimed if deleted in a cut, filter `'id'` out so paste always gets a
    // clean generated ID!).
    final props = getModdlePropertyNames(source.moddleDescriptor)
        .where((p) => p != 'id')
        .toList();
    moddleCopy.copyElement(source, target, propertyNames: props, clone: false);
    if (freshId is String && target.get('id') == null) {
      target.set('id', freshId);
    }
    bpmnFactory.ensureId(target);
    return target;
  }

  void _unclaimTempIds(DiagramElement element) {
    final tempBo = getBusinessObject(element);
    final tempBoId = tempBo?.get('id');
    if (tempBoId is String && identical(moddle.ids[tempBoId], tempBo)) {
      moddle.ids.unclaim(tempBoId);
    }
    final tempDi = getDi(element);
    final tempDiId = tempDi?.get('id');
    if (tempDiId is String && identical(moddle.ids[tempDiId], tempDi)) {
      moddle.ids.unclaim(tempDiId);
    }
  }

  static String? _rootRefPropName(ModdleElement eventDef) {
    if (eventDef.instanceOf('bpmn:ErrorEventDefinition')) return 'errorRef';
    if (eventDef.instanceOf('bpmn:EscalationEventDefinition')) {
      return 'escalationRef';
    }
    if (eventDef.instanceOf('bpmn:MessageEventDefinition')) return 'messageRef';
    if (eventDef.instanceOf('bpmn:SignalEventDefinition')) return 'signalRef';
    return null;
  }

  static ModdleElement? _getReferencedRootElement(ModdleElement bo) {
    if (bo.instanceOf('bpmn:ReceiveTask') || bo.instanceOf('bpmn:SendTask')) {
      final ref = bo.get('messageRef');
      return ref is ModdleElement ? ref : null;
    }
    final def = getEventDefinition(bo);
    if (def == null) return null;
    final propName = _rootRefPropName(def);
    if (propName == null) return null;
    final ref = def.get(propName);
    return ref is ModdleElement ? ref : null;
  }

  void _attachOrCopyRootElementRef(
    ModdleElement targetBo,
    ModdleElement referencedRoot,
  ) {
    final defs = getDefinitions();
    if (defs == null) return;
    final refId = referencedRoot.get('id') as String?;
    var resolved = defs.rootElements.cast<ModdleElement?>().firstWhere(
          (re) => refId != null && re?.get('id') == refId,
          orElse: () => null,
        );
    if (resolved == null) {
      resolved = _cloneModdle(referencedRoot, clone: true);
      final clonedId = resolved.get('id') as String?;
      if (clonedId == null || moddle.ids.assigned(clonedId)) {
        resolved = _cloneWithoutId(referencedRoot);
      }
      if (resolved is BpmnRootElement) {
        resolved.moddleParent = defs;
        defs.rootElements.add(resolved);
      } else {
        (defs.get('rootElements') as List<Object?>).add(resolved);
        resolved.moddleParent = defs;
      }
    }

    if (targetBo.instanceOf('bpmn:ReceiveTask') ||
        targetBo.instanceOf('bpmn:SendTask')) {
      targetBo.set('messageRef', resolved);
      return;
    }
    final def = getEventDefinition(targetBo);
    if (def == null) return;
    final propName = _rootRefPropName(def);
    if (propName != null) {
      def.set(propName, resolved);
    }
  }
}
