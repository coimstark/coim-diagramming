import 'dart:math' as math;

import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:diagram_core/diagram_core.dart';

import '../replace/bpmn_replace.dart';
import '../replace/replace_options.dart';
import '../rules/bpmn_rules.dart';
import '../util/annotation_util.dart';
import '../util/choreography_util.dart';
import '../util/di_util.dart';
import '../util/drilldown_util.dart';
import '../util/element_size_util.dart';
import '../util/label_util.dart';
import '../util/model_util.dart';
import 'bpmn_commands.dart';
import 'bpmn_element_factory.dart';
import 'bpmn_factory.dart';
import 'bpmn_modeling.dart';

const int _highPriority = 2000;
const int _midHighPriority = 1500;
const int _mediumPriority = 600;
const int _lowerPriority = 500;

/// Minimum resize dimensions matching `bpmn-js/lib/features/modeling/behavior/ResizeBehavior.js`.
const BpmnDimensions groupMinDimensions = (width: 140, height: 120);
const BpmnDimensions laneMinDimensions = (width: 300, height: 60);
const BpmnDimensions verticalLaneMinDimensions = (width: 60, height: 300);
const BpmnDimensions participantMinDimensions = (width: 300, height: 150);
const BpmnDimensions verticalParticipantMinDimensions =
    (width: 150, height: 300);
const BpmnDimensions subProcessMinDimensions = (width: 140, height: 120);
const BpmnDimensions textAnnotationMinDimensions = (width: 100, height: 40);

/// Boundary constraints computed for Participant/Lane resize operations.
final class BpmnResizeConstraints {
  const BpmnResizeConstraints({
    required this.min,
    required this.max,
  });

  final ({double? top, double? right, double? bottom, double? left}) min;
  final ({double? top, double? right, double? bottom, double? left}) max;
}

/// Computes Participant / Lane resize TRBL bounds constraints (porting
/// `bpmn-js/lib/features/modeling/behavior/ResizeBehavior#getParticipantResizeConstraints`).
BpmnResizeConstraints getParticipantResizeConstraints(
  DiagramShape laneShape,
  String resizeDirection, {
  bool balanced = false,
}) {
  final lanesRoot = getLanesRoot(laneShape);
  var isFirst = true;
  var isLast = true;
  final allLanes = collectLanes(lanesRoot, <DiagramShape>[lanesRoot]);

  final laneBounds = laneShape.bounds;
  final isHorizontalLane = isHorizontal(laneShape);
  final minDim =
      isHorizontalLane ? laneMinDimensions : verticalLaneMinDimensions;

  double? minTop, minRight, minBottom, minLeft;
  double? maxTop, maxRight, maxBottom, maxLeft;

  double? chooseMin(double? cur, double v) =>
      cur == null ? v : math.min(cur, v);
  double? chooseMax(double? cur, double v) =>
      cur == null ? v : math.max(cur, v);

  if (resizeDirection.contains('n')) {
    minTop = laneBounds.bottom - minDim.height;
  } else if (resizeDirection.contains('e')) {
    minRight = laneBounds.left + minDim.width;
  } else if (resizeDirection.contains('s')) {
    minBottom = laneBounds.top + minDim.height;
  } else if (resizeDirection.contains('w')) {
    minLeft = laneBounds.right - minDim.width;
  }

  for (final other in allLanes) {
    final ob = other.bounds;
    if (isHorizontalLane) {
      if (ob.top < laneBounds.top - 10) isFirst = false;
      if (ob.bottom > laneBounds.bottom + 10) isLast = false;
    } else {
      if (ob.left < laneBounds.left - 10) isFirst = false;
      if (ob.right > laneBounds.right + 10) isLast = false;
    }

    if (resizeDirection.contains('n')) {
      if (balanced && (laneBounds.top - ob.bottom).abs() < 10) {
        maxTop = chooseMax(maxTop, ob.top + minDim.height);
      }
      if ((laneBounds.top - ob.top).abs() < 5) {
        minTop = chooseMin(minTop, ob.bottom - minDim.height);
      }
    }
    if (resizeDirection.contains('e')) {
      if (balanced && (laneBounds.right - ob.left).abs() < 10) {
        minRight = chooseMin(minRight, ob.right - minDim.width);
      }
      if ((laneBounds.right - ob.right).abs() < 5) {
        maxRight = chooseMax(maxRight, ob.left + minDim.width);
      }
    }
    if (resizeDirection.contains('s')) {
      if (balanced && (laneBounds.bottom - ob.top).abs() < 10) {
        minBottom = chooseMin(minBottom, ob.bottom - minDim.height);
      }
      if ((laneBounds.bottom - ob.bottom).abs() < 5) {
        maxBottom = chooseMax(maxBottom, ob.top + minDim.height);
      }
    }
    if (resizeDirection.contains('w')) {
      if (balanced && (laneBounds.left - ob.right).abs() < 10) {
        maxLeft = chooseMax(maxLeft, ob.left + minDim.width);
      }
      if ((laneBounds.left - ob.left).abs() < 5) {
        minLeft = chooseMin(minLeft, ob.right - minDim.width);
      }
    }
  }

  final padding = isHorizontalLane
      ? (top: 20.0, left: 50.0, right: 20.0, bottom: 20.0)
      : (top: 50.0, left: 20.0, right: 20.0, bottom: 20.0);

  for (final child in lanesRoot.children) {
    if (child is! DiagramShape || child.hidden) continue;
    if (!isAnyBpmn(child, const <String>['bpmn:FlowElement', 'bpmn:Artifact'])) {
      continue;
    }
    final b = child.bounds;
    if (resizeDirection.contains('n') && (!isHorizontalLane || isFirst)) {
      minTop = chooseMin(minTop, b.top - padding.top);
    }
    if (resizeDirection.contains('e') && (isHorizontalLane || isLast)) {
      maxRight = chooseMax(maxRight, b.right + padding.right);
    }
    if (resizeDirection.contains('s') && (!isHorizontalLane || isLast)) {
      maxBottom = chooseMax(maxBottom, b.bottom + padding.bottom);
    }
    if (resizeDirection.contains('w') && (isHorizontalLane || isFirst)) {
      minLeft = chooseMin(minLeft, b.left - padding.left);
    }
  }

  return BpmnResizeConstraints(
    min: (top: minTop, right: minRight, bottom: minBottom, left: minLeft),
    max: (top: maxTop, right: maxRight, bottom: maxBottom, left: maxLeft),
  );
}

/// BPMN container auto-resize policy matching
/// `bpmn-js/lib/features/auto-resize/BpmnAutoResizeProvider.js`.
class BpmnAutoResizeProvider extends AutoResizeProvider {
  @override
  bool canResize(List<DiagramElement> elements, DiagramShape target) {
    final di = getDi(target);
    if (di != null && di.instanceOf('bpmndi:BPMNPlane')) {
      return false;
    }

    if (!isAnyBpmn(
      target,
      const <String>['bpmn:Participant', 'bpmn:Lane', 'bpmn:SubProcess'],
    )) {
      return false;
    }

    for (final element in elements) {
      if (isBpmn(element, 'bpmn:Lane') || element.isLabel) {
        return false;
      }
    }
    return true;
  }
}

/// Installs all core BPMN semantic/graphical behavior interceptors onto
/// [eventBus] and [modeling].
List<CommandInterceptor> registerBpmnBehaviors({
  required EventBus eventBus,
  required DiagramCanvas canvas,
  required ElementRegistry elementRegistry,
  required BpmnFactory bpmnFactory,
  required BpmnElementFactory elementFactory,
  required BpmnRules rules,
  required BpmnModeling modeling,
  required BpmnReplace bpmnReplace,
  required BpmnModdle moddle,
  BpmnDefinitions? Function()? getDefinitions,
}) {
  BpmnDefinitions? resolveDefinitions([ModdleElement? fallbackEl]) {
    final defs = getDefinitions?.call();
    if (defs != null) return defs;
    final found = _findDefinitions(fallbackEl) ??
        _findDefinitions(getBusinessObject(canvas.rootElement));
    return found is BpmnDefinitions ? found : null;
  }

  return <CommandInterceptor>[
    _CreateParticipantBehavior(
      eventBus: eventBus,
      canvas: canvas,
      modeling: modeling,
    ),
    _RemoveParticipantBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _CreateBehavior(eventBus: eventBus),
    _AppendBehavior(eventBus: eventBus),
    _LabelBehavior(
      eventBus: eventBus,
      modeling: modeling,
      elementRegistry: elementRegistry,
    ),
    _AdaptiveLabelPositioningBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _DropOnFlowBehavior(
      eventBus: eventBus,
      rules: rules,
      modeling: modeling,
    ),
    _AttachEventBehavior(
      eventBus: eventBus,
      bpmnReplace: bpmnReplace,
    ),
    _DetachEventBehavior(
      eventBus: eventBus,
      bpmnReplace: bpmnReplace,
    ),
    _UnsetDefaultFlowBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _UpdateFlowNodeRefsBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _DeleteLaneBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _SubProcessStartEventBehavior(
      eventBus: eventBus,
      modeling: modeling,
      elementFactory: elementFactory,
    ),
    _SubProcessPlaneBehavior(
      eventBus: eventBus,
      canvas: canvas,
      elementRegistry: elementRegistry,
      elementFactory: elementFactory,
      bpmnFactory: bpmnFactory,
      modeling: modeling,
      resolveDefinitions: resolveDefinitions,
    ),
    _ToggleCollapseConnectionBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _ToggleElementCollapseBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _CreateDataObjectBehavior(
      eventBus: eventBus,
      bpmnFactory: bpmnFactory,
    ),
    _DataInputAssociationBehavior(
      eventBus: eventBus,
      bpmnFactory: bpmnFactory,
    ),
    _DataStoreBehavior(
      eventBus: eventBus,
      canvas: canvas,
      commandStack: modeling.commandStack,
      elementRegistry: elementRegistry,
      modeling: modeling,
    ),
    _GroupBehavior(
      eventBus: eventBus,
      bpmnFactory: bpmnFactory,
    ),
    _UpdateCategoryValueRefsBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _CategoryRootElementReferenceBehavior(
      eventBus: eventBus,
      elementRegistry: elementRegistry,
      resolveDefinitions: resolveDefinitions,
    ),
    _RootElementReferenceBehavior(
      eventBus: eventBus,
      resolveDefinitions: resolveDefinitions,
    ),
    _ReplaceElementBehavior(
      eventBus: eventBus,
      rules: rules,
      elementRegistry: elementRegistry,
      bpmnReplace: bpmnReplace,
    ),
    _NonInterruptingBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _ReplaceConnectionBehavior(
      eventBus: eventBus,
      rules: rules,
      modeling: modeling,
    ),
    _EventBasedGatewayBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _BoundaryEventBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _MessageFlowBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _RemoveElementBehavior(
      eventBus: eventBus,
      rules: rules,
      modeling: modeling,
    ),
    _ArtifactBehavior(
      eventBus: eventBus,
      canvas: canvas,
    ),
    _AssociationBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _LayoutConnectionBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _RemoveEmbeddedLabelBoundsBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _ResizeBehavior(eventBus: eventBus),
    _ResizeLaneBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _TextAnnotationBehavior(eventBus: eventBus),
    _SpaceToolBehavior(eventBus: eventBus),
    _FixHoverBehavior(
      eventBus: eventBus,
      canvas: canvas,
    ),
    _ChoreographyBandsBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _ImportDockingFix(eventBus: eventBus),
    _IsHorizontalFix(eventBus: eventBus),
    _SetCompensationActivityAfterPasteBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
    _UnclaimIdBehavior(
      eventBus: eventBus,
      canvas: canvas,
      moddle: moddle,
      modeling: modeling,
    ),
    _CompensateBoundaryEventBehavior(
      eventBus: eventBus,
      modeling: modeling,
    ),
  ];
}

// ---------------------------------------------------------------------------
// 1. CreateParticipantBehavior & RemoveParticipantBehavior
// ---------------------------------------------------------------------------

final class _CreateParticipantBehavior extends CommandInterceptor {
  _CreateParticipantBehavior({
    required EventBus eventBus,
    required this.canvas,
    required this.modeling,
  }) : super(eventBus) {
    DiagramRoot getOrCreateCollaboration() {
      final root = canvas.rootElement;
      if (root != null && isBpmn(root, 'bpmn:Collaboration')) {
        return root;
      }
      return modeling.makeCollaboration();
    }

    preExecute(const <String>['elements.create'], (cmd, context, _) {
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      final parent = context['parent'] as DiagramElement?;
      final participant = elements.cast<DiagramElement?>().firstWhere(
            (e) => e != null && isBpmn(e, 'bpmn:Participant'),
            orElse: () => null,
          );
      if (participant != null && parent != null && isBpmn(parent, 'bpmn:Process')) {
        context['parent'] = getOrCreateCollaboration();
        final hints = Map<String, Object?>.of(
          context['hints'] as Map<String, Object?>? ?? const {},
        );
        hints['participant'] = participant;
        hints['process'] = parent;
        hints['processRef'] = getBusinessObject(participant)?.get('processRef');
        context['hints'] = hints;
      }
    }, priority: _highPriority);

    preExecute(const <String>['shape.create'], (cmd, context, _) {
      final parent = context['parent'] as DiagramElement?;
      final shape = context['shape'] as DiagramShape;
      if (isBpmn(shape, 'bpmn:Participant') &&
          parent != null &&
          isBpmn(parent, 'bpmn:Process')) {
        context['parent'] = getOrCreateCollaboration();
        context['process'] = parent;
        context['processRef'] = getBusinessObject(shape)?.get('processRef');
      }
    }, priority: _highPriority);

    execute(const <String>['shape.create'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      final process = (context['process'] ?? hints['process']) as DiagramContainer?;
      final shape = context['shape'] as DiagramShape;
      final participant = hints['participant'] as DiagramElement?;

      if (process != null &&
          (participant == null || identical(shape, participant))) {
        final procBo = getBusinessObject(process);
        final shapeBo = getBusinessObject(shape);
        shapeBo?.set('processRef', procBo);
        if (procBo != null) {
          final defs = _findDefinitions(procBo);
          final rootElements = defs?.get('rootElements') as List<Object?>?;
          if (rootElements != null && !rootElements.contains(procBo)) {
            rootElements.add(procBo);
          }
          if (defs != null) procBo.moddleParent = defs;
        }
      }
    }, priority: _highPriority);

    revert(const <String>['shape.create'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      final process = (context['process'] ?? hints['process']) as DiagramContainer?;
      final processRef = context['processRef'] ?? hints['processRef'];
      final shape = context['shape'] as DiagramShape;
      final participant = hints['participant'] as DiagramElement?;

      if (process != null &&
          (participant == null || identical(shape, participant))) {
        getBusinessObject(shape)?.set('processRef', processRef);
      }
    }, priority: _highPriority);

    postExecute(const <String>['shape.create'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      final process = (context['process'] ?? hints['process']) as DiagramContainer?;
      final shape = context['shape'] as DiagramShape;
      final participant = hints['participant'] as DiagramElement?;

      if (process != null) {
        final children = List<DiagramElement>.of(process.children);
        if (participant == null) {
          modeling.moveElements(children, DiagramPoint.zero, newParent: shape);
        } else if (identical(shape, participant)) {
          modeling.moveElements(
            children,
            DiagramPoint.zero,
            newParent: participant as DiagramContainer,
          );
        }
      }
    }, priority: _highPriority);
  }

  final DiagramCanvas canvas;
  final BpmnModeling modeling;
}

final class _RemoveParticipantBehavior extends CommandInterceptor {
  _RemoveParticipantBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    preExecute(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final parent = shape.parent;
      if (isBpmn(shape, 'bpmn:Participant') && parent != null) {
        context['collaborationRoot'] = parent;
      }
    }, priority: _highPriority);

    postExecute(const <String>['shape.delete'], (cmd, context, _) {
      final collaborationRoot = context['collaborationRoot'] as DiagramContainer?;
      if (collaborationRoot == null) return;
      final bo = getBusinessObject(collaborationRoot);
      final participants = bo?.get('participants') as List<Object?>? ?? const [];
      if (participants.isEmpty) {
        final process = modeling.makeProcess();
        final children = List<DiagramElement>.of(collaborationRoot.children);
        if (children.isNotEmpty) {
          modeling.moveElements(children, DiagramPoint.zero, newParent: process);
        }
      }
    }, priority: _highPriority);
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 2. CreateBehavior & AppendBehavior
// ---------------------------------------------------------------------------

final class _CreateBehavior extends CommandInterceptor {
  _CreateBehavior({required EventBus eventBus}) : super(eventBus) {
    preExecute(const <String>['shape.create'], (cmd, context, _) {
      final parent = context['parent'] as DiagramElement?;
      final shape = context['shape'] as DiagramShape?;
      if (parent != null &&
          shape != null &&
          isBpmn(parent, 'bpmn:Lane') &&
          !isBpmn(shape, 'bpmn:Lane')) {
        context['parent'] = getBpmnParentByType(parent, 'bpmn:Participant') ??
            getBpmnParentByType(parent, 'bpmn:Process') ??
            getBpmnParentByType(parent, 'bpmn:SubProcess') ??
            parent;
      }
    }, priority: _midHighPriority);
  }
}

final class _AppendBehavior extends CommandInterceptor {
  _AppendBehavior({required EventBus eventBus}) : super(eventBus) {
    preExecute(const <String>['shape.append'], (cmd, context, _) {
      if (context['position'] != null) return;
      final source = context['source'] as DiagramShape?;
      final shape = context['shape'] as DiagramShape?;
      if (source == null || shape == null) return;
      if (isBpmn(shape, 'bpmn:TextAnnotation')) {
        context['position'] = DiagramPoint(
          (source.x + source.width / 2 + 75).roundToDouble(),
          (source.y - 50 - shape.height / 2).roundToDouble(),
        );
      } else {
        context['position'] = DiagramPoint(
          (source.x + source.width + 80 + shape.width / 2).roundToDouble(),
          (source.y + source.height / 2).roundToDouble(),
        );
      }
    });
  }
}

// ---------------------------------------------------------------------------
// 3. LabelBehavior & AdaptiveLabelPositioningBehavior
// ---------------------------------------------------------------------------

final class _LabelBehavior extends CommandInterceptor {
  _LabelBehavior({
    required EventBus eventBus,
    required this.modeling,
    required this.elementRegistry,
  }) : super(eventBus) {
    void onPropertyUpdate(CommandContext context) {
      final element = context['element'] as DiagramElement?;
      final properties = context['properties'] as Map<String, Object?>? ?? const {};
      if (element == null) return;

      if (properties.containsKey('name')) {
        modeling.updateLabel(element, properties['name'] as String?);
      }
      if (properties.containsKey('text') &&
          isBpmn(element, 'bpmn:TextAnnotation')) {
        modeling.updateLabel(element, properties['text'] as String?);
      }
    }

    postExecute(const <String>['element.updateProperties'], (cmd, context, _) {
      onPropertyUpdate(context);
    });

    postExecute(
      const <String>['element.updateModdleProperties'],
      (cmd, context, _) {
        final element = context['element'] as DiagramElement?;
        final moddleElement = context['moddleElement'] as ModdleElement?;
        final properties =
            context['properties'] as Map<String, Object?>? ?? const {};
        if (element != null &&
            identical(getBusinessObject(element), moddleElement)) {
          onPropertyUpdate(context);
          return;
        }
        if (moddleElement != null &&
            moddleElement.instanceOf('bpmn:CategoryValue') &&
            properties.containsKey('value')) {
          final group = element ??
              elementRegistry.getAll().cast<DiagramElement?>().firstWhere(
                    (el) =>
                        el != null &&
                        !el.isLabel &&
                        isBpmn(el, 'bpmn:Group') &&
                        identical(
                          getBusinessObject(el)?.get('categoryValueRef'),
                          moddleElement,
                        ),
                    orElse: () => null,
                  );
          if (group != null) {
            modeling.updateLabel(group, properties['value'] as String?);
          }
        }
      },
    );

    postExecute(
      const <String>['shape.create', 'connection.create'],
      (cmd, context, _) {
        final hints = context['hints'] as Map<String, Object?>? ?? const {};
        if (hints['createElementsBehavior'] == false) return;
        final element =
            (context['shape'] ?? context['connection']) as DiagramElement;
        if (element.isLabel || !isLabelExternal(element)) return;
        final text = getLabel(element);
        if (text.isEmpty) return;
        modeling.updateLabel(element, text);
      },
    );

    postExecute(const <String>['shape.delete'], (cmd, context, _) {
      final labelTarget = context['labelTarget'] as DiagramElement?;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (labelTarget != null && hints['unsetLabel'] != false) {
        modeling.updateLabel(
          labelTarget,
          null,
          hints: const <String, Object?>{'removeShape': false},
        );
      }
    });

    preExecute(const <String>['elements.move'], (cmd, context, _) {
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final movedShapes = getClosure(shapes).allShapes;

      bool isMoved(DiagramElement? shape) {
        if (shape == null) return false;
        if (movedShapes.contains(shape)) return true;
        if (shape is DiagramShape &&
            shape.host != null &&
            movedShapes.contains(shape.host)) {
          return true;
        }
        return false;
      }

      context['shapes'] = shapes.where((shape) {
        if (shape is! DiagramLabel) return true;
        final target = shape.labelTarget;
        if (target is DiagramConnection && target.waypoints.isNotEmpty) {
          return isMoved(target.source) == isMoved(target.target);
        }
        return true;
      }).toList();
    });

    postExecute(
      const <String>['connection.layout', 'connection.updateWaypoints'],
      (cmd, context, _) {
        final hints = context['hints'] as Map<String, Object?>? ?? const {};
        if (hints['labelBehavior'] == false) return;
        final connection = context['connection'] as DiagramConnection;
        final label = connection.label;
        if (label == null || label.parent == null) return;

        final oldWaypoints = context['oldWaypoints'] as List<DiagramPoint>?;
        final newWaypoints =
            context['newWaypoints'] as List<DiagramPoint>? ??
                connection.waypoints;
        if (oldWaypoints == null ||
            oldWaypoints.length < 2 ||
            newWaypoints.length < 2) {
          return;
        }
        final oldMid = getFlowLabelPosition(oldWaypoints);
        final newMid = getFlowLabelPosition(newWaypoints);
        final delta = (newMid - oldMid).round();
        if (delta.x != 0 || delta.y != 0) {
          modeling.moveShape(label, delta);
        }
      },
    );

    postExecute(const <String>['shape.replace'], (cmd, context, _) {
      final newShape = context['newShape'] as DiagramShape;
      final oldShape = context['oldShape'] as DiagramShape;
      if (isLabelExternal(newShape) &&
          oldShape.label != null &&
          newShape.label != null) {
        newShape.label!.x = oldShape.label!.x;
        newShape.label!.y = oldShape.label!.y;
      }
    });

    postExecute(const <String>['shape.resize'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final oldBounds = context['oldBounds'] as DiagramRect?;
      final newBounds = context['newBounds'] as DiagramRect?;
      final label = shape.label;
      if (label == null || oldBounds == null || newBounds == null) return;

      final dx = (newBounds.mid.x - oldBounds.mid.x).roundToDouble();
      final dy = (newBounds.bottom - oldBounds.bottom).roundToDouble();
      if (dx != 0 || dy != 0) {
        modeling.moveShape(label, DiagramPoint(dx, dy));
      }
    });
  }

  final BpmnModeling modeling;
  final ElementRegistry elementRegistry;
}

final class _AdaptiveLabelPositioningBehavior extends CommandInterceptor {
  _AdaptiveLabelPositioningBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    const alignments = <String>['top', 'bottom', 'left', 'right'];
    const elementLabelDistance = 10.0;

    String approximateOrientation(DiagramPoint p0, DiagramPoint p1) {
      return getOrientation(
        DiagramRect(p1.x, p1.y, 0, 0),
        DiagramRect(p0.x, p0.y, 0, 0),
        paddingX: 5,
        paddingY: 5,
      ).label;
    }

    List<String> getTakenHostAlignments(DiagramShape element) {
      final host = element.host;
      if (host == null) return const <String>[];
      final m = element.mid;
      final hostOrientation = getOrientation(
        DiagramRect(m.x, m.y, 0, 0),
        host.bounds,
      ).label;
      final freeAlignments = hostOrientation.contains('-')
          ? hostOrientation.split('-')
          : <String>[hostOrientation];
      return alignments
          .where((a) => !freeAlignments.contains(a))
          .toList();
    }

    List<String> getTakenConnectionAlignments(DiagramElement element) {
      final elementMid = element.mid;
      final points = <DiagramPoint>[
        for (final c in element.incoming)
          if (c.waypoints.length >= 2) c.waypoints[c.waypoints.length - 2],
        for (final c in element.outgoing)
          if (c.waypoints.length >= 2) c.waypoints[1],
      ];
      return points.map((pt) => approximateOrientation(elementMid, pt)).toList();
    }

    String? getOptimalPosition(DiagramShape element) {
      final label = element.label;
      if (label == null) return null;
      final labelOrientation = approximateOrientation(element.mid, label.mid);
      if (!alignments.contains(labelOrientation)) return null;

      final taken = <String>[
        ...getTakenConnectionAlignments(element),
        ...getTakenHostAlignments(element),
      ];
      final free = alignments.where((a) => !taken.contains(a)).toList();
      if (free.contains(labelOrientation)) {
        if (getOrientation(label.bounds, element.bounds) !=
            RelativeOrientation.intersect) {
          return null;
        }
        return labelOrientation;
      }
      return free.isNotEmpty ? free.first : null;
    }

    void checkLabelAdjustment(DiagramElement? element) {
      if (element == null || element is DiagramConnection) return;
      if (!hasExternalLabel(element) || isBpmn(element, 'bpmn:Group')) return;
      if (element is! DiagramShape) return;
      final label = element.label;
      if (label == null || label.parent == null) return;

      final optimal = getOptimalPosition(element);
      if (optimal == null) return;

      final elementMid = element.mid;
      final b = element.bounds;
      final DiagramPoint newLabelMid = switch (optimal) {
        'top' => DiagramPoint(
            elementMid.x,
            b.top - elementLabelDistance - label.height / 2,
          ),
        'left' => DiagramPoint(
            b.left - elementLabelDistance - label.width / 2,
            elementMid.y,
          ),
        'bottom' => DiagramPoint(
            elementMid.x,
            b.bottom + elementLabelDistance + label.height / 2,
          ),
        'right' => DiagramPoint(
            b.right + elementLabelDistance + label.width / 2,
            elementMid.y,
          ),
        _ => label.mid,
      };
      final delta = (newLabelMid - label.mid).round();
      if (delta.x != 0 || delta.y != 0) {
        modeling.moveShape(label, delta);
      }
    }

    postExecuted(
      const <String>[
        'connection.create',
        'connection.layout',
        'connection.updateWaypoints',
      ],
      (cmd, context, _) {
        final hints = context['hints'] as Map<String, Object?>? ?? const {};
        if (hints['createElementsBehavior'] == false) return;
        final conn = context['connection'] as DiagramConnection?;
        if (conn == null) return;
        checkLabelAdjustment(conn.source);
        checkLabelAdjustment(conn.target);
      },
    );

    postExecuted(const <String>['label.create'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (hints['createElementsBehavior'] == false) return;
      final label = context['shape'] as DiagramLabel?;
      checkLabelAdjustment(label?.labelTarget);
    });

    postExecuted(const <String>['elements.create'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (hints['createElementsBehavior'] == false) return;
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      for (final el in elements) {
        checkLabelAdjustment(el);
      }
    });
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 4. DropOnFlowBehavior
// ---------------------------------------------------------------------------

final class _DropOnFlowBehavior extends CommandInterceptor {
  _DropOnFlowBehavior({
    required EventBus eventBus,
    required this.rules,
    required this.modeling,
  }) : super(eventBus) {
    ({int index, bool bendpoint})? getApproxIntersection(
      List<DiagramPoint> waypoints,
      DiagramPoint point,
    ) {
      for (var i = 0; i < waypoints.length; i++) {
        if (pointDistance(waypoints[i], point) <= 10) {
          return (index: i, bendpoint: true);
        }
      }
      for (var i = 1; i < waypoints.length; i++) {
        if (pointToSegmentDistance(point, waypoints[i - 1], waypoints[i]) <=
            10) {
          return (index: i, bendpoint: false);
        }
      }
      return null;
    }

    void insertShape(
      DiagramShape shape,
      DiagramConnection targetFlow,
      DiagramPoint mid,
    ) {
      final waypoints = targetFlow.waypoints;
      List<DiagramPoint>? waypointsBefore;
      List<DiagramPoint>? waypointsAfter;

      final intersection = getApproxIntersection(waypoints, mid);
      if (intersection != null) {
        waypointsBefore = waypoints.sublist(0, intersection.index);
        waypointsAfter = waypoints.sublist(
          intersection.index + (intersection.bendpoint ? 1 : 0),
        );
        if (waypointsBefore.isEmpty || waypointsAfter.isEmpty) return;

        final dockingPoint =
            intersection.bendpoint ? waypoints[intersection.index] : mid;
        if (waypointsBefore.length == 1 ||
            !shape.bounds.containsPoint(waypointsBefore.last)) {
          waypointsBefore.add(DiagramPoint(dockingPoint.x, dockingPoint.y));
        }
        if (waypointsAfter.length == 1 ||
            !shape.bounds.containsPoint(waypointsAfter.first)) {
          waypointsAfter.insert(0, DiagramPoint(dockingPoint.x, dockingPoint.y));
        }
      }

      final source = targetFlow.source;
      final target = targetFlow.target;
      final oldOutgoing = List<DiagramConnection>.of(shape.outgoing);
      final oldIncoming = List<DiagramConnection>.of(shape.incoming);

      DiagramConnection? incomingConn;
      DiagramConnection? outgoingConn;

      if (rules.canConnect(source, shape, connection: targetFlow) != null) {
        modeling.reconnectEnd(
          targetFlow,
          shape,
          dockingOrWaypoints: waypointsBefore ?? <DiagramPoint>[mid],
        );
        incomingConn = targetFlow;
      }

      if (rules.canConnect(shape, target, connection: targetFlow) != null &&
          target != null) {
        if (incomingConn == null) {
          modeling.reconnectStart(
            targetFlow,
            shape,
            dockingOrWaypoints: waypointsAfter ?? <DiagramPoint>[mid],
          );
          outgoingConn = targetFlow;
        } else {
          outgoingConn = modeling.connect(
            shape,
            target,
            type: targetFlow.type,
            waypoints: waypointsAfter,
          );
          final di = getDi(targetFlow);
          final stroke =
              (di?.get('color:border-color') ?? di?.get('bioc:stroke'))
                  as String?;
          if (stroke != null) {
            modeling.setColor(<DiagramElement>[outgoingConn], stroke: stroke);
          }
        }
      }

      final duplicates = <DiagramElement>[
        if (incomingConn != null)
          ...oldIncoming.where((c) => identical(c.source, incomingConn!.source)),
        if (outgoingConn != null)
          ...oldOutgoing.where((c) => identical(c.target, outgoingConn!.target)),
      ];
      if (duplicates.isNotEmpty) {
        modeling.removeElements(duplicates);
      }
    }

    preExecute(const <String>['elements.move'], (cmd, context, _) {
      var newParent = context['newParent'];
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final delta = context['delta'] as DiagramPoint?;
      if (shapes.isEmpty || delta == null || newParent == null) return;
      final shape = shapes.first;
      if (shape is! DiagramShape) return;

      if (newParent is DiagramConnection) {
        context['newParent'] = newParent.parent;
        newParent = newParent.parent;
      }
      if (newParent is! DiagramContainer) return;

      final newMid = shape.mid + delta;
      DiagramConnection? targetFlow;
      for (final el in newParent.children) {
        if (el is DiagramConnection &&
            !el.isLabel &&
            rules.canInsert(shape, el, newMid) &&
            el.waypoints.length >= 2 &&
            getApproxIntersection(el.waypoints, newMid) != null) {
          targetFlow = el;
          break;
        }
      }
      if (targetFlow != null) {
        context['targetFlow'] = targetFlow;
      }
    }, priority: _highPriority);

    postExecuted(const <String>['elements.move'], (cmd, context, _) {
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final targetFlow = context['targetFlow'] as DiagramConnection?;
      if (shapes.isEmpty || targetFlow == null) return;
      final shape = shapes.first;
      if (shape is DiagramShape) {
        insertShape(shape, targetFlow, shape.mid);
      }
    });

    preExecute(const <String>['shape.create'], (cmd, context, _) {
      final parent = context['parent'];
      final shape = context['shape'];
      if (parent is DiagramConnection && shape is DiagramShape) {
        context['targetFlow'] = parent;
        context['parent'] = parent.parent;
      }
    }, priority: _highPriority);

    postExecuted(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final targetFlow = context['targetFlow'] as DiagramConnection?;
      final position = context['position'] as DiagramPoint?;
      if (targetFlow != null && position != null) {
        insertShape(shape, targetFlow, position);
      }
    });
  }

  final BpmnRules rules;
  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 5. AttachEventBehavior & DetachEventBehavior
// ---------------------------------------------------------------------------

final class _AttachEventBehavior extends CommandInterceptor {
  _AttachEventBehavior({
    required EventBus eventBus,
    required this.bpmnReplace,
  }) : super(eventBus) {
    bool shouldReplace(DiagramElement shape, DiagramShape? host) =>
        !shape.isLabel &&
        isAnyBpmn(shape, const <String>[
          'bpmn:IntermediateThrowEvent',
          'bpmn:IntermediateCatchEvent',
        ]) &&
        host != null;

    DiagramShape replaceToBoundary(DiagramShape shape, DiagramShape host) {
      final eventDef = getEventDefinition(shape);
      return bpmnReplace.replaceElement(
        shape,
        BpmnReplaceTarget(
          type: 'bpmn:BoundaryEvent',
          host: host,
          eventDefinitionType: eventDef?.moddleType,
        ),
        hints: const <String, Object?>{'layoutConnection': false},
      );
    }

    postExecuted(const <String>['elements.create'], (cmd, context, _) {
      final elements = context['elements'] as List<DiagramElement>;
      for (var i = 0; i < elements.length; i++) {
        final el = elements[i];
        if (el is DiagramShape && shouldReplace(el, el.host)) {
          elements[i] = replaceToBoundary(el, el.host!);
        }
      }
    }, priority: _lowerPriority);

    preExecute(const <String>['elements.move'], (cmd, context, _) {
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final newHost = context['newHost'] as DiagramShape?;
      if (shapes.length != 1) return;
      final shape = shapes.first;
      if (shape is DiagramShape && shouldReplace(shape, newHost)) {
        context['shapes'] = <DiagramElement>[replaceToBoundary(shape, newHost!)];
      }
    }, priority: _lowerPriority);
  }

  final BpmnReplace bpmnReplace;
}

final class _DetachEventBehavior extends CommandInterceptor {
  _DetachEventBehavior({
    required EventBus eventBus,
    required this.bpmnReplace,
  }) : super(eventBus) {
    bool shouldReplace(DiagramElement shape, DiagramShape? host) =>
        !shape.isLabel && isBpmn(shape, 'bpmn:BoundaryEvent') && host == null;

    DiagramShape replaceToIntermediate(DiagramShape shape) {
      final eventDef = getEventDefinition(shape);
      final target = eventDef != null
          ? BpmnReplaceTarget(
              type: 'bpmn:IntermediateCatchEvent',
              eventDefinitionType: eventDef.moddleType,
            )
          : const BpmnReplaceTarget(type: 'bpmn:IntermediateThrowEvent');
      return bpmnReplace.replaceElement(
        shape,
        target,
        hints: const <String, Object?>{
          'layoutConnection': false,
          'detachHost': true,
        },
      );
    }

    postExecuted(const <String>['elements.create'], (cmd, context, _) {
      final elements = context['elements'] as List<DiagramElement>;
      for (var i = 0; i < elements.length; i++) {
        final el = elements[i];
        if (el is DiagramShape && shouldReplace(el, el.host)) {
          elements[i] = replaceToIntermediate(el);
        }
      }
    }, priority: _lowerPriority);

    preExecute(const <String>['elements.move'], (cmd, context, _) {
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final newHost = context['newHost'] as DiagramShape?;
      final updated = List<DiagramElement>.of(shapes);
      for (var i = 0; i < updated.length; i++) {
        final el = updated[i];
        if (el is! DiagramShape) continue;
        final host = el.host;
        final effectiveHost = shapes.contains(host) ? host : newHost;
        if (shouldReplace(el, effectiveHost)) {
          updated[i] = replaceToIntermediate(el);
        }
      }
      context['shapes'] = updated;
    }, priority: _lowerPriority);
  }

  final BpmnReplace bpmnReplace;
}

// ---------------------------------------------------------------------------
// 6. UnsetDefaultFlowBehavior & EventBasedGatewayBehavior & BoundaryEventBehavior
// ---------------------------------------------------------------------------

final class _UnsetDefaultFlowBehavior extends CommandInterceptor {
  _UnsetDefaultFlowBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    preExecute(const <String>['connection.delete'], (cmd, context, _) {
      final connection = context['connection'] as DiagramConnection;
      final source = connection.source;
      if (source == null || !isBpmn(connection, 'bpmn:SequenceFlow')) return;
      final sourceBo = getBusinessObject(source);
      final flowBo = getBusinessObject(connection);
      if (sourceBo != null &&
          flowBo != null &&
          identical(sourceBo.get('default'), flowBo)) {
        modeling.updateProperties(
          source,
          const <String, Object?>{'default': null},
        );
      }
    });
  }

  final BpmnModeling modeling;
}

final class _EventBasedGatewayBehavior extends CommandInterceptor {
  _EventBasedGatewayBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    preExecuted(const <String>['connection.create'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (hints['createElementsBehavior'] == false) return;
      final connection = context['connection'] as DiagramConnection;
      final source = context['source'] as DiagramElement;
      final target = context['target'] as DiagramElement;
      if (!isBpmn(connection, 'bpmn:SequenceFlow')) return;

      final toRemove = isBpmn(source, 'bpmn:EventBasedGateway')
          ? target.incoming
              .where(
                (f) =>
                    !identical(f, connection) && isBpmn(f, 'bpmn:SequenceFlow'),
              )
              .toList()
          : target.incoming
              .where(
                (f) =>
                    !identical(f, connection) &&
                    isBpmn(f, 'bpmn:SequenceFlow') &&
                    isBpmn(f.source, 'bpmn:EventBasedGateway'),
              )
              .toList();

      for (final flow in toRemove) {
        modeling.removeConnection(flow);
      }
    });

    preExecuted(const <String>['shape.replace'], (cmd, context, _) {
      final newShape = context['newShape'] as DiagramShape;
      if (!isBpmn(newShape, 'bpmn:EventBasedGateway')) return;

      final targets = <DiagramElement>[];
      for (final flow in newShape.outgoing) {
        if (!isBpmn(flow, 'bpmn:SequenceFlow')) continue;
        final t = flow.target;
        if (t != null && !targets.contains(t)) {
          targets.add(t);
        }
      }

      for (final target in targets) {
        final incomingSeqFlows = target.incoming
            .where((f) => isBpmn(f, 'bpmn:SequenceFlow'))
            .toList();
        final fromNewShape = incomingSeqFlows
            .where((f) => identical(f.source, newShape))
            .length;
        for (final flow in incomingSeqFlows) {
          if (!identical(flow.source, newShape) || fromNewShape > 1) {
            modeling.removeConnection(flow);
          }
        }
      }
    });
  }

  final BpmnModeling modeling;
}

final class _BoundaryEventBehavior extends CommandInterceptor {
  _BoundaryEventBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    List<DiagramElement> boundaryEventsOf(DiagramElement? el) {
      if (el is! DiagramShape) return const <DiagramElement>[];
      return el.attachers
          .where((a) => isBpmn(a, 'bpmn:BoundaryEvent'))
          .cast<DiagramElement>()
          .toList();
    }

    postExecute(const <String>['connection.create'], (cmd, context, _) {
      final source = context['source'] as DiagramElement?;
      final target = context['target'] as DiagramElement?;
      if (isBpmn(source, 'bpmn:EventBasedGateway') &&
          isBpmn(target, 'bpmn:ReceiveTask')) {
        final attached = boundaryEventsOf(target);
        if (attached.isNotEmpty) {
          modeling.removeElements(attached);
        }
      }
    });

    postExecute(const <String>['connection.reconnect'], (cmd, context, _) {
      final oldSource = context['oldSource'] as DiagramElement?;
      final newSource = context['newSource'] as DiagramElement?;
      if (isBpmn(oldSource, 'bpmn:Gateway') &&
          isBpmn(newSource, 'bpmn:EventBasedGateway')) {
        for (final conn in List<DiagramConnection>.of(newSource!.outgoing)) {
          final target = conn.target;
          if (isBpmn(target, 'bpmn:ReceiveTask')) {
            final attached = boundaryEventsOf(target);
            if (attached.isNotEmpty) {
              modeling.removeElements(attached);
            }
          }
        }
      }
    });
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 7. UpdateFlowNodeRefsBehavior & DeleteLaneBehavior & ResizeLaneBehavior
// ---------------------------------------------------------------------------

final class _UpdateFlowNodeRefsBehavior extends CommandInterceptor {
  _UpdateFlowNodeRefsBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    const laneRefShapeEvents = <String>[
      'shape.create',
      'shape.delete',
      'shape.move',
      'shape.resize',
    ];
    const laneRefUpdateEvents = <String>[
      ...laneRefShapeEvents,
      'spaceTool',
      'lane.add',
      'lane.resize',
      'lane.split',
      'elements.create',
      'elements.delete',
      'elements.move',
    ];

    var depth = 0;
    final flowNodes = <DiagramShape>[];
    final lanes = <DiagramShape>[];

    preExecute(laneRefUpdateEvents, (cmd, context, _) {
      if (depth == 0) {
        flowNodes.clear();
        lanes.clear();
      }
      depth++;
    }, priority: 5000);

    postExecuted(laneRefShapeEvents, (cmd, context, _) {
      final shape = context['shape'];
      if (shape is! DiagramShape) return;
      if (isBpmn(shape, 'bpmn:FlowNode')) {
        flowNodes.add(shape);
      }
      if (isBpmn(shape, 'bpmn:Lane')) {
        lanes.add(shape);
      }
    });

    postExecuted(laneRefUpdateEvents, (cmd, context, _) {
      if (depth > 0) depth--;
      if (depth == 0 && (flowNodes.isNotEmpty || lanes.isNotEmpty)) {
        final fnCopy = List<DiagramShape>.of(flowNodes);
        final laneCopy = List<DiagramShape>.of(lanes);
        flowNodes.clear();
        lanes.clear();
        modeling.updateLaneRefs(fnCopy, laneCopy);
      }
    }, priority: _lowerPriority);
  }

  final BpmnModeling modeling;
}

final class _DeleteLaneBehavior extends CommandInterceptor {
  _DeleteLaneBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    void compensateLaneDelete(DiagramShape shape, DiagramShape oldParent) {
      final isHorizontalLane = isHorizontal(shape);
      final siblings = getChildLanes(oldParent);
      if (siblings.isEmpty) return;

      final topAffected = <DiagramShape>[];
      final bottomAffected = <DiagramShape>[];
      final leftAffected = <DiagramShape>[];
      final rightAffected = <DiagramShape>[];

      void visitSibling(DiagramShape el) {
        if (isHorizontalLane) {
          if (el.y > shape.y) {
            bottomAffected.add(el);
          } else {
            topAffected.add(el);
          }
        } else {
          if (el.x > shape.x) {
            rightAffected.add(el);
          } else {
            leftAffected.add(el);
          }
        }
        for (final c in el.children) {
          if (c is DiagramShape) visitSibling(c);
        }
      }

      for (final s in siblings) {
        visitSibling(s);
      }

      if (topAffected.isNotEmpty) {
        final offset = bottomAffected.isNotEmpty ? shape.height / 2 : shape.height;
        final spacePos = shape.y - 10;
        final adj = calculateSpaceAdjustments(
          topAffected,
          SpaceDirection.south,
          spacePos,
        );
        modeling.createSpace(
          adj.movingShapes,
          adj.resizingShapes,
          DiagramPoint(0, offset),
          SpaceDirection.south,
          spacePos,
        );
      }
      if (bottomAffected.isNotEmpty) {
        final offset = topAffected.isNotEmpty ? -shape.height / 2 : -shape.height;
        final spacePos = shape.y + shape.height + 10;
        final adj = calculateSpaceAdjustments(
          bottomAffected,
          SpaceDirection.north,
          spacePos,
        );
        modeling.createSpace(
          adj.movingShapes,
          adj.resizingShapes,
          DiagramPoint(0, offset),
          SpaceDirection.north,
          spacePos,
        );
      }
      if (leftAffected.isNotEmpty) {
        final offset = rightAffected.isNotEmpty ? shape.width / 2 : shape.width;
        final spacePos = shape.x - 10;
        final adj = calculateSpaceAdjustments(
          leftAffected,
          SpaceDirection.east,
          spacePos,
        );
        modeling.createSpace(
          adj.movingShapes,
          adj.resizingShapes,
          DiagramPoint(offset, 0),
          SpaceDirection.east,
          spacePos,
        );
      }
      if (rightAffected.isNotEmpty) {
        final offset = leftAffected.isNotEmpty ? -shape.width / 2 : -shape.width;
        final spacePos = shape.x + shape.width + 10;
        final adj = calculateSpaceAdjustments(
          rightAffected,
          SpaceDirection.west,
          spacePos,
        );
        modeling.createSpace(
          adj.movingShapes,
          adj.resizingShapes,
          DiagramPoint(offset, 0),
          SpaceDirection.west,
          spacePos,
        );
      }
    }

    postExecuted(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'];
      final oldParent = context['oldParent'];
      if (shape is! DiagramShape || oldParent is! DiagramShape) return;
      if (isBpmn(shape, 'bpmn:Lane') &&
          isAnyBpmn(
            oldParent,
            const <String>['bpmn:Participant', 'bpmn:Lane'],
          )) {
        compensateLaneDelete(shape, oldParent);
      }
    }, priority: _lowerPriority);
  }

  final BpmnModeling modeling;
}

final class _ResizeLaneBehavior extends CommandInterceptor {
  _ResizeLaneBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    eventBus.on('resize.start', (event) {
      final context = event['context'] as Map<String, Object?>? ?? event.data;
      final shape = context['shape'];
      if (shape is DiagramShape &&
          isAnyBpmn(shape, const <String>['bpmn:Lane', 'bpmn:Participant'])) {
        context['balanced'] ??= event['balanced'] ?? true;
      }
      return null;
    }, priority: 1501);

    eventBus.on('resize.end', (event) {
      final context = event['context'] as Map<String, Object?>? ?? event.data;
      final shape = context['shape'];
      final canExecute = context['canExecute'] == true;
      final newBounds = context['newBounds'] as DiagramRect?;
      if (shape is DiagramShape &&
          isAnyBpmn(shape, const <String>['bpmn:Lane', 'bpmn:Participant'])) {
        if (canExecute && newBounds != null) {
          modeling.resizeLane(
            shape,
            DiagramRect(
              newBounds.x.roundToDouble(),
              newBounds.y.roundToDouble(),
              newBounds.width.roundToDouble(),
              newBounds.height.roundToDouble(),
            ),
            balanced: context['balanced'] != false,
          );
        }
        return false;
      }
      return null;
    }, priority: 1001);
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 8. SubProcess Behaviors (StartEvent, Plane/Drilldown, Collapse Connections, Collapse Bounds)
// ---------------------------------------------------------------------------

final class _SubProcessStartEventBehavior extends CommandInterceptor {
  _SubProcessStartEventBehavior({
    required EventBus eventBus,
    required this.modeling,
    required this.elementFactory,
  }) : super(eventBus) {
    postExecuted(const <String>['shape.replace'], (cmd, context, _) {
      final oldShape = context['oldShape'] as DiagramShape;
      final newShape = context['newShape'] as DiagramShape;

      if (!isBpmn(newShape, 'bpmn:SubProcess') ||
          isBpmn(newShape, 'bpmn:AdHocSubProcess') ||
          !isAnyBpmn(
            oldShape,
            const <String>['bpmn:Task', 'bpmn:CallActivity'],
          ) ||
          !isExpanded(newShape)) {
        return;
      }

      final pos = DiagramPoint(
        (newShape.x + newShape.width / 6).roundToDouble(),
        (newShape.y + newShape.height / 2).roundToDouble(),
      );
      final startEvent =
          elementFactory.createBpmnShape(type: 'bpmn:StartEvent');
      modeling.createShape(startEvent, pos, newShape);
    });
  }

  final BpmnModeling modeling;
  final BpmnElementFactory elementFactory;
}

final class _SubProcessPlaneBehavior extends CommandInterceptor {
  _SubProcessPlaneBehavior({
    required EventBus eventBus,
    required this.canvas,
    required this.elementRegistry,
    required this.elementFactory,
    required this.bpmnFactory,
    required this.modeling,
    required this.resolveDefinitions,
  }) : super(eventBus) {
    const defaultPos = DiagramPoint(180, 160);

    bool isCollapsedSubProcess(DiagramElement el) =>
        isBpmn(el, 'bpmn:SubProcess') && !isExpanded(el);

    List<DiagramElement> showRecursively(
      Iterable<DiagramElement> elements, [
      bool hidden = false,
    ]) {
      final result = <DiagramElement>[];
      for (final el in elements) {
        el.hidden = hidden;
        result.add(el);
        if (el is DiagramContainer) {
          final container = el as DiagramContainer;
          if (container.children.isNotEmpty) {
            result.addAll(
              showRecursively(
                container.children,
                (el is DiagramShape && el.collapsed) || hidden,
              ),
            );
          }
        }
      }
      return result;
    }

    List<DiagramElement> collectSubProcessChildren(DiagramShape shape) {
      final children = List<DiagramElement>.of(shape.children);
      for (final entry in collectElementsAnnotations(shape.children)) {
        children.add(entry.annotation);
        children.addAll(entry.associations);
      }
      for (final desc in selfAndAllChildren(shape.children)) {
        if (desc.label != null && !identical(desc.label!.parent, shape)) {
          children.add(desc.label!);
        }
      }
      // Deduplicate preserving order
      final seen = <DiagramElement>{};
      return children.where(seen.add).toList();
    }

    void disconnectSharedAnnotations(DiagramShape shape) {
      final shared =
          getElementAnnotations(shape).map((e) => e.annotation).toSet();
      if (shared.isEmpty) return;
      for (final entry in collectElementsAnnotations(shape.children)) {
        if (shared.contains(entry.annotation)) {
          for (final assoc in List<DiagramConnection>.of(entry.associations)) {
            if (assoc.parent != null) {
              modeling.removeConnection(assoc);
            }
          }
        }
      }
    }

    void moveChildrenToShape(
      List<DiagramElement> children,
      DiagramContainer target,
    ) {
      if (children.isEmpty) return;
      final visible =
          children.where((c) => !c.hidden && c is DiagramShape).toList();
      if (visible.isEmpty) {
        modeling.moveElements(
          children,
          DiagramPoint.zero,
          newParent: target,
          hints: const <String, Object?>{'autoResize': false},
        );
        return;
      }
      final bbox = getBBox(visible.map((e) => e.bounds).toList());
      final DiagramPoint offset;
      if (target is DiagramRoot) {
        offset = DiagramPoint(
          (defaultPos.x - bbox.x).roundToDouble(),
          (defaultPos.y - bbox.y).roundToDouble(),
        );
      } else {
        final targetMid = (target as DiagramShape).mid;
        offset = DiagramPoint(
          (targetMid.x - bbox.mid.x).roundToDouble(),
          (targetMid.y - bbox.mid.y).roundToDouble(),
        );
      }
      modeling.moveElements(
        children,
        offset,
        newParent: target,
        hints: const <String, Object?>{'autoResize': false},
      );
    }

    DiagramRoot createNewDiagram(ModdleElement bo) {
      final diPlane = bpmnFactory.createDiPlane(bo);
      final diDiagram = bpmnFactory.create<BpmndiBpmnDiagram>(
        'bpmndi:BPMNDiagram',
        <String, Object?>{'plane': diPlane},
      );
      diPlane.moddleParent = diDiagram;
      return elementFactory.createRoot(
        id: getPlaneIdFromShape(bo),
        type: bo.moddleType,
        di: diPlane,
        businessObject: bo,
      );
    }

    DiagramRoot addDiagram(Object planeOrBo) {
      final DiagramRoot rootEl;
      if (planeOrBo is DiagramRoot) {
        rootEl = planeOrBo;
      } else {
        rootEl = createNewDiagram(planeOrBo as ModdleElement);
      }
      final defs = resolveDefinitions(getBusinessObject(rootEl));
      final plane = getDi(rootEl);
      final diag = plane?.moddleParent;
      if (defs != null && diag is BpmndiBpmnDiagram) {
        if (!defs.diagrams.contains(diag)) {
          diag.moddleParent = defs;
          defs.diagrams.add(diag);
        }
      }
      return canvas.addRootElement(rootEl);
    }

    void removeDiagram(ModdleElement bo) {
      final boId = bo.get('id') as String?;
      final defs = resolveDefinitions(bo);
      if (defs != null && boId != null) {
        defs.diagrams.removeWhere(
          (d) => d.plane?.bpmnElement?.get('id') == boId,
        );
      }
    }

    void createRoot(CommandContext context) {
      final shape = context['shape'] as DiagramShape;
      final existing = context['newRootElement'];
      final bo = getBusinessObject(shape);
      if (bo == null) return;
      context['newRootElement'] = addDiagram(existing ?? bo);
    }

    void removeRoot(CommandContext context) {
      final shape = context['shape'] as DiagramShape;
      final bo = getBusinessObject(shape);
      if (bo == null) return;
      removeDiagram(bo);
      final rootEl = elementRegistry.get(getPlaneIdFromShape(bo));
      if (rootEl is DiagramRoot) {
        context['newRootElement'] = rootEl;
        canvas.removeRootElement(rootEl);
      }
    }

    executed(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (isCollapsedSubProcess(shape)) {
        createRoot(context);
      }
    });

    reverted(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (isCollapsedSubProcess(shape)) {
        removeRoot(context);
      }
    });

    postExecuted(const <String>['elements.create'], (cmd, context, _) {
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      for (final el in elements) {
        if (el is DiagramShape &&
            isCollapsedSubProcess(el) &&
            el.children.isNotEmpty) {
          final planeRoot = elementRegistry.get(getPlaneIdFromShape(el));
          if (planeRoot is DiagramRoot) {
            final children = collectSubProcessChildren(el);
            showRecursively(children);
            moveChildrenToShape(children, planeRoot);
          }
        }
      }
    });

    preExecute(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isBpmn(shape, 'bpmn:SubProcess') || !isExpanded(shape)) return;
      for (final entry in collectElementsAnnotations(<DiagramElement>[shape])) {
        if (entry.annotation.parent != null) {
          modeling.removeShape(entry.annotation);
        }
      }
    });

    preExecuted(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isCollapsedSubProcess(shape)) return;
      final attachedRoot = elementRegistry.get(getPlaneIdFromShape(shape));
      if (attachedRoot is DiagramRoot && attachedRoot.children.isNotEmpty) {
        modeling.removeElements(List<DiagramElement>.of(attachedRoot.children));
      }
    });

    executed(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (isCollapsedSubProcess(shape)) {
        removeRoot(context);
      }
    });

    reverted(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (isCollapsedSubProcess(shape)) {
        createRoot(context);
      }
    });

    preExecuted(const <String>['shape.replace'], (cmd, context, _) {
      final oldShape = context['oldShape'] as DiagramShape;
      final newShape = context['newShape'] as DiagramShape;
      if (!isCollapsedSubProcess(oldShape) || !isCollapsedSubProcess(newShape)) {
        return;
      }
      final oldPlane = elementRegistry.get(getPlaneIdFromShape(oldShape));
      if (oldPlane is DiagramRoot) {
        context['oldRoot'] = canvas.removeRootElement(oldPlane);
        final bo = getBusinessObject(oldShape);
        if (bo != null) removeDiagram(bo);
      }
    });

    postExecuted(const <String>['shape.replace'], (cmd, context, _) {
      final newShape = context['newShape'] as DiagramShape;
      final source = context['oldRoot'];
      final target = elementRegistry.get(getPlaneIdFromShape(newShape));
      if (source is DiagramRoot &&
          target is DiagramRoot &&
          source.children.isNotEmpty) {
        modeling.moveElements(
          List<DiagramElement>.of(source.children),
          DiagramPoint.zero,
          newParent: target,
        );
      }
    });

    executed(const <String>['element.updateProperties'], (cmd, context, _) {
      final element = context['element'] as DiagramElement?;
      if (element == null || !isBpmn(element, 'bpmn:SubProcess')) return;
      final oldId = (context['oldProperties'] as Map?)?['id'] as String?;
      final newId = (context['properties'] as Map?)?['id'] as String?;
      if (oldId == null || newId == null || oldId == newId) return;
      if (isPlane(element)) {
        elementRegistry.updateId(element, toPlaneId(newId));
        final primary = elementRegistry.get(oldId);
        if (primary != null) elementRegistry.updateId(primary, newId);
      } else {
        final planeEl = elementRegistry.get(toPlaneId(oldId));
        if (planeEl != null) elementRegistry.updateId(planeEl, toPlaneId(newId));
      }
    });

    reverted(const <String>['element.updateProperties'], (cmd, context, _) {
      final element = context['element'] as DiagramElement?;
      if (element == null || !isBpmn(element, 'bpmn:SubProcess')) return;
      final oldId = (context['oldProperties'] as Map?)?['id'] as String?;
      final newId = (context['properties'] as Map?)?['id'] as String?;
      if (oldId == null || newId == null || oldId == newId) return;
      if (isPlane(element)) {
        elementRegistry.updateId(element, toPlaneId(oldId));
        final primary = elementRegistry.get(newId);
        if (primary != null) elementRegistry.updateId(primary, oldId);
      } else {
        final planeEl = elementRegistry.get(toPlaneId(newId));
        if (planeEl != null) elementRegistry.updateId(planeEl, toPlaneId(oldId));
      }
    });

    eventBus.on('element.changed', (event) {
      final element = event['element'];
      if (element is! DiagramElement || !isPlane(element)) return null;
      final primary = elementRegistry.get(getShapeIdFromPlane(element));
      if (primary == null || identical(primary, element)) return null;
      eventBus.fire('element.changed', <String, Object?>{'element': primary});
      return null;
    });

    executed(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isBpmn(shape, 'bpmn:SubProcess')) return;
      if (shape.collapsed) {
        createRoot(context);
        showRecursively(shape.children);
      } else {
        removeRoot(context);
      }
    }, priority: _lowerPriority);

    reverted(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isBpmn(shape, 'bpmn:SubProcess')) return;
      if (shape.collapsed) {
        createRoot(context);
        showRecursively(shape.children);
      } else {
        removeRoot(context);
      }
    }, priority: _lowerPriority);

    postExecuted(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isBpmn(shape, 'bpmn:SubProcess')) return;
      final rootEl = context['newRootElement'];
      if (rootEl is! DiagramRoot) return;

      if (shape.collapsed) {
        disconnectSharedAnnotations(shape);
        final children = collectSubProcessChildren(shape);
        moveChildrenToShape(children, rootEl);
      } else {
        moveChildrenToShape(List<DiagramElement>.of(rootEl.children), shape);
        for (final entry in collectElementsAnnotations(shape.children)) {
          final targetParent = shape.parent;
          if (targetParent != null &&
              !identical(entry.annotation.parent, targetParent)) {
            modeling.moveShape(
              entry.annotation,
              DiagramPoint.zero,
              newParent: targetParent,
            );
          }
          for (final assoc in entry.associations) {
            if (targetParent != null && !identical(assoc.parent, targetParent)) {
              modeling.moveConnection(
                assoc,
                DiagramPoint.zero,
                newParent: targetParent,
              );
            }
          }
        }
      }
    }, priority: _mediumPriority);
  }

  final DiagramCanvas canvas;
  final ElementRegistry elementRegistry;
  final BpmnElementFactory elementFactory;
  final BpmnFactory bpmnFactory;
  final BpmnModeling modeling;
  final BpmnDefinitions? Function([ModdleElement?]) resolveDefinitions;
}

final class _ToggleCollapseConnectionBehavior extends CommandInterceptor {
  _ToggleCollapseConnectionBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    postExecuted(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isBpmn(shape, 'bpmn:SubProcess') || !shape.collapsed) return;

      final allChildren = selfAndAllChildren(<DiagramElement>[shape]).toSet();

      void handleConnection(DiagramConnection c, {required bool incoming}) {
        if (allChildren.contains(c.source) && allChildren.contains(c.target)) {
          return;
        }
        if (isBpmn(c, 'bpmn:Association') &&
            (isBpmn(c.source, 'bpmn:TextAnnotation') ||
                isBpmn(c.target, 'bpmn:TextAnnotation'))) {
          return;
        }
        if (incoming) {
          modeling.reconnectEnd(
            c,
            shape,
            dockingOrWaypoints: <DiagramPoint>[shape.mid],
          );
        } else {
          modeling.reconnectStart(
            c,
            shape,
            dockingOrWaypoints: <DiagramPoint>[shape.mid],
          );
        }
      }

      for (final child in List<DiagramElement>.of(allChildren)) {
        final inc = List<DiagramConnection>.of(child.incoming);
        final out = List<DiagramConnection>.of(child.outgoing);
        for (final c in inc) {
          handleConnection(c, incoming: true);
        }
        for (final c in out) {
          handleConnection(c, incoming: false);
        }
      }
    }, priority: _midHighPriority);
  }

  final BpmnModeling modeling;
}

final class _ToggleElementCollapseBehavior extends CommandInterceptor {
  _ToggleElementCollapseBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    DiagramRect expandedBounds(
      DiagramShape shape,
      BpmnDimensions defaultSize,
    ) {
      final visibleChildren = shape.children
          .where((c) => !c.hidden && c is DiagramShape)
          .toList();
      if (visibleChildren.isEmpty) {
        return DiagramRect(
          (shape.x + (shape.width - defaultSize.width) / 2).roundToDouble(),
          (shape.y + (shape.height - defaultSize.height) / 2).roundToDouble(),
          defaultSize.width,
          defaultSize.height,
        );
      }
      final bbox = getBBox(<DiagramRect>[
        ...visibleChildren.map((e) => e.bounds),
        shape.bounds,
      ]);
      final width = math.max(bbox.width, defaultSize.width);
      final height = math.max(bbox.height, defaultSize.height);
      return DiagramRect(
        (bbox.x + (bbox.width - width) / 2).roundToDouble(),
        (bbox.y + (bbox.height - height) / 2).roundToDouble(),
        width,
        height,
      );
    }

    // Toggle DI `isExpanded` at priority 1500 so SubProcessPlaneBehavior (600)
    // and _ToggleElementCollapseBehavior resize (500) see the updated DI state.
    executed(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isAnyBpmn(shape, const <String>['bpmn:SubProcess', 'bpmn:SubChoreography'])) {
        return;
      }
      final di = getDi(shape);
      if (!shape.collapsed) {
        for (final c in shape.children) {
          if (c.isLabel && getLabel(c).isEmpty) {
            c.hidden = true;
          }
        }
        di?.set('isExpanded', true);
      } else {
        di?.set('isExpanded', false);
      }
    }, priority: _midHighPriority);

    reverted(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isAnyBpmn(shape, const <String>['bpmn:SubProcess', 'bpmn:SubChoreography'])) {
        return;
      }
      getDi(shape)?.set('isExpanded', !shape.collapsed);
    }, priority: _midHighPriority);

    postExecuted(const <String>['shape.toggleCollapse'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (!isAnyBpmn(shape, const <String>['bpmn:SubProcess', 'bpmn:SubChoreography'])) {
        return;
      }
      final explicitBounds = context['newBounds'] as DiagramRect?;
      if (explicitBounds != null) {
        modeling.resizeShape(shape, explicitBounds);
        return;
      }
      final isSubChor = isBpmn(shape, 'bpmn:SubChoreography');
      if (shape.collapsed) {
        final def = isSubChor
            ? defaultChoreographyTaskSize
            : defaultCollapsedSubProcessSize;
        modeling.resizeShape(
          shape,
          DiagramRect(
            (shape.x + (shape.width - def.width) / 2).roundToDouble(),
            (shape.y + (shape.height - def.height) / 2).roundToDouble(),
            def.width,
            def.height,
          ),
        );
      } else {
        modeling.resizeShape(
          shape,
          expandedBounds(
            shape,
            isSubChor
                ? defaultExpandedSubChoreographySize
                : defaultSubProcessSize,
          ),
        );
      }
    }, priority: _lowerPriority);
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 9. DataObject, DataInputAssociation & DataStore Behaviors
// ---------------------------------------------------------------------------

final class _CreateDataObjectBehavior extends CommandInterceptor {
  _CreateDataObjectBehavior({
    required EventBus eventBus,
    required this.bpmnFactory,
  }) : super(eventBus) {
    preExecute(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (isBpmn(shape, 'bpmn:DataObjectReference') && !shape.isLabel) {
        final bo = getBusinessObject(shape);
        if (bo == null) return;
        final existing = bo.get('dataObjectRef') as ModdleElement?;
        final dataObject = bpmnFactory.create<ModdleElement>('bpmn:DataObject');
        dataObject.set(
          'isCollection',
          existing?.get('isCollection') == true,
        );
        bo.set('dataObjectRef', dataObject);
      }
    });
  }

  final BpmnFactory bpmnFactory;
}

final class _DataInputAssociationBehavior extends CommandInterceptor {
  _DataInputAssociationBehavior({
    required EventBus eventBus,
    required this.bpmnFactory,
  }) : super(eventBus) {
    const targetRefPlaceholderName = '__targetRef_placeholder';

    bool usesTargetRef(
      ModdleElement element,
      ModdleElement targetRef,
      ModdleElement removedConnection,
    ) {
      if (!element.moddleDescriptor.propertiesByName
          .containsKey('dataInputAssociations')) {
        return false;
      }
      final inputAssocs =
          element.get('dataInputAssociations') as List<Object?>? ?? const [];
      return inputAssocs.any(
        (assoc) =>
            assoc is ModdleElement &&
            !identical(assoc, removedConnection) &&
            identical(assoc.get('targetRef'), targetRef),
      );
    }

    ModdleElement? getTargetRef(ModdleElement element, {bool create = false}) {
      if (!element.moddleDescriptor.propertiesByName.containsKey('properties')) {
        return null;
      }
      final props = element.get('properties') as List<Object?>;
      for (final p in props) {
        if (p is ModdleElement && p.get('name') == targetRefPlaceholderName) {
          return p;
        }
      }
      if (!create) return null;
      final prop = bpmnFactory.create<ModdleElement>(
        'bpmn:Property',
        const <String, Object?>{'name': targetRefPlaceholderName},
      );
      prop.moddleParent = element;
      props.add(prop);
      return prop;
    }

    void cleanupTargetRef(ModdleElement element, ModdleElement connectionBo) {
      final targetRefProp = getTargetRef(element);
      if (targetRefProp == null) return;
      if (!usesTargetRef(element, targetRefProp, connectionBo)) {
        final props = element.get('properties') as List<Object?>;
        props.remove(targetRefProp);
        targetRefProp.moddleParent = null;
      }
    }

    void fixTargetRef(String cmd, CommandContext context, DiagramEvent _) {
      final connection = context['connection'];
      if (connection is! DiagramConnection ||
          !isBpmn(connection, 'bpmn:DataInputAssociation')) {
        return;
      }
      final connectionBo = getBusinessObject(connection);
      if (connectionBo == null) return;

      final target = connection.target;
      final targetBo = getBusinessObject(target);
      final newTarget = context['newTarget'] as DiagramElement?;
      final newTargetBo = getBusinessObject(newTarget);
      final oldTarget =
          (context['oldTarget'] ?? context['target']) as DiagramElement?;
      final oldTargetBo = getBusinessObject(oldTarget);

      if (oldTargetBo != null && !identical(oldTargetBo, targetBo)) {
        cleanupTargetRef(oldTargetBo, connectionBo);
      }
      if (newTargetBo != null && !identical(newTargetBo, targetBo)) {
        cleanupTargetRef(newTargetBo, connectionBo);
      }

      if (targetBo != null) {
        final prop = getTargetRef(targetBo, create: true);
        connectionBo.set('targetRef', prop);
      } else {
        connectionBo.set('targetRef', null);
      }
    }

    const cmds = <String>[
      'connection.create',
      'connection.delete',
      'connection.move',
      'connection.reconnect',
    ];
    executed(cmds, fixTargetRef);
    reverted(cmds, fixTargetRef);
  }

  final BpmnFactory bpmnFactory;
}

final class _DataStoreBehavior extends CommandInterceptor {
  _DataStoreBehavior({
    required EventBus eventBus,
    required this.canvas,
    required this.commandStack,
    required this.elementRegistry,
    required this.modeling,
  }) : super(eventBus) {
    DiagramShape? getFirstParticipantWithProcessRef() {
      for (final el in elementRegistry.getAll()) {
        if (el is DiagramShape &&
            isBpmn(el, 'bpmn:Participant') &&
            getBusinessObject(el)?.get('processRef') != null) {
          return el;
        }
      }
      return null;
    }

    List<DiagramShape> getDataStores(DiagramElement container) {
      if (container is! DiagramContainer) return const <DiagramShape>[];
      return (container as DiagramContainer)
          .children
          .whereType<DiagramShape>()
          .where((c) => !c.isLabel && isBpmn(c, 'bpmn:DataStoreReference'))
          .toList();
    }

    bool isSemanticDescendant(DiagramElement descendant, DiagramElement ancestor) {
      var descBo = getBusinessObject(descendant);
      final ancBo = getBusinessObject(ancestor);
      if (descBo == null || ancBo == null) return false;
      final ancProc = ancBo.get('processRef') as ModdleElement?;
      while (descBo?.moddleParent != null) {
        final p = descBo!.moddleParent!;
        if (identical(p, ancProc) || identical(p, ancBo)) {
          return true;
        }
        descBo = p;
      }
      return false;
    }

    DiagramShape? getAncestorParticipant(DiagramElement? element) {
      DiagramContainer? current = element?.parent;
      while (current is DiagramElement) {
        if (current is DiagramShape && isBpmn(current, 'bpmn:Participant')) {
          return current;
        }
        current = (current as DiagramElement).parent;
      }
      return null;
    }

    void updateDataStoreParent(
      DiagramElement dataStore, [
      DiagramElement? newParent,
    ]) {
      final bo = getBusinessObject(dataStore);
      if (bo == null) return;
      final resolved = newParent ?? getFirstParticipantWithProcessRef();
      if (resolved == null) return;
      final resolvedBo = getBusinessObject(resolved)!;
      final semanticParent =
          (resolvedBo.get('processRef') as ModdleElement?) ?? resolvedBo;
      commandStack.execute('element.updateSemanticParent', <String, Object?>{
        'dataStoreBo': bo,
        'dataStoreDi': getDi(dataStore),
        'newSemanticParent': semanticParent,
        'newDiParent': getDi(resolved),
      });
    }

    preExecute(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (isBpmn(shape, 'bpmn:DataStoreReference') && !shape.isLabel) {
        final hints = Map<String, Object?>.of(
          context['hints'] as Map<String, Object?>? ?? const {},
        );
        hints['autoResize'] = false;
        context['hints'] = hints;
      }
    });

    preExecute(const <String>['elements.move'], (cmd, context, _) {
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      if (shapes.any((s) => isBpmn(s, 'bpmn:DataStoreReference'))) {
        final hints = Map<String, Object?>.of(
          context['hints'] as Map<String, Object?>? ?? const {},
        );
        if (hints['autoResize'] == null) {
          hints['autoResize'] = shapes
              .where((s) => !isBpmn(s, 'bpmn:DataStoreReference'))
              .toList();
          context['hints'] = hints;
        }
      }
    });

    postExecuted(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final parent = context['parent'] as DiagramElement?;
      if (isBpmn(shape, 'bpmn:DataStoreReference') &&
          !shape.isLabel &&
          parent != null &&
          isBpmn(parent, 'bpmn:Collaboration')) {
        updateDataStoreParent(shape);
      }
    });

    postExecute(const <String>['shape.move'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final oldParent = context['oldParent'] as DiagramElement?;
      final parent = shape.parent;
      if (oldParent != null && isBpmn(oldParent, 'bpmn:Collaboration')) {
        return;
      }
      if (isBpmn(shape, 'bpmn:DataStoreReference') &&
          !shape.isLabel &&
          parent is DiagramElement &&
          isBpmn(parent, 'bpmn:Collaboration')) {
        final participant = oldParent != null && isBpmn(oldParent, 'bpmn:Participant')
            ? oldParent
            : getAncestorParticipant(oldParent);
        updateDataStoreParent(shape, participant);
      }
    });

    postExecute(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final rootElement = canvas.rootElement;
      if (rootElement != null &&
          isAnyBpmn(shape, const <String>['bpmn:Participant', 'bpmn:SubProcess']) &&
          isBpmn(rootElement, 'bpmn:Collaboration')) {
        for (final ds in getDataStores(rootElement)) {
          if (isSemanticDescendant(ds, shape)) {
            updateDataStoreParent(ds);
          }
        }
      }
    });

    postExecute(const <String>['canvas.updateRoot'], (cmd, context, _) {
      final oldRoot = context['oldRoot'] as DiagramElement?;
      final newRoot = context['newRoot'] as DiagramElement?;
      if (oldRoot == null || newRoot == null) return;
      if (isBpmn(newRoot, 'bpmn:Process')) {
        for (final ds in getDataStores(oldRoot)) {
          updateDataStoreParent(ds, newRoot);
        }
      }
    });
  }

  final DiagramCanvas canvas;
  final CommandStack commandStack;
  final ElementRegistry elementRegistry;
  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 10. GroupBehavior, UpdateCategoryValueRefsBehavior & CategoryRootElementReferenceBehavior
// ---------------------------------------------------------------------------

final class _GroupBehavior extends CommandInterceptor {
  _GroupBehavior({
    required EventBus eventBus,
    required this.bpmnFactory,
  }) : super(eventBus) {
    void setCategoryValue(DiagramElement element, CommandContext context) {
      final bo = getBusinessObject(element);
      if (bo == null) return;
      var categoryValue =
          (context['categoryValue'] ?? bo.get('categoryValueRef'))
              as ModdleElement?;
      categoryValue ??=
          bpmnFactory.create<ModdleElement>('bpmn:CategoryValue');
      final category = (context['category'] ??
              categoryValue.moddleParent ??
              bpmnFactory.create<ModdleElement>('bpmn:Category'))
          as ModdleElement;

      bo.set('categoryValueRef', categoryValue);
      categoryValue.moddleParent = category;
      context['categoryValue'] = categoryValue;
      context['category'] = category;
    }

    void unsetCategoryValue(DiagramElement element, CommandContext context) {
      final bo = getBusinessObject(element);
      if (bo == null) return;
      final categoryValue =
          (context['categoryValue'] ?? bo.get('categoryValueRef'))
              as ModdleElement?;
      if (categoryValue != null) {
        context['categoryValue'] = categoryValue;
        context['category'] =
            context['category'] ?? categoryValue.moddleParent;
        bo.set('categoryValueRef', null);
      }
    }

    execute(const <String>['label.create'], (cmd, context, _) {
      final labelTarget = context['labelTarget'] as DiagramElement?;
      if (labelTarget == null || !isBpmn(labelTarget, 'bpmn:Group')) return;
      setCategoryValue(labelTarget, context);
    });

    revert(const <String>['label.create'], (cmd, context, _) {
      final labelTarget = context['labelTarget'] as DiagramElement?;
      if (labelTarget == null || !isBpmn(labelTarget, 'bpmn:Group')) return;
      unsetCategoryValue(labelTarget, context);
    });

    execute(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (shape.isLabel || !isBpmn(shape, 'bpmn:Group')) return;
      final bo = getBusinessObject(shape);
      final categoryValue = bo?.get('categoryValueRef') as ModdleElement?;
      context['categoryValue'] = categoryValue;
      if (categoryValue != null) {
        context['category'] = categoryValue.moddleParent;
        bo!.set('categoryValueRef', null);
      }
    });

    reverted(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (shape.isLabel || !isBpmn(shape, 'bpmn:Group')) return;
      final categoryValue = context['categoryValue'] as ModdleElement?;
      final category = context['category'] as ModdleElement?;
      final bo = getBusinessObject(shape);
      if (categoryValue != null && bo != null) {
        bo.set('categoryValueRef', categoryValue);
        if (category != null) categoryValue.moddleParent = category;
      }
    });

    execute(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (shape.isLabel || !isBpmn(shape, 'bpmn:Group')) return;
      if (hints['createElementsBehavior'] == false &&
          getBusinessObject(shape)?.get('categoryValueRef') == null &&
          context['categoryValue'] == null) {
        return;
      }
      setCategoryValue(shape, context);
    });

    reverted(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (shape.isLabel || !isBpmn(shape, 'bpmn:Group')) return;
      if (hints['createElementsBehavior'] == false &&
          getBusinessObject(shape)?.get('categoryValueRef') == null &&
          context['categoryValue'] == null) {
        return;
      }
      unsetCategoryValue(shape, context);
    });

    executed(const <String>['shape.move', 'shape.resize'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (shape.isLabel ||
          !isBpmn(shape, 'bpmn:Group') ||
          getBusinessObject(shape)?.get('categoryValueRef') != null) {
        return;
      }
      setCategoryValue(shape, context);
    });

    reverted(const <String>['shape.move', 'shape.resize'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (shape.isLabel ||
          !isBpmn(shape, 'bpmn:Group') ||
          context['categoryValue'] == null) {
        return;
      }
      unsetCategoryValue(shape, context);
    });
  }

  final BpmnFactory bpmnFactory;
}

final class _UpdateCategoryValueRefsBehavior extends CommandInterceptor {
  _UpdateCategoryValueRefsBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    const shapeAndConnectionEvents = <String>[
      'connection.create',
      'connection.delete',
      'connection.layout',
      'connection.move',
      'connection.reconnect',
      'connection.updateWaypoints',
      'shape.create',
      'shape.delete',
      'shape.move',
      'shape.resize',
    ];
    const updateEvents = <String>[
      ...shapeAndConnectionEvents,
      'elements.create',
      'elements.delete',
      'elements.move',
      'label.create',
      'spaceTool',
    ];

    var depth = 0;
    final affectedFlowElements = <DiagramElement>{};
    final affectedGroups =
        <DiagramShape, ({DiagramShape groupShape, ModdleElement? categoryValue})>{};

    preExecute(updateEvents, (cmd, context, _) {
      if (depth == 0) {
        affectedFlowElements.clear();
        affectedGroups.clear();
      }
      depth++;
    }, priority: 5000);

    preExecute(shapeAndConnectionEvents, (cmd, context, _) {
      final el = (context['connection'] ?? context['shape']) as DiagramElement?;
      if (el == null || el.isLabel) return;
      if (isBpmn(el, 'bpmn:FlowElement')) {
        affectedFlowElements.add(el);
      }
      if (el is DiagramShape && isBpmn(el, 'bpmn:Group')) {
        affectedGroups.putIfAbsent(
          el,
          () => (
            groupShape: el,
            categoryValue:
                getBusinessObject(el)?.get('categoryValueRef') as ModdleElement?,
          ),
        );
      }
    });

    preExecute(const <String>['label.create'], (cmd, context, _) {
      final target = context['labelTarget'];
      if (target is DiagramShape && isBpmn(target, 'bpmn:Group')) {
        affectedGroups.putIfAbsent(
          target,
          () => (
            groupShape: target,
            categoryValue: getBusinessObject(target)?.get('categoryValueRef')
                as ModdleElement?,
          ),
        );
      }
    });

    postExecuted(updateEvents, (cmd, context, _) {
      if (depth > 0) depth--;
      if (depth == 0 &&
          (affectedFlowElements.isNotEmpty || affectedGroups.isNotEmpty)) {
        final fes = affectedFlowElements.toList();
        final groups = affectedGroups.values.toList();
        affectedFlowElements.clear();
        affectedGroups.clear();
        modeling.updateCategoryValueRefs(fes, groups);
      }
    }, priority: _lowerPriority);
  }

  final BpmnModeling modeling;
}

final class _CategoryRootElementReferenceBehavior extends CommandInterceptor {
  _CategoryRootElementReferenceBehavior({
    required EventBus eventBus,
    required this.elementRegistry,
    required this.resolveDefinitions,
  }) : super(eventBus) {
    List<ModdleElement> getGroupBos(ModdleElement? ignoredBo) {
      return elementRegistry
          .getAll()
          .where((e) => !e.isLabel && isBpmn(e, 'bpmn:Group'))
          .map(getBusinessObject)
          .whereType<ModdleElement>()
          .where((bo) => !identical(bo, ignoredBo))
          .toList();
    }

    bool isCategoryValueReferenced(ModdleElement cv, ModdleElement? ignoredBo) {
      return getGroupBos(ignoredBo).any(
        (bo) => identical(bo.get('categoryValueRef'), cv),
      );
    }

    bool isCategoryReferenced(ModdleElement cat, ModdleElement? ignoredBo) {
      return getGroupBos(ignoredBo).any((bo) {
        final cv = bo.get('categoryValueRef');
        return cv is ModdleElement && identical(cv.moddleParent, cat);
      });
    }

    void link(ModdleElement? cv, ModdleElement? cat) {
      if (cv == null || cat == null) return;
      final defs = resolveDefinitions(cat);
      if (defs != null && !defs.rootElements.contains(cat)) {
        cat.moddleParent = defs;
        if (cat is BpmnRootElement) {
          defs.rootElements.add(cat);
        } else {
          (defs.get('rootElements') as List<Object?>).add(cat);
        }
      }
      final values = cat.get('categoryValue') as List<Object?>?;
      if (values != null && !values.contains(cv)) {
        cv.moddleParent = cat;
        values.add(cv);
      }
    }

    void unlink(
      ModdleElement? cv,
      ModdleElement? cat,
      ModdleElement? ignoredBo,
    ) {
      if (cat != null && !isCategoryReferenced(cat, ignoredBo)) {
        final defs = resolveDefinitions(cat);
        defs?.rootElements.remove(cat);
      }
      if (cv != null &&
          !isCategoryValueReferenced(cv, ignoredBo) &&
          cat != null) {
        final values = cat.get('categoryValue') as List<Object?>?;
        values?.remove(cv);
      }
    }

    executed(const <String>['shape.create', 'label.create'], (cmd, context, _) {
      final shape = (context['labelTarget'] ?? context['shape']) as DiagramElement?;
      if (shape == null || shape.isLabel || !isBpmn(shape, 'bpmn:Group')) {
        return;
      }
      link(
        context['categoryValue'] as ModdleElement?,
        context['category'] as ModdleElement?,
      );
    });

    reverted(const <String>['shape.create', 'label.create'], (cmd, context, _) {
      final shape = (context['labelTarget'] ?? context['shape']) as DiagramElement?;
      if (shape == null || shape.isLabel || !isBpmn(shape, 'bpmn:Group')) {
        return;
      }
      unlink(
        context['categoryValue'] as ModdleElement?,
        context['category'] as ModdleElement?,
        getBusinessObject(shape),
      );
    });

    executed(const <String>['shape.move', 'shape.resize'], (cmd, context, _) {
      link(
        context['categoryValue'] as ModdleElement?,
        context['category'] as ModdleElement?,
      );
    }, priority: _lowerPriority);

    reverted(const <String>['shape.move', 'shape.resize'], (cmd, context, _) {
      final shape = context['shape'] as DiagramElement?;
      if (context['categoryValue'] != null) {
        unlink(
          context['categoryValue'] as ModdleElement?,
          context['category'] as ModdleElement?,
          getBusinessObject(shape),
        );
      }
    });

    executed(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramElement?;
      if (shape == null || shape.isLabel || !isBpmn(shape, 'bpmn:Group')) {
        return;
      }
      unlink(
        context['categoryValue'] as ModdleElement?,
        context['category'] as ModdleElement?,
        getBusinessObject(shape),
      );
    });

    reverted(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramElement?;
      if (shape == null || shape.isLabel || !isBpmn(shape, 'bpmn:Group')) {
        return;
      }
      link(
        context['categoryValue'] as ModdleElement?,
        context['category'] as ModdleElement?,
      );
    });
  }

  final ElementRegistry elementRegistry;
  final BpmnDefinitions? Function([ModdleElement?]) resolveDefinitions;
}

final class _RootElementReferenceBehavior extends CommandInterceptor {
  _RootElementReferenceBehavior({
    required EventBus eventBus,
    required this.resolveDefinitions,
  }) : super(eventBus) {
    bool canHaveRootRef(Object? element) {
      return isAnyBpmn(
            element,
            const <String>['bpmn:ReceiveTask', 'bpmn:SendTask'],
          ) ||
          const <String>[
            'bpmn:ErrorEventDefinition',
            'bpmn:EscalationEventDefinition',
            'bpmn:MessageEventDefinition',
            'bpmn:SignalEventDefinition',
          ].any((t) => hasEventDefinition(element, t));
    }

    String? propNameFor(ModdleElement def) {
      if (def.instanceOf('bpmn:ErrorEventDefinition')) return 'errorRef';
      if (def.instanceOf('bpmn:EscalationEventDefinition')) {
        return 'escalationRef';
      }
      if (def.instanceOf('bpmn:MessageEventDefinition')) return 'messageRef';
      if (def.instanceOf('bpmn:SignalEventDefinition')) return 'signalRef';
      return null;
    }

    ModdleElement? getReferencedRoot(ModdleElement bo) {
      if (isAnyBpmn(bo, const <String>['bpmn:ReceiveTask', 'bpmn:SendTask'])) {
        final ref = bo.get('messageRef');
        return ref is ModdleElement ? ref : null;
      }
      final def = getEventDefinition(bo);
      if (def == null) return null;
      final propName = propNameFor(def);
      if (propName == null) return null;
      final ref = def.get(propName);
      return ref is ModdleElement ? ref : null;
    }

    const cmds = <String>[
      'shape.create',
      'element.updateProperties',
      'element.updateModdleProperties',
    ];

    executed(cmds, (cmd, context, _) {
      final shape = (context['shape'] ?? context['element']) as DiagramElement?;
      if (shape == null || !canHaveRootRef(shape)) return;
      final bo = getBusinessObject(shape);
      if (bo == null) return;
      final rootElement = getReferencedRoot(bo);
      if (rootElement == null) return;
      final defs = resolveDefinitions(bo);
      if (defs == null) return;
      final refId = rootElement.get('id') as String?;
      final exists = defs.rootElements.any(
        (re) => identical(re, rootElement) || (refId != null && re.get('id') == refId),
      );
      if (!exists) {
        rootElement.moddleParent = defs;
        if (rootElement is BpmnRootElement) {
          defs.rootElements.add(rootElement);
        } else {
          (defs.get('rootElements') as List<Object?>).add(rootElement);
        }
        context['addedRootElement'] = rootElement;
      }
    });

    reverted(cmds, (cmd, context, _) {
      final added = context['addedRootElement'] as ModdleElement?;
      if (added == null) return;
      final defs = resolveDefinitions(added);
      defs?.rootElements.remove(added);
    });
  }

  final BpmnDefinitions? Function([ModdleElement?]) resolveDefinitions;
}

// ---------------------------------------------------------------------------
// 11. ReplaceElementBehavior, NonInterruptingBehavior, ReplaceConnectionBehavior & MessageFlowBehavior
// ---------------------------------------------------------------------------

final class _ReplaceElementBehavior extends CommandInterceptor {
  _ReplaceElementBehavior({
    required EventBus eventBus,
    required this.rules,
    required this.elementRegistry,
    required this.bpmnReplace,
  }) : super(eventBus) {
    void replaceElements(
      List<DiagramElement> elements,
      List<BpmnReplaceSuggestion> replacements, [
      DiagramShape? newHost,
    ]) {
      for (final replacement in replacements) {
        final element = elementRegistry.get(replacement.oldElementId);
        if (element is! DiagramShape) continue;
        final replaced = bpmnReplace.replaceElement(
          element,
          BpmnReplaceTarget(
            type: replacement.newElementType,
            host: newHost,
          ),
        );
        final idx = elements.indexOf(element);
        if (idx != -1) {
          elements[idx] = replaced;
        }
      }
    }

    postExecuted(const <String>['elements.create'], (cmd, context, _) {
      final target = context['parent'] as DiagramElement?;
      final elements = context['elements'] as List<DiagramElement>;
      final allReplacements = <BpmnReplaceSuggestion>[];
      for (final el in elements) {
        final elTarget = (el is DiagramShape ? el.host : null) ??
            (el.parent is DiagramElement ? el.parent! as DiagramElement : target);
        final canRep = rules.canReplace(<DiagramElement>[el], elTarget);
        if (canRep != null) {
          allReplacements.addAll(canRep.replacements);
        }
      }
      if (allReplacements.isNotEmpty) {
        replaceElements(elements, allReplacements);
      }
    }, priority: _lowerPriority);

    postExecuted(const <String>['elements.move'], (cmd, context, _) {
      var target = context['newParent'] as DiagramElement?;
      final newHost = context['newHost'] as DiagramShape?;
      final rawClosure = context['closure'];
      if (rawClosure is! ({
        Set<DiagramElement> allShapes,
        Set<DiagramConnection> allConnections,
        Set<DiagramElement> topLevel,
        Set<DiagramConnection> enclosedConnections,
        Set<DiagramElement> enclosedElements,
      })) {
        return;
      }
      final elements = <DiagramElement>[];
      for (final top in rawClosure.topLevel) {
        if (isEventSubProcess(top) && top is DiagramContainer) {
          elements.addAll((top as DiagramContainer).children);
        } else {
          elements.add(top);
        }
      }
      if (elements.length == 1 && newHost != null) {
        target = newHost;
      }
      final canRep = rules.canReplace(elements, target);
      if (canRep != null) {
        replaceElements(elements, canRep.replacements, newHost);
      }
    }, priority: _lowerPriority);

    postExecute(const <String>['shape.replace'], (cmd, context, _) {
      final oldShape = context['oldShape'] as DiagramShape;
      final newShape = context['newShape'] as DiagramShape;
      final attachers = List<DiagramShape>.of(oldShape.attachers);
      if (attachers.isEmpty) return;
      final canRep = rules.canReplace(attachers, newShape);
      if (canRep != null) {
        replaceElements(attachers, canRep.replacements);
      }
    }, priority: _midHighPriority);
  }

  final BpmnRules rules;
  final ElementRegistry elementRegistry;
  final BpmnReplace bpmnReplace;
}

final class _NonInterruptingBehavior extends CommandInterceptor {
  _NonInterruptingBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    const nonInterruptingTypes = <String>[
      'bpmn:MessageEventDefinition',
      'bpmn:TimerEventDefinition',
      'bpmn:EscalationEventDefinition',
      'bpmn:ConditionalEventDefinition',
      'bpmn:SignalEventDefinition',
    ];

    bool canBeNonInterrupting(DiagramShape shape) {
      final bo = getBusinessObject(shape);
      if (bo == null) return false;
      final isBoundary = bo.instanceOf('bpmn:BoundaryEvent');
      final isEventSubStart = bo.instanceOf('bpmn:StartEvent') &&
          isEventSubProcess(shape.parent ?? bo.moddleParent);
      if (!isBoundary && !isEventSubStart) return false;
      final defs = bo.get('eventDefinitions') as List<Object?>? ?? const [];
      if (defs.isEmpty || defs.first is! ModdleElement) return false;
      final firstDef = defs.first! as ModdleElement;
      return nonInterruptingTypes.any(firstDef.instanceOf);
    }

    postExecuted(const <String>['shape.replace'], (cmd, context, _) {
      final oldShape = context['oldShape'] as DiagramShape;
      final newShape = context['newShape'] as DiagramShape;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};

      if (!canBeNonInterrupting(newShape)) return;

      final prop =
          isBpmn(newShape, 'bpmn:BoundaryEvent') ? 'cancelActivity' : 'isInterrupting';
      final targetEl = hints['targetElement'];
      if (targetEl is BpmnReplaceTarget) {
        final explicit = prop == 'cancelActivity'
            ? targetEl.cancelActivity != null
            : targetEl.isInterrupting != null;
        if (explicit) return;
      }

      final oldVal = getBusinessObject(oldShape)?.get(prop);
      final newVal = getBusinessObject(newShape)?.get(prop);
      if (oldVal is bool && oldVal != newVal) {
        modeling.updateProperties(newShape, <String, Object?>{prop: oldVal});
      }
    });
  }

  final BpmnModeling modeling;
}

final class _ReplaceConnectionBehavior extends CommandInterceptor {
  _ReplaceConnectionBehavior({
    required EventBus eventBus,
    required this.rules,
    required this.modeling,
  }) : super(eventBus) {
    void fixConnection(DiagramConnection connection) {
      if (connection.parent == null) return;
      final source = connection.source;
      final target = connection.target;
      String? replacementType;
      var remove = false;

      if (isBpmn(connection, 'bpmn:SequenceFlow')) {
        if (!rules.canConnectSequenceFlow(source, target)) {
          remove = true;
        }
        if (rules.canConnectMessageFlow(source, target)) {
          replacementType = 'bpmn:MessageFlow';
        }
      } else if (isBpmn(connection, 'bpmn:MessageFlow')) {
        if (!rules.canConnectMessageFlow(source, target)) {
          remove = true;
        }
        if (rules.canConnectSequenceFlow(source, target)) {
          replacementType = 'bpmn:SequenceFlow';
        }
      }

      if (remove) {
        modeling.removeConnection(connection);
      }
      if (replacementType != null && source != null && target != null) {
        modeling.connect(
          source,
          target,
          type: replacementType,
          waypoints: List<DiagramPoint>.of(connection.waypoints),
        );
      }
    }

    postExecuted(const <String>['shape.replace'], (cmd, context, _) {
      final newShape = context['newShape'] as DiagramShape;
      for (final conn in <DiagramConnection>[
        ...newShape.incoming,
        ...newShape.outgoing,
      ]) {
        fixConnection(conn);
      }
    }, priority: _lowerPriority);

    postExecuted(const <String>['connection.reconnect'], (cmd, context, _) {
      final connection = context['connection'] as DiagramConnection;
      fixConnection(connection);
    }, priority: _lowerPriority);
  }

  final BpmnRules rules;
  final BpmnModeling modeling;
}

final class _MessageFlowBehavior extends CommandInterceptor {
  _MessageFlowBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    postExecute(const <String>['shape.replace'], (cmd, context, _) {
      final oldShape = context['oldShape'] as DiagramShape;
      final newShape = context['newShape'] as DiagramShape;

      if (!isBpmn(oldShape, 'bpmn:Participant') ||
          !isExpanded(oldShape) ||
          !isBpmn(newShape, 'bpmn:Participant') ||
          isExpanded(newShape)) {
        return;
      }

      final descendants = selfAndAllChildren(<DiagramElement>[oldShape]);
      final incomingFlows = <DiagramConnection>[];
      final outgoingFlows = <DiagramConnection>[];
      for (final el in descendants) {
        if (identical(el, oldShape)) continue;
        for (final c in el.incoming) {
          if (isBpmn(c, 'bpmn:MessageFlow') && !incomingFlows.contains(c)) {
            incomingFlows.add(c);
          }
        }
        for (final c in el.outgoing) {
          if (isBpmn(c, 'bpmn:MessageFlow') && !outgoingFlows.contains(c)) {
            outgoingFlows.add(c);
          }
        }
      }

      for (final conn in incomingFlows) {
        if (conn.parent == null || conn.source == null) continue;
        final anchor = getResizedTargetAnchor(conn, newShape, oldShape.bounds);
        modeling.reconnectEnd(
          conn,
          newShape,
          dockingOrWaypoints: <DiagramPoint>[anchor],
        );
      }
      for (final conn in outgoingFlows) {
        if (conn.parent == null || conn.target == null) continue;
        final anchor = getResizedSourceAnchor(conn, newShape, oldShape.bounds);
        modeling.reconnectStart(
          conn,
          newShape,
          dockingOrWaypoints: <DiagramPoint>[anchor],
        );
      }
    });
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 12. RemoveElementBehavior, ArtifactBehavior, AssociationBehavior, LayoutConnectionBehavior
// ---------------------------------------------------------------------------

final class _RemoveElementBehavior extends CommandInterceptor {
  _RemoveElementBehavior({
    required EventBus eventBus,
    required this.rules,
    required this.modeling,
  }) : super(eventBus) {
    DiagramPoint? lineIntersect(
      DiagramPoint l1s,
      DiagramPoint l1e,
      DiagramPoint l2s,
      DiagramPoint l2e,
    ) {
      final denominator =
          ((l2e.y - l2s.y) * (l1e.x - l1s.x)) -
              ((l2e.x - l2s.x) * (l1e.y - l1s.y));
      if (denominator == 0) return null;
      final a = l1s.y - l2s.y;
      final b = l1s.x - l2s.x;
      final numerator = ((l2e.x - l2s.x) * a) - ((l2e.y - l2s.y) * b);
      final c = numerator / denominator;
      return DiagramPoint(
        (l1s.x + c * (l1e.x - l1s.x)).roundToDouble(),
        (l1s.y + c * (l1e.y - l1s.y)).roundToDouble(),
      );
    }

    DiagramPoint docking(DiagramPoint pt) => pt.original ?? pt;

    List<DiagramPoint> combinedWaypoints(
      List<DiagramPoint> inWps,
      List<DiagramPoint> outWps,
    ) {
      if (inWps.length < 2 || outWps.length < 2) {
        return <DiagramPoint>[docking(inWps.first), docking(outWps.last)];
      }
      final intersection = lineIntersect(
        docking(inWps[inWps.length - 2]),
        docking(inWps.last),
        docking(outWps[1]),
        docking(outWps.first),
      );
      if (intersection != null) {
        return <DiagramPoint>[
          ...inWps.sublist(0, inWps.length - 1),
          intersection,
          ...outWps.sublist(1),
        ];
      }
      return <DiagramPoint>[docking(inWps.first), docking(outWps.last)];
    }

    preExecute(const <String>['shape.delete'], (cmd, context, _) {
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (hints['nested'] == true) return;
      final shape = context['shape'] as DiagramShape;
      if (shape.isLabel ||
          shape.incoming.length != 1 ||
          shape.outgoing.length != 1) {
        return;
      }

      final inConn = shape.incoming.first;
      final outConn = shape.outgoing.first;
      if (!isBpmn(inConn, 'bpmn:SequenceFlow') ||
          !isBpmn(outConn, 'bpmn:SequenceFlow')) {
        return;
      }
      final newTarget = outConn.target;
      if (newTarget == null || identical(inConn.source, newTarget)) return;

      if (rules.canConnect(inConn.source, newTarget, connection: inConn) !=
          null) {
        final wps = combinedWaypoints(inConn.waypoints, outConn.waypoints);
        modeling.reconnectEnd(inConn, newTarget, dockingOrWaypoints: wps);
      }
    });
  }

  final BpmnRules rules;
  final BpmnModeling modeling;
}

final class _ArtifactBehavior extends CommandInterceptor {
  _ArtifactBehavior({
    required EventBus eventBus,
    required this.canvas,
  }) : super(eventBus) {
    List<DiagramElement> getEnclosedArtifacts(List<DiagramElement> elements) {
      final containers = elements
          .where(
            (e) =>
                !e.isLabel &&
                isAnyBpmn(
                  e,
                  const <String>['bpmn:Participant', 'bpmn:SubProcess'],
                ),
          )
          .toList();
      if (containers.isEmpty) return const <DiagramElement>[];

      final root = canvas.rootElement;
      if (root == null) return const <DiagramElement>[];

      final remaining = root.children
          .where((c) => !c.isLabel && isBpmn(c, 'bpmn:Artifact'))
          .toSet();
      final enclosed = <DiagramElement>{};

      for (final container in containers) {
        final bbox = container.bounds;
        final hit = remaining
            .where((a) => bbox.containsRect(a.bounds))
            .toList();
        enclosed.addAll(hit);
        remaining.removeAll(hit);
      }
      return enclosed.toList();
    }

    preExecute(const <String>['elements.delete'], (cmd, context, _) {
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      final enclosed = getEnclosedArtifacts(elements);
      if (enclosed.isNotEmpty) {
        final existing = elements.toSet();
        context['elements'] = <DiagramElement>[
          ...elements,
          for (final a in enclosed)
            if (!existing.contains(a)) a,
        ];
      }
    }, priority: _midHighPriority);

    eventBus.on('shape.move.start', (event) {
      final context = event['context'] as Map<String, Object?>? ?? event.data;
      final shapes =
          (context['shapes'] as List?)?.cast<DiagramElement>() ?? const [];
      final enclosed = getEnclosedArtifacts(shapes);
      if (enclosed.isNotEmpty) {
        final existing = shapes.toSet();
        context['shapes'] = <DiagramElement>[
          ...shapes,
          for (final a in enclosed)
            if (!existing.contains(a)) a,
        ];
      }
      return null;
    });
  }

  final DiagramCanvas canvas;
}

final class _AssociationBehavior extends CommandInterceptor {
  _AssociationBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    postExecute(const <String>['shape.move'], (cmd, context, _) {
      final newParent = context['newParent'] as DiagramContainer?;
      final shape = context['shape'] as DiagramShape;
      if (newParent == null) return;

      for (final conn in <DiagramConnection>[
        ...shape.incoming,
        ...shape.outgoing,
      ]) {
        if (isBpmn(conn, 'bpmn:Association') &&
            !identical(conn.parent, newParent)) {
          modeling.moveConnection(
            conn,
            DiagramPoint.zero,
            newParent: newParent,
          );
        }
      }
    });
  }

  final BpmnModeling modeling;
}

final class _LayoutConnectionBehavior extends CommandInterceptor {
  _LayoutConnectionBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    DiagramPoint getConnectionAnchorPoint(
      DiagramPoint point,
      List<DiagramPoint> newWaypoints,
      List<DiagramPoint>? oldWaypoints,
      Map<String, Object?> hints,
    ) {
      if (newWaypoints.length < 2) return point;
      if (oldWaypoints == null || oldWaypoints.length < 2) {
        return getWaypointsMid(newWaypoints).round();
      }
      final oldStart = oldWaypoints.first;
      final oldEnd = oldWaypoints.last;
      final newStart = newWaypoints.first;
      final newEnd = newWaypoints.last;

      if (hints['connectionStart'] != null || hints['startChanged'] == true) {
        return DiagramPoint(
          (point.x + (newStart.x - oldStart.x)).roundToDouble(),
          (point.y + (newStart.y - oldStart.y)).roundToDouble(),
        );
      }
      if (hints['connectionEnd'] != null || hints['endChanged'] == true) {
        return DiagramPoint(
          (point.x + (newEnd.x - oldEnd.x)).roundToDouble(),
          (point.y + (newEnd.y - oldEnd.y)).roundToDouble(),
        );
      }
      return (getWaypointsMid(newWaypoints) - getWaypointsMid(oldWaypoints) + point)
          .round();
    }

    postExecute(
      const <String>['connection.layout', 'connection.updateWaypoints'],
      (cmd, context, _) {
        final conn = context['connection'] as DiagramConnection;
        final newWps =
            context['newWaypoints'] as List<DiagramPoint>? ?? conn.waypoints;
        final oldWps = context['oldWaypoints'] as List<DiagramPoint>?;
        final hints = context['hints'] as Map<String, Object?>? ?? const {};

        for (final inc in List<DiagramConnection>.of(conn.incoming)) {
          if (inc.waypoints.isEmpty) continue;
          final newEnd =
              getConnectionAnchorPoint(inc.waypoints.last, newWps, oldWps, hints);
          modeling.updateWaypoints(
            inc,
            <DiagramPoint>[
              ...inc.waypoints.sublist(0, inc.waypoints.length - 1),
              newEnd,
            ],
          );
        }
        for (final out in List<DiagramConnection>.of(conn.outgoing)) {
          if (out.waypoints.isEmpty) continue;
          final newStart =
              getConnectionAnchorPoint(out.waypoints.first, newWps, oldWps, hints);
          modeling.updateWaypoints(
            out,
            <DiagramPoint>[newStart, ...out.waypoints.sublist(1)],
          );
        }
      },
    );

    postExecute(const <String>['connection.move'], (cmd, context, _) {
      final conn = context['connection'] as DiagramConnection;
      final delta = context['delta'] as DiagramPoint;
      for (final inc in List<DiagramConnection>.of(conn.incoming)) {
        if (inc.waypoints.isEmpty) continue;
        modeling.updateWaypoints(
          inc,
          <DiagramPoint>[
            ...inc.waypoints.sublist(0, inc.waypoints.length - 1),
            inc.waypoints.last.translate(delta.x, delta.y),
          ],
        );
      }
      for (final out in List<DiagramConnection>.of(conn.outgoing)) {
        if (out.waypoints.isEmpty) continue;
        modeling.updateWaypoints(
          out,
          <DiagramPoint>[
            out.waypoints.first.translate(delta.x, delta.y),
            ...out.waypoints.sublist(1),
          ],
        );
      }
    });
  }

  final BpmnModeling modeling;
}

// ---------------------------------------------------------------------------
// 13. ResizeBehavior, RemoveEmbeddedLabelBoundsBehavior, TextAnnotationBehavior & SpaceToolBehavior
// ---------------------------------------------------------------------------

final class _ResizeBehavior extends CommandInterceptor {
  _ResizeBehavior({required EventBus eventBus}) : super(eventBus) {
    eventBus.on('resize.start', (event) {
      final context = event['context'] as Map<String, Object?>? ?? event.data;
      final shape = context['shape'];
      if (shape is! DiagramShape) return null;
      final direction = context['direction'] as String? ?? 'se';
      final balanced = context['balanced'] == true;

      if (isAnyBpmn(shape, const <String>['bpmn:Lane', 'bpmn:Participant'])) {
        context['resizeConstraints'] = getParticipantResizeConstraints(
          shape,
          direction,
          balanced: balanced,
        );
      }
      if (isBpmn(shape, 'bpmn:SubProcess') && isExpanded(shape)) {
        context['minDimensions'] = subProcessMinDimensions;
      }
      if (isBpmn(shape, 'bpmn:TextAnnotation')) {
        context['minDimensions'] = textAnnotationMinDimensions;
      }
      if (isBpmn(shape, 'bpmn:Group')) {
        context['minDimensions'] = groupMinDimensions;
      }
      return null;
    }, priority: _midHighPriority);
  }
}

final class _RemoveEmbeddedLabelBoundsBehavior extends CommandInterceptor {
  _RemoveEmbeddedLabelBoundsBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    preExecute(const <String>['shape.resize'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final di = getDi(shape);
      final label = di?.get('label');
      if (label is ModdleElement && label.get('bounds') != null) {
        modeling.updateModdleProperties(
          shape,
          label,
          const <String, Object?>{'bounds': null},
        );
      }
    });
  }

  final BpmnModeling modeling;
}

final class _TextAnnotationBehavior extends CommandInterceptor {
  _TextAnnotationBehavior({required EventBus eventBus}) : super(eventBus) {
    preExecute(const <String>['connection.create'], (cmd, context, _) {
      final target = context['target'] as DiagramElement?;
      if (target != null && isBpmn(target, 'bpmn:TextAnnotation')) {
        context['parent'] = target.parent;
      }
    });

    preExecute(
      const <String>['shape.create', 'shape.resize', 'elements.move'],
      (cmd, context, _) {
        final rawShapes = context['shapes'] as List?;
        final shapes = rawShapes != null
            ? rawShapes.cast<DiagramElement>()
            : <DiagramElement>[?context['shape'] as DiagramElement?];
        if (shapes.length == 1 && isBpmn(shapes.first, 'bpmn:TextAnnotation')) {
          final hints = Map<String, Object?>.of(
            context['hints'] as Map<String, Object?>? ?? const {},
          );
          hints['autoResize'] = false;
          context['hints'] = hints;
        }
      },
    );

    preExecute(const <String>['shape.resize'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      final hints = context['hints'] as Map<String, Object?>? ?? const {};
      if (!isBpmn(shape, 'bpmn:TextAnnotation') || hints['autoResize'] == true) {
        return;
      }
      final newBounds = context['newBounds'] as DiagramRect;
      final clampedW = math.max(textAnnotationMinDimensions.width, newBounds.width);
      final clampedH =
          math.max(textAnnotationMinDimensions.height, newBounds.height);
      final topMoved =
          newBounds.y != shape.y && (newBounds.bottom - shape.bounds.bottom).abs() <= 1;
      context['newBounds'] = DiagramRect(
        newBounds.x,
        topMoved ? shape.bounds.bottom - clampedH : newBounds.y,
        clampedW,
        clampedH,
      );
    });
  }
}

final class _SpaceToolBehavior extends CommandInterceptor {
  _SpaceToolBehavior({required EventBus eventBus}) : super(eventBus) {
    DiagramShape? findResizedLane(
      List<DiagramShape> lanes,
      double start,
      bool isHorizontalResize,
    ) {
      for (final lane in lanes) {
        final matches = isHorizontalResize
            ? (start >= lane.x && start <= lane.bounds.right)
            : (start >= lane.y && start <= lane.bounds.bottom);
        if (matches) {
          final children = getChildLanes(lane);
          if (children.isNotEmpty) {
            return findResizedLane(children, start, isHorizontalResize) ?? lane;
          }
          return lane;
        }
      }
      return null;
    }

    BpmnDimensions getParticipantMinDims(
      DiagramShape participant,
      String axis,
      double start,
    ) {
      final isHorizLane = isHorizontal(participant);
      final childLanes = getChildLanes(participant);
      if (childLanes.isEmpty) {
        return isHorizLane
            ? participantMinDimensions
            : verticalParticipantMinDimensions;
      }
      final isHorizResize = axis == 'x';
      if (isHorizResize) {
        if (isHorizLane) return participantMinDimensions;
        final resized = findResizedLane(childLanes, start, true);
        final minW = resized != null
            ? participant.width - resized.width + verticalLaneMinDimensions.width
            : verticalParticipantMinDimensions.width;
        return (
          width: math.max(verticalParticipantMinDimensions.width, minW),
          height: verticalParticipantMinDimensions.height,
        );
      } else {
        if (!isHorizLane) return verticalParticipantMinDimensions;
        final resized = findResizedLane(childLanes, start, false);
        final minH = resized != null
            ? participant.height - resized.height + laneMinDimensions.height
            : participantMinDimensions.height;
        return (
          width: participantMinDimensions.width,
          height: math.max(participantMinDimensions.height, minH),
        );
      }
    }

    eventBus.on('spaceTool.getMinDimensions', (event) {
      final shapes =
          (event['shapes'] as List?)?.cast<DiagramShape>() ?? const [];
      final axis = event['axis'] as String? ?? 'x';
      final start = (event['start'] as num?)?.toDouble() ?? 0.0;
      final out = <String, BpmnDimensions>{};
      for (final shape in shapes) {
        if (isBpmn(shape, 'bpmn:Participant')) {
          out[shape.id] = getParticipantMinDims(shape, axis, start);
        } else if (isBpmn(shape, 'bpmn:Lane')) {
          out[shape.id] = isHorizontal(shape)
              ? laneMinDimensions
              : verticalLaneMinDimensions;
        } else if (isBpmn(shape, 'bpmn:SubProcess') && isExpanded(shape)) {
          out[shape.id] = subProcessMinDimensions;
        } else if (isBpmn(shape, 'bpmn:TextAnnotation')) {
          out[shape.id] = textAnnotationMinDimensions;
        } else if (isBpmn(shape, 'bpmn:Group')) {
          out[shape.id] = groupMinDimensions;
        }
      }
      return out;
    });
  }
}

// ---------------------------------------------------------------------------
// 14. FixHoverBehavior, ImportDockingFix, IsHorizontalFix, PasteCompensation, UnclaimId, CompensateBoundary
// ---------------------------------------------------------------------------

final class _FixHoverBehavior extends CommandInterceptor {
  _FixHoverBehavior({
    required EventBus eventBus,
    required this.canvas,
  }) : super(eventBus) {
    eventBus.onMany(
      const <String>[
        'create.hover',
        'create.move',
        'create.out',
        'create.end',
        'shape.move.hover',
        'shape.move.move',
        'shape.move.out',
        'shape.move.end',
      ],
      (event) {
        final context = event['context'] as Map<String, Object?>? ?? const {};
        final shape = (context['shape'] ?? event['shape']) as DiagramElement?;
        final hover = event['hover'] as DiagramElement?;

        if (hover is DiagramShape &&
            isBpmn(hover, 'bpmn:Lane') &&
            !isAnyBpmn(
              shape,
              const <String>['bpmn:Lane', 'bpmn:Participant'],
            )) {
          event['hover'] = getLanesRoot(hover);
        }

        final root = canvas.rootElement;
        if (event['hover'] != null &&
            !identical(event['hover'], root) &&
            shape != null &&
            (shape.isLabel ||
                isAnyBpmn(
                  shape,
                  const <String>['bpmn:Group', 'bpmn:TextAnnotation'],
                ))) {
          event['hover'] = root;
        }
        return null;
      },
      priority: _midHighPriority,
    );

    eventBus.onMany(
      const <String>[
        'connect.hover',
        'connect.out',
        'connect.end',
        'connect.cleanup',
        'global-connect.hover',
        'global-connect.out',
        'global-connect.end',
        'global-connect.cleanup',
      ],
      (event) {
        final hover = event['hover'];
        if (hover is DiagramShape && isBpmn(hover, 'bpmn:Lane')) {
          event['hover'] = getLanesRoot(hover);
        }
        return null;
      },
      priority: _midHighPriority,
    );

    eventBus.on('bendpoint.move.hover', (event) {
      final context = event['context'] as Map<String, Object?>? ?? const {};
      final hover = event['hover'];
      final type = context['type'] as String? ?? '';
      if (hover is DiagramShape &&
          isBpmn(hover, 'bpmn:Lane') &&
          type.contains('reconnect')) {
        event['hover'] = getLanesRoot(hover);
      }
      return null;
    }, priority: _midHighPriority);

    eventBus.on('connect.start', (event) {
      final context = event['context'] as Map<String, Object?>? ?? event.data;
      final start = context['start'];
      if (start is DiagramShape && isBpmn(start, 'bpmn:Lane')) {
        context['start'] = getLanesRoot(start);
      }
      return null;
    }, priority: _midHighPriority);

    eventBus.on('shape.move.start', (event) {
      final shape = event['shape'];
      if (shape is DiagramShape && isBpmn(shape, 'bpmn:Lane')) {
        event['shape'] = getLanesRoot(shape);
      }
      return null;
    }, priority: _highPriority);

    eventBus.on('spaceTool.move', (event) {
      final hover = event['hover'];
      if (hover is DiagramShape && isBpmn(hover, 'bpmn:Lane')) {
        event['hover'] = getLanesRoot(hover);
      }
      return null;
    }, priority: _highPriority);
  }

  final DiagramCanvas canvas;
}

final class _ImportDockingFix extends CommandInterceptor {
  _ImportDockingFix({required EventBus eventBus}) : super(eventBus) {
    DiagramPoint? lineIntersect(
      DiagramPoint l1s,
      DiagramPoint l1e,
      DiagramPoint l2s,
      DiagramPoint l2e,
    ) {
      final denominator =
          ((l2e.y - l2s.y) * (l1e.x - l1s.x)) -
              ((l2e.x - l2s.x) * (l1e.y - l1s.y));
      if (denominator == 0) return null;
      final a = l1s.y - l2s.y;
      final b = l1s.x - l2s.x;
      final numerator = ((l2e.x - l2s.x) * a) - ((l2e.y - l2s.y) * b);
      final c = numerator / denominator;
      return DiagramPoint(
        (l1s.x + c * (l1e.x - l1s.x)).roundToDouble(),
        (l1s.y + c * (l1e.y - l1s.y)).roundToDouble(),
      );
    }

    DiagramPoint adjustDocking(
      DiagramPoint startPoint,
      DiagramPoint nextPoint,
      DiagramPoint elementMid,
    ) {
      if (startPoint.original != null) return startPoint;
      final vInt = lineIntersect(
        startPoint,
        nextPoint,
        elementMid,
        DiagramPoint(elementMid.x, elementMid.y - 50),
      );
      final hInt = lineIntersect(
        startPoint,
        nextPoint,
        elementMid,
        DiagramPoint(elementMid.x - 50, elementMid.y),
      );
      final DiagramPoint? centerInt;
      if (vInt != null && hInt != null) {
        centerInt = pointDistance(vInt, elementMid) > pointDistance(hInt, elementMid)
            ? hInt
            : vInt;
      } else {
        centerInt = vInt ?? hInt;
      }
      return centerInt != null ? startPoint.withOriginal(centerInt) : startPoint;
    }

    eventBus.on('bpmnElement.added', (event) {
      final element = event['element'];
      if (element is! DiagramConnection) return;
      final wps = element.waypoints;
      final src = element.source;
      final tgt = element.target;
      if (wps.length < 2 || src == null || tgt == null) return;
      final updated = List<DiagramPoint>.of(wps);
      updated[0] = adjustDocking(updated[0], updated[1], src.mid);
      final last = updated.length - 1;
      updated[last] = adjustDocking(updated[last], updated[last - 1], tgt.mid);
      element.waypoints = updated;
      return null;
    });
  }
}

final class _IsHorizontalFix extends CommandInterceptor {
  _IsHorizontalFix({required EventBus eventBus}) : super(eventBus) {
    executed(
      const <String>['shape.move', 'shape.create', 'shape.resize'],
      (cmd, context, _) {
        final shape = context['shape'] as DiagramShape?;
        if (shape == null) return;
        final bo = getBusinessObject(shape);
        final di = getDi(shape);
        if (bo != null &&
            di != null &&
            isAnyBpmn(
              bo,
              const <String>['bpmn:Participant', 'bpmn:Lane'],
            )) {
          if (!di.hasProperty('isHorizontal') || di.get('isHorizontal') == null) {
            di.set('isHorizontal', true);
          }
        }
      },
    );
  }
}

final class _SetCompensationActivityAfterPasteBehavior
    extends CommandInterceptor {
  _SetCompensationActivityAfterPasteBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    bool isCompBoundary(DiagramElement? el) =>
        el != null &&
        isBpmn(el, 'bpmn:BoundaryEvent') &&
        hasEventDefinition(el, 'bpmn:CompensateEventDefinition');

    postExecuted(const <String>['elements.create'], (cmd, context, _) {
      final elements =
          (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
      for (final el in elements) {
        if (getBusinessObject(el)?.get('isForCompensation') == true) {
          final connectedToComp =
              el.incoming.any((conn) => isCompBoundary(conn.source));
          if (!connectedToComp) {
            modeling.updateProperties(
              el,
              const <String, Object?>{'isForCompensation': null},
            );
          }
        }
      }
    });
  }

  final BpmnModeling modeling;
}

final class _UnclaimIdBehavior extends CommandInterceptor {
  _UnclaimIdBehavior({
    required EventBus eventBus,
    required this.canvas,
    required this.moddle,
    required this.modeling,
  }) : super(eventBus) {
    preExecute(const <String>['shape.delete'], (cmd, context, _) {
      final shape = context['shape'] as DiagramShape;
      if (shape.isLabel) return;
      final bo = getBusinessObject(shape);
      if (bo == null) return;
      if (isBpmn(shape, 'bpmn:Participant') && isExpanded(shape)) {
        final procRef = bo.get('processRef') as ModdleElement?;
        final procId = procRef?.get('id') as String?;
        if (procId != null && procRef != null) {
          modeling.unclaimId(procId, procRef);
        }
      }
      modeling.unclaimId(bo.get('id') as String?, bo);
    });

    preExecute(const <String>['connection.delete'], (cmd, context, _) {
      final conn = context['connection'] as DiagramConnection;
      final bo = getBusinessObject(conn);
      if (bo != null) {
        modeling.unclaimId(bo.get('id') as String?, bo);
      }
    });

    preExecute(const <String>['canvas.updateRoot'], (cmd, context, _) {
      final root = canvas.rootElement;
      if (root != null && isBpmn(root, 'bpmn:Collaboration')) {
        final bo = getBusinessObject(root);
        final id = bo?.get('id') as String?;
        if (id != null && bo != null) {
          modeling.unclaimId(id, bo);
        }
      }
    });
  }

  final DiagramCanvas canvas;
  final BpmnModdle moddle;
  final BpmnModeling modeling;
}

final class _CompensateBoundaryEventBehavior extends CommandInterceptor {
  _CompensateBoundaryEventBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    bool isCompBoundary(DiagramElement? el) =>
        el != null &&
        isBpmn(el, 'bpmn:BoundaryEvent') &&
        hasEventDefinition(el, 'bpmn:CompensateEventDefinition');

    bool isForComp(DiagramElement? el) =>
        getBusinessObject(el)?.get('isForCompensation') == true;

    bool isForCompAllowed(DiagramElement? el) =>
        el != null && isBpmn(el, 'bpmn:Activity') && !isEventSubProcess(el);

    preExecute(const <String>['connection.create'], (cmd, context, _) {
      final source = context['source'] as DiagramElement?;
      final target = context['target'] as DiagramElement?;
      final connection = context['connection'] as DiagramConnection?;
      if (isCompBoundary(source) && isForCompAllowed(target)) {
        modeling.updateProperties(
          target!,
          const <String, Object?>{'isForCompensation': true},
        );
        for (final existing in List<DiagramConnection>.of(source!.outgoing)) {
          if (!identical(existing, connection) &&
              isBpmn(existing, 'bpmn:Association')) {
            modeling.removeConnection(existing);
          }
        }
      }
    }, priority: _highPriority);

    postExecuted(const <String>['connection.delete'], (cmd, context, _) {
      final source = context['source'] as DiagramElement?;
      final target = context['target'] as DiagramElement?;
      if (isCompBoundary(source) && isForComp(target)) {
        modeling.updateProperties(
          target!,
          const <String, Object?>{'isForCompensation': false},
        );
      }
    }, priority: _highPriority);

    postExecuted(const <String>['connection.reconnect'], (cmd, context, _) {
      final oldSource = context['oldSource'] as DiagramElement?;
      final newSource = context['newSource'] as DiagramElement?;
      final oldTarget = context['oldTarget'] as DiagramElement?;
      final newTarget = context['newTarget'] as DiagramElement?;
      if (!identical(oldTarget, newTarget) || !identical(oldSource, newSource)) {
        if (isForComp(oldTarget) && !identical(oldTarget, newTarget)) {
          modeling.updateProperties(
            oldTarget!,
            const <String, Object?>{'isForCompensation': false},
          );
        }
        if (isForComp(newTarget) && !isCompBoundary(newSource)) {
          modeling.updateProperties(
            newTarget!,
            const <String, Object?>{'isForCompensation': false},
          );
        }
        if (isCompBoundary(newSource) && isForCompAllowed(newTarget)) {
          modeling.updateProperties(
            newTarget!,
            const <String, Object?>{'isForCompensation': true},
          );
        }
      }
    }, priority: _highPriority);
  }

  final BpmnModeling modeling;
}

ModdleElement? _findDefinitions(ModdleElement? element) {
  var current = element;
  while (current != null && !current.instanceOf('bpmn:Definitions')) {
    current = current.moddleParent;
  }
  return current;
}

/// Automatically attaches default Participant bands whenever a new
/// `bpmn:ChoreographyActivity` is created without existing band DIs.
final class _ChoreographyBandsBehavior extends CommandInterceptor {
  _ChoreographyBandsBehavior({
    required EventBus eventBus,
    required this.modeling,
  }) : super(eventBus) {
    postExecuted(const <String>['shape.create'], (cmd, context, _) {
      final shape = context['shape'];
      if (shape is DiagramShape &&
          isChoreographyActivity(shape) &&
          getChoreographyBandDis(shape).isEmpty) {
        modeling.ensureChoreographyBands(shape);
      }
    });
  }

  final BpmnModeling modeling;
}
