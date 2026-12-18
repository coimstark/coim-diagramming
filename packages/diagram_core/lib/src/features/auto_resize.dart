import 'dart:math' as math;

import '../command/command_handler.dart';
import '../command/command_interceptor.dart';
import '../core/event_bus.dart';
import '../geometry/rect.dart';
import '../model/diagram_element.dart';
import '../modeling/modeling.dart';
import '../rules/rules.dart';

/// Contract implemented by modeling layers (e.g. `bpmn_modeler`) to determine
/// whether a parent container should auto-resize around moved/created children
/// and what padding/minimum bounds apply.
abstract class AutoResizeProvider {
  bool canResize(List<DiagramElement> elements, DiagramShape target);

  /// Padding added outside overflowing child bounds when expanding [target]
  /// (`x` = left, `y` = top, `width` = right, `height` = bottom).
  DiagramRect getPadding(DiagramShape target) =>
      const DiagramRect(60, 60, 60, 60);

  /// Proximity threshold near container edges that triggers expansion
  /// (`x` = left, `y` = top, `width` = right, `height` = bottom).
  DiagramRect getOffset(DiagramShape target) =>
      const DiagramRect(20, 20, 20, 20);
}

/// Automatically expands container shapes when children are created, moved,
/// collapsed/expanded, or resized near or outside container boundaries
/// (`diagram-js/lib/features/auto-resize`).
class AutoResize extends CommandInterceptor {
  AutoResize({
    required EventBus eventBus,
    required this.modeling,
    required this.rules,
    this.provider,
  }) : super(eventBus) {
    postExecuted(
      const <String>[
        'shape.create',
        'shape.move',
        'shape.resize',
        'shape.toggleCollapse',
      ],
      _onSingleMutated,
    );
    postExecuted(
      const <String>['elements.move'],
      _onElementsMoved,
    );
  }

  final Modeling modeling;
  final Rules rules;
  AutoResizeProvider? provider;

  void _onSingleMutated(
    String command,
    CommandContext context,
    Object event,
  ) {
    final hints = context['hints'] as Map<String, Object?>? ?? const {};
    if (hints['autoResize'] == false) return;

    final shape = context['shape'];
    if (shape is! DiagramShape || shape.isLabel) return;

    if (command == 'shape.toggleCollapse') {
      if (shape.collapsed || shape.children.isEmpty) return;
      _resizeTargetIfNeeded(
        shape.children.whereType<DiagramShape>().where((c) => !c.hidden).toList(),
        shape,
      );
      return;
    }

    final parent = shape.parent;
    if (parent is! DiagramShape || parent.isRoot) return;
    _resizeTargetIfNeeded(<DiagramElement>[shape], parent);
  }

  void _onElementsMoved(
    String command,
    CommandContext context,
    Object event,
  ) {
    final hints = context['hints'] as Map<String, Object?>? ?? const {};
    if (hints['autoResize'] == false) return;

    final rawShapes = context['shapes'] as List<DiagramElement>? ?? const [];
    final byParent = <DiagramShape, List<DiagramElement>>{};
    for (final el in rawShapes) {
      if (el is! DiagramShape || el.isLabel) continue;
      final p = el.parent;
      if (p is DiagramShape && !p.isRoot) {
        byParent.putIfAbsent(p, () => <DiagramElement>[]).add(el);
      }
    }
    byParent.forEach((parent, children) {
      _resizeTargetIfNeeded(children, parent);
    });
  }

  void _resizeTargetIfNeeded(
    List<DiagramElement> elements,
    DiagramShape target,
  ) {
    if (elements.isEmpty) return;

    final activeProvider = provider;
    final ruleResult = rules.evaluate('element.autoResize', <String, Object?>{
      'elements': elements,
      'target': target,
    });
    if (ruleResult == false) return;
    if (activeProvider != null) {
      if (!activeProvider.canResize(elements, target)) return;
    } else if (ruleResult != true) {
      return;
    }

    _expandToFit(elements, target);
  }

  void _expandToFit(List<DiagramElement> elements, DiagramShape target) {
    final offset =
        provider?.getOffset(target) ?? const DiagramRect(20, 20, 20, 20);
    final pad =
        provider?.getPadding(target) ?? const DiagramRect(60, 60, 60, 60);

    var minX = target.x;
    var minY = target.y;
    var maxX = target.bounds.right;
    var maxY = target.bounds.bottom;
    var needsExpand = false;

    for (final el in elements) {
      if (el is! DiagramShape || el.hidden) continue;
      final b = el.bounds;
      if (b.left - offset.x < target.x) {
        minX = math.min(minX, b.left - pad.x);
        needsExpand = true;
      }
      if (b.top - offset.y < target.y) {
        minY = math.min(minY, b.top - pad.y);
        needsExpand = true;
      }
      if (b.right + offset.width > target.bounds.right) {
        maxX = math.max(maxX, b.right + pad.width);
        needsExpand = true;
      }
      if (b.bottom + offset.height > target.bounds.bottom) {
        maxY = math.max(maxY, b.bottom + pad.height);
        needsExpand = true;
      }
    }

    if (!needsExpand) return;

    final newBounds = DiagramRect.fromLTRB(minX, minY, maxX, maxY);
    if (newBounds != target.bounds) {
      modeling.resizeShape(
        target,
        newBounds,
        hints: const {'autoResize': false},
      );
      final ancestor = target.parent;
      if (ancestor is DiagramShape && !ancestor.isRoot) {
        _resizeTargetIfNeeded(<DiagramElement>[target], ancestor);
      }
    }
  }
}
