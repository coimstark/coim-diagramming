import 'dart:convert';

import '../core/event_bus.dart';
import '../geometry/point.dart';
import '../model/diagram_element.dart';
import '../model/graph_traversal.dart';
import '../modeling/modeling.dart';
import '../rules/rules.dart';

/// Serializable descriptor produced when copying diagram elements.
final class CopyDescriptor {
  const CopyDescriptor({
    required this.sourceId,
    required this.kind,
    required this.type,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.collapsed,
    required this.isFrame,
    required this.waypoints,
    this.hidden = false,
    this.parentSourceId,
    this.hostSourceId,
    this.labelTargetSourceId,
    this.sourceEndpointId,
    this.targetEndpointId,
    this.businessObject,
    this.metadata = const <String, Object?>{},
  });

  factory CopyDescriptor.fromJson(Map<String, Object?> json) {
    final rawWps = json['waypoints'] as List<Object?>? ?? const <Object?>[];
    final wps = rawWps.map((raw) {
      final m = raw! as Map<String, Object?>;
      return DiagramPoint(
        (m['x']! as num).toDouble(),
        (m['y']! as num).toDouble(),
      );
    }).toList();
    return CopyDescriptor(
      sourceId: json['sourceId']! as String,
      kind: json['kind']! as String,
      type: json['type']! as String,
      x: (json['x']! as num).toDouble(),
      y: (json['y']! as num).toDouble(),
      width: (json['width']! as num).toDouble(),
      height: (json['height']! as num).toDouble(),
      collapsed: json['collapsed'] as bool? ?? false,
      isFrame: json['isFrame'] as bool? ?? false,
      hidden: json['hidden'] as bool? ?? false,
      waypoints: wps,
      parentSourceId: json['parentSourceId'] as String?,
      hostSourceId: json['hostSourceId'] as String?,
      labelTargetSourceId: json['labelTargetSourceId'] as String?,
      sourceEndpointId: json['sourceEndpointId'] as String?,
      targetEndpointId: json['targetEndpointId'] as String?,
      metadata: Map<String, Object?>.of(
        (json['metadata'] as Map<Object?, Object?>? ?? const <Object?, Object?>{})
            .cast<String, Object?>(),
      ),
    );
  }

  final String sourceId;
  final String kind; // 'shape' | 'label' | 'connection'
  final String type;
  final double x;
  final double y;
  final double width;
  final double height;
  final bool collapsed;
  final bool isFrame;
  final bool hidden;
  final List<DiagramPoint> waypoints;
  final String? parentSourceId;
  final String? hostSourceId;
  final String? labelTargetSourceId;
  final String? sourceEndpointId;
  final String? targetEndpointId;
  final Object? businessObject;
  final Map<String, Object?> metadata;

  Map<String, Object?> toJson() => <String, Object?>{
        'sourceId': sourceId,
        'kind': kind,
        'type': type,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'collapsed': collapsed,
        'isFrame': isFrame,
        'hidden': hidden,
        'waypoints': waypoints
            .map((w) => <String, Object?>{'x': w.x, 'y': w.y})
            .toList(),
        'parentSourceId': ?parentSourceId,
        'hostSourceId': ?hostSourceId,
        'labelTargetSourceId': ?labelTargetSourceId,
        'sourceEndpointId': ?sourceEndpointId,
        'targetEndpointId': ?targetEndpointId,
        'metadata': Map<String, Object?>.of(metadata),
      };
}

/// Optional callback invoked during paste to clone domain/business objects
/// cleanly (provided by `bpmn_modeler`).
typedef BusinessObjectCloner = Object? Function(
  CopyDescriptor descriptor,
  DiagramElement newElement,
);

/// Optional callback invoked during copy to snapshot a domain/business object
/// without retaining mutable references to live source models.
typedef BusinessObjectSerializer = Object? Function(DiagramElement source);

/// Pure-Dart copy/paste service preserving nested hierarchies, attachers,
/// labels, hidden state, and enclosed connections
/// (`diagram-js/lib/features/copy-paste`).
class CopyPaste {
  CopyPaste({
    required this.elementFactory,
    required this.modeling,
    this.eventBus,
    this.rules,
    this.businessObjectCloner,
    this.businessObjectSnapshotter,
  });

  final DiagramElementFactory elementFactory;
  final Modeling modeling;
  final EventBus? eventBus;
  final Rules? rules;
  BusinessObjectCloner? businessObjectCloner;
  BusinessObjectSerializer? businessObjectSnapshotter;

  List<CopyDescriptor> _clipboard = const <CopyDescriptor>[];
  int _pasteCount = 0;

  bool get hasClipboard => _clipboard.isNotEmpty;
  List<CopyDescriptor> get clipboard => List.unmodifiable(_clipboard);

  /// Captures [elements] and their enclosed subtree into the clipboard.
  List<CopyDescriptor> copy(Iterable<DiagramElement> elements) {
    final input = elements.toList(growable: false);
    if (rules != null) {
      final res = rules!.evaluate('element.copy', <String, Object?>{
        'elements': input,
      });
      if (res == false) return const <CopyDescriptor>[];
    }

    var closure = getClosure(input);
    final extraElements = <DiagramElement>[];
    eventBus?.fire('copyPaste.createTree', <String, Object?>{
      'elements': input,
      'enclosedElements': closure.enclosedElements,
      'extraElements': extraElements,
    });
    if (extraElements.isNotEmpty) {
      closure = getClosure(<DiagramElement>[...input, ...extraElements]);
    }
    final descriptors = <CopyDescriptor>[];
    final includedIds = closure.enclosedElements.map((e) => e.id).toSet();

    for (final el in closure.enclosedElements) {
      final boSnapshot = businessObjectSnapshotter != null
          ? businessObjectSnapshotter!(el)
          : el.businessObject;
      if (el is DiagramLabel) {
        final desc = CopyDescriptor(
          sourceId: el.id,
          kind: 'label',
          type: el.type,
          x: el.x,
          y: el.y,
          width: el.width,
          height: el.height,
          collapsed: el.collapsed,
          isFrame: el.isFrame,
          hidden: el.hidden,
          waypoints: const <DiagramPoint>[],
          parentSourceId:
              el.parent is DiagramElement &&
                      includedIds.contains((el.parent! as DiagramElement).id)
                  ? (el.parent! as DiagramElement).id
                  : null,
          labelTargetSourceId: el.labelTarget?.id,
          businessObject: boSnapshot,
          metadata: Map<String, Object?>.of(el.metadata),
        );
        eventBus?.fire('copyPaste.copyElement', <String, Object?>{
          'descriptor': desc,
          'element': el,
          'elements': closure.enclosedElements,
        });
        descriptors.add(desc);
      } else if (el is DiagramShape) {
        final desc = CopyDescriptor(
          sourceId: el.id,
          kind: 'shape',
          type: el.type,
          x: el.x,
          y: el.y,
          width: el.width,
          height: el.height,
          collapsed: el.collapsed,
          isFrame: el.isFrame,
          hidden: el.hidden,
          waypoints: const <DiagramPoint>[],
          parentSourceId:
              el.parent is DiagramElement &&
                      includedIds.contains((el.parent! as DiagramElement).id)
                  ? (el.parent! as DiagramElement).id
                  : null,
          hostSourceId:
              el.host != null && includedIds.contains(el.host!.id)
                  ? el.host!.id
                  : null,
          businessObject: boSnapshot,
          metadata: Map<String, Object?>.of(el.metadata),
        );
        eventBus?.fire('copyPaste.copyElement', <String, Object?>{
          'descriptor': desc,
          'element': el,
          'elements': closure.enclosedElements,
        });
        descriptors.add(desc);
      }
    }

    for (final conn in closure.enclosedConnections) {
      final boSnapshot = businessObjectSnapshotter != null
          ? businessObjectSnapshotter!(conn)
          : conn.businessObject;
      final desc = CopyDescriptor(
        sourceId: conn.id,
        kind: 'connection',
        type: conn.type,
        x: 0,
        y: 0,
        width: 0,
        height: 0,
        collapsed: false,
        isFrame: false,
        hidden: conn.hidden,
        waypoints: List<DiagramPoint>.of(conn.waypoints),
        parentSourceId:
            conn.parent is DiagramElement &&
                    includedIds.contains((conn.parent! as DiagramElement).id)
                ? (conn.parent! as DiagramElement).id
                : null,
        sourceEndpointId: conn.source?.id,
        targetEndpointId: conn.target?.id,
        businessObject: boSnapshot,
        metadata: Map<String, Object?>.of(conn.metadata),
      );
      eventBus?.fire('copyPaste.copyElement', <String, Object?>{
        'descriptor': desc,
        'element': conn,
        'elements': closure.enclosedElements,
      });
      descriptors.add(desc);
    }

    _clipboard = List<CopyDescriptor>.unmodifiable(descriptors);
    _pasteCount = 0;
    eventBus?.fire('copyPaste.elementsCopied', <String, Object?>{
      'descriptors': _clipboard,
    });
    return _clipboard;
  }

  /// Copies [elements] to the clipboard and deletes them in a single
  /// transaction.
  List<CopyDescriptor> cut(Iterable<DiagramElement> elements) {
    final list = elements.toList(growable: false);
    final copied = copy(list);
    if (copied.isNotEmpty) {
      modeling.removeElements(list);
    }
    return copied;
  }

  /// Serializes the current clipboard (or [descriptors]) to JSON for
  /// cross-document paste.
  String exportClipboardJson([List<CopyDescriptor>? descriptors]) {
    final src = descriptors ?? _clipboard;
    return jsonEncode(src.map((d) => d.toJson()).toList());
  }

  /// Imports descriptors from JSON produced by [exportClipboardJson] into the
  /// active clipboard.
  List<CopyDescriptor> importClipboardJson(String jsonString) {
    final decoded = jsonDecode(jsonString) as List<Object?>;
    final imported = decoded
        .map((e) => CopyDescriptor.fromJson(e! as Map<String, Object?>))
        .toList();
    _clipboard = List<CopyDescriptor>.unmodifiable(imported);
    _pasteCount = 0;
    return _clipboard;
  }

  /// Pastes clipboard contents centered at [position] inside [parent].
  List<DiagramElement> paste({
    required DiagramContainer parent,
    required DiagramPoint position,
    List<CopyDescriptor>? descriptors,
  }) {
    final source = descriptors ?? _clipboard;
    if (source.isEmpty) return const <DiagramElement>[];

    final createdByOldId = <String, DiagramElement>{};
    final createdList = <DiagramElement>[];

    // 1. Instantiate shapes and labels
    for (final d in source) {
      if (d.kind == 'connection') continue;
      final el = d.kind == 'label'
          ? elementFactory.createLabel(
              type: d.type,
              x: d.x,
              y: d.y,
              width: d.width,
              height: d.height,
              metadata: Map<String, Object?>.of(d.metadata),
            )
          : elementFactory.createShape(
              type: d.type,
              x: d.x,
              y: d.y,
              width: d.width,
              height: d.height,
              collapsed: d.collapsed,
              isFrame: d.isFrame,
              metadata: Map<String, Object?>.of(d.metadata),
            );
      el.hidden = d.hidden;
      if (businessObjectCloner != null) {
        el.businessObject = businessObjectCloner!(d, el);
      }
      createdByOldId[d.sourceId] = el;
      createdList.add(el);
    }

    // 2. Instantiate enclosed connections BEFORE wiring labels so connection
    //    `labelTarget` lookups resolve cleanly.
    for (final d in source) {
      if (d.kind != 'connection') continue;
      final src = d.sourceEndpointId != null
          ? createdByOldId[d.sourceEndpointId]
          : null;
      final tgt = d.targetEndpointId != null
          ? createdByOldId[d.targetEndpointId]
          : null;
      if (src == null || tgt == null) continue;
      final conn = elementFactory.createConnection(
        type: d.type,
        waypoints: d.waypoints,
        source: src,
        target: tgt,
        metadata: Map<String, Object?>.of(d.metadata),
      )..hidden = d.hidden;
      if (businessObjectCloner != null) {
        conn.businessObject = businessObjectCloner!(d, conn);
      }
      createdByOldId[d.sourceId] = conn;
      createdList.add(conn);
    }

    // 3. Wire parent / host / labelTarget relationships among all pasted elements
    for (final d in source) {
      final el = createdByOldId[d.sourceId];
      if (el == null) continue;
      if (d.parentSourceId != null) {
        final p = createdByOldId[d.parentSourceId];
        if (p is DiagramContainer) {
          el.parent = p as DiagramContainer;
        }
      }
      if (el is DiagramShape && d.hostSourceId != null) {
        final h = createdByOldId[d.hostSourceId];
        if (h is DiagramShape) {
          el.host = h;
        }
      }
      if (el is DiagramLabel && d.labelTargetSourceId != null) {
        final lt = createdByOldId[d.labelTargetSourceId];
        if (lt != null) {
          el.labelTarget = lt;
        }
      }
      eventBus?.fire('copyPaste.pasteElement', <String, Object?>{
        'descriptor': d,
        'element': el,
        'cache': createdByOldId,
      });
    }

    eventBus?.fire('copyPaste.pasteElements', <String, Object?>{
      'descriptors': source,
      'cache': createdByOldId,
      'elements': createdList,
    });

    if (rules != null &&
        !rules!.allowed('elements.create', <String, Object?>{
          'elements': createdList,
          'target': parent,
          'position': position,
        })) {
      return const <DiagramElement>[];
    }

    _pasteCount++;
    final effectivePosition = descriptors == null && _pasteCount > 1
        ? position.translate((_pasteCount - 1) * 20.0, (_pasteCount - 1) * 20.0)
        : position;

    return modeling.createElements(
      createdList,
      effectivePosition,
      parent,
      hints: const <String, Object?>{'createElementsBehavior': false},
    );
  }

  /// Convenience helper that copies [elements] and immediately pastes them with
  /// [offset].
  List<DiagramElement> duplicate(
    Iterable<DiagramElement> elements, {
    required DiagramContainer parent,
    DiagramPoint offset = const DiagramPoint(30, 30),
  }) {
    final list = elements.toList(growable: false);
    if (list.isEmpty) return const <DiagramElement>[];
    final descriptors = copy(list);
    if (descriptors.isEmpty) return const <DiagramElement>[];

    final shapes = list.whereType<DiagramShape>().toList();
    var center = DiagramPoint.zero;
    if (shapes.isNotEmpty) {
      var minX = shapes.first.x;
      var minY = shapes.first.y;
      var maxX = shapes.first.bounds.right;
      var maxY = shapes.first.bounds.bottom;
      for (final s in shapes.skip(1)) {
        if (s.x < minX) minX = s.x;
        if (s.y < minY) minY = s.y;
        if (s.bounds.right > maxX) maxX = s.bounds.right;
        if (s.bounds.bottom > maxY) maxY = s.bounds.bottom;
      }
      center = DiagramPoint((minX + maxX) / 2, (minY + maxY) / 2);
    }

    return paste(
      parent: parent,
      position: center + offset,
      descriptors: descriptors,
    );
  }
}
