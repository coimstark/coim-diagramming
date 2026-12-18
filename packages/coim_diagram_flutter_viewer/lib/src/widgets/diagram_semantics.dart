import 'dart:math' as math;

import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/widgets.dart';

import '../scene/diagram_scene.dart';
import '../scene/diagram_viewport.dart';

/// Optional label resolver for accessibility announcements.
typedef DiagramSemanticsLabelResolver = String Function(DiagramElement element);

/// Lightweight accessibility semantics layer exposing visible interactive
/// elements to VoiceOver / TalkBack without creating per-element painters.
class DiagramSemanticsLayer extends StatelessWidget {
  const DiagramSemanticsLayer({
    super.key,
    required this.scene,
    required this.viewport,
    this.labelResolver,
    this.onTapElement,
    this.onLongPressElement,
    this.maxSemanticNodes = 120,
  });

  final DiagramSceneController scene;
  final DiagramViewportController viewport;
  final DiagramSemanticsLabelResolver? labelResolver;
  final void Function(DiagramElement element)? onTapElement;
  final void Function(DiagramElement element)? onLongPressElement;
  final int maxSemanticNodes;

  @override
  Widget build(BuildContext context) {
    final visible = scene
        .queryVisible(viewport.visibleDiagramRect)
        .where(
          (e) =>
              !e.isRoot &&
              e is! DiagramLabel &&
              ((e.bounds.width > 0 && e.bounds.height > 0) ||
                  (e is DiagramConnection && e.waypoints.length >= 2)),
        )
        .take(maxSemanticNodes)
        .toList();

    return Stack(children: <Widget>[for (final el in visible) _buildNode(el)]);
  }

  Widget _buildNode(DiagramElement el) {
    final rawRect = el is DiagramConnection ? el.bounds.expand(8) : el.bounds;
    final rect = viewport.diagramRectToScreen(rawRect);
    final width = math.max(24.0, rect.width).clamp(1.0, 4096.0);
    final height = math.max(24.0, rect.height).clamp(1.0, 4096.0);
    final left = rect.center.dx - width / 2;
    final top = rect.center.dy - height / 2;
    final selected = scene.diagram.selection.isSelected(el);
    final semanticLabel =
        labelResolver?.call(el) ??
        el.metadata['label'] as String? ??
        el.metadata['name'] as String? ??
        '${el.type} ${el.id}';

    return Positioned(
      left: left,
      top: top,
      width: width,
      height: height,
      child: IgnorePointer(
        child: Semantics(
          container: true,
          button: true,
          selected: selected,
          label: semanticLabel,
          hint: el.type,
          onTap: onTapElement != null ? () => onTapElement!(el) : null,
          onLongPress: onLongPressElement != null
              ? () => onLongPressElement!(el)
              : null,
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
