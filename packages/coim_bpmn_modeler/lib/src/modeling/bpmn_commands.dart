import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_core/coim_diagram_core.dart';

import 'bpmn_element_factory.dart';
import 'bpmn_factory.dart';
import 'bpmn_updater.dart';

/// Indentation reserved for nested lane headers inside Participants / Lanes.
const double laneIndentation = 30.0;

// ---------------------------------------------------------------------------
// Lane geometry helpers (matching `bpmn-js/lib/features/modeling/util/LaneUtil.js`)
// ---------------------------------------------------------------------------

({double top, double right, double bottom, double left}) _asTrbl(
  DiagramRect rect,
) => (top: rect.top, right: rect.right, bottom: rect.bottom, left: rect.left);

({double top, double right, double bottom, double left}) _subtractTrbl(
  ({double top, double right, double bottom, double left}) a,
  ({double top, double right, double bottom, double left}) b,
) => (
  top: a.top - b.top,
  right: a.right - b.right,
  bottom: a.bottom - b.bottom,
  left: a.left - b.left,
);

DiagramRect _resizeTrbl(
  DiagramRect bounds,
  ({double top, double right, double bottom, double left}) resize,
) => DiagramRect.fromLTRB(
  bounds.left + resize.left,
  bounds.top + resize.top,
  bounds.right + resize.right,
  bounds.bottom + resize.bottom,
);

/// Recursively collects all child `bpmn:Lane` shapes under [shape] (post-order).
List<DiagramShape> collectLanes(
  DiagramShape shape, [
  List<DiagramShape>? collectedShapes,
]) {
  final result = collectedShapes ?? <DiagramShape>[];
  for (final child in shape.children) {
    if (child is DiagramShape && isBpmn(child, 'bpmn:Lane')) {
      collectLanes(child, result);
      result.add(child);
    }
  }
  return result;
}

/// Returns direct child `bpmn:Lane` shapes of [shape].
List<DiagramShape> getChildLanes(DiagramShape shape) => shape.children
    .whereType<DiagramShape>()
    .where((c) => isBpmn(c, 'bpmn:Lane'))
    .toList();

/// Walks up to the owning `bpmn:Participant`, `bpmn:Process`, or
/// `bpmn:SubProcess` containing [shape], or returns [shape] if none found.
DiagramShape getLanesRoot(DiagramShape shape) {
  DiagramShape? current = shape.parent is DiagramShape
      ? shape.parent! as DiagramShape
      : null;
  while (current != null) {
    if (isAnyBpmn(current, const <String>[
      'bpmn:Participant',
      'bpmn:Process',
      'bpmn:SubProcess',
    ])) {
      return current;
    }
    final next = current.parent;
    current = next is DiagramShape ? next : null;
  }
  return shape;
}

/// Computes balanced resize updates for sibling/parent lanes when resizing
/// [shape] to [newBounds].
List<({DiagramShape shape, DiagramRect newBounds})> computeLanesResize(
  DiagramShape shape,
  DiagramRect newBounds,
) {
  final rootElement = getLanesRoot(shape);
  final initialShapes = isBpmn(rootElement, 'bpmn:Process')
      ? <DiagramShape>[]
      : <DiagramShape>[rootElement];
  final allLanes = collectLanes(rootElement, initialShapes);

  final shapeTrbl = _asTrbl(shape.bounds);
  final shapeNewTrbl = _asTrbl(newBounds);
  final trblResize = _subtractTrbl(shapeNewTrbl, shapeTrbl);
  final isHorizontalLane = isHorizontal(shape);
  final resizeNeeded = <({DiagramShape shape, DiagramRect newBounds})>[];

  for (final other in allLanes) {
    if (identical(other, shape)) continue;

    var topResize = isHorizontalLane ? 0.0 : trblResize.top;
    var rightResize = isHorizontalLane ? trblResize.right : 0.0;
    var bottomResize = isHorizontalLane ? 0.0 : trblResize.bottom;
    var leftResize = isHorizontalLane ? trblResize.left : 0.0;

    final otherTrbl = _asTrbl(other.bounds);

    if (trblResize.top != 0) {
      if ((otherTrbl.bottom - shapeTrbl.top).abs() < 10) {
        bottomResize = shapeNewTrbl.top - otherTrbl.bottom;
      }
      if ((otherTrbl.top - shapeTrbl.top).abs() < 5) {
        topResize = shapeNewTrbl.top - otherTrbl.top;
      }
    }

    if (trblResize.left != 0) {
      if ((otherTrbl.right - shapeTrbl.left).abs() < 10) {
        rightResize = shapeNewTrbl.left - otherTrbl.right;
      }
      if ((otherTrbl.left - shapeTrbl.left).abs() < 5) {
        leftResize = shapeNewTrbl.left - otherTrbl.left;
      }
    }

    if (trblResize.bottom != 0) {
      if ((otherTrbl.top - shapeTrbl.bottom).abs() < 10) {
        topResize = shapeNewTrbl.bottom - otherTrbl.top;
      }
      if ((otherTrbl.bottom - shapeTrbl.bottom).abs() < 5) {
        bottomResize = shapeNewTrbl.bottom - otherTrbl.bottom;
      }
    }

    if (trblResize.right != 0) {
      if ((otherTrbl.left - shapeTrbl.right).abs() < 10) {
        leftResize = shapeNewTrbl.right - otherTrbl.left;
      }
      if ((otherTrbl.right - shapeTrbl.right).abs() < 5) {
        rightResize = shapeNewTrbl.right - otherTrbl.right;
      }
    }

    if (topResize != 0 ||
        rightResize != 0 ||
        bottomResize != 0 ||
        leftResize != 0) {
      resizeNeeded.add((
        shape: other,
        newBounds: _resizeTrbl(other.bounds, (
          top: topResize,
          right: rightResize,
          bottom: bottomResize,
          left: leftResize,
        )),
      ));
    }
  }

  return resizeNeeded;
}

// ---------------------------------------------------------------------------
// Pure-Dart CSS color normalizer (replacing browser canvas helper in SetColorHandler)
// ---------------------------------------------------------------------------

const Map<String, String> _cssNamedColors = <String, String>{
  'aliceblue': '#f0f8ff',
  'antiquewhite': '#faebd7',
  'aqua': '#00ffff',
  'aquamarine': '#7fffd4',
  'azure': '#f0ffff',
  'beige': '#f5f5dc',
  'bisque': '#ffe4c4',
  'black': '#000000',
  'blanchedalmond': '#ffebcd',
  'blue': '#0000ff',
  'blueviolet': '#8a2be2',
  'brown': '#a52a2a',
  'burlywood': '#deb887',
  'cadetblue': '#5f9ea0',
  'chartreuse': '#7fff00',
  'chocolate': '#d2691e',
  'coral': '#ff7f50',
  'cornflowerblue': '#6495ed',
  'cornsilk': '#fff8dc',
  'crimson': '#dc143c',
  'cyan': '#00ffff',
  'darkblue': '#00008b',
  'darkcyan': '#008b8b',
  'darkgoldenrod': '#b8860b',
  'darkgray': '#a9a9a9',
  'darkgreen': '#006400',
  'darkgrey': '#a9a9a9',
  'darkkhaki': '#bdb76b',
  'darkmagenta': '#8b008b',
  'darkolivegreen': '#556b2f',
  'darkorange': '#ff8c00',
  'darkorchid': '#9932cc',
  'darkred': '#8b0000',
  'darksalmon': '#e9967a',
  'darkseagreen': '#8fbc8f',
  'darkslateblue': '#483d8b',
  'darkslategray': '#2f4f4f',
  'darkslategrey': '#2f4f4f',
  'darkturquoise': '#00ced1',
  'darkviolet': '#9400d3',
  'deeppink': '#ff1493',
  'deepskyblue': '#00bfff',
  'dimgray': '#696969',
  'dimgrey': '#696969',
  'dodgerblue': '#1e90ff',
  'firebrick': '#b22222',
  'floralwhite': '#fffaf0',
  'forestgreen': '#228b22',
  'fuchsia': '#ff00ff',
  'gainsboro': '#dcdcdc',
  'ghostwhite': '#f8f8ff',
  'gold': '#ffd700',
  'goldenrod': '#daa520',
  'gray': '#808080',
  'green': '#008000',
  'greenyellow': '#adff2f',
  'grey': '#808080',
  'honeydew': '#f0fff0',
  'hotpink': '#ff69b4',
  'indianred': '#cd5c5c',
  'indigo': '#4b0082',
  'ivory': '#fffff0',
  'khaki': '#f0e68c',
  'lavender': '#e6e6fa',
  'lavenderblush': '#fff0f5',
  'lawngreen': '#7cfc00',
  'lemonchiffon': '#fffacd',
  'lightblue': '#add8e6',
  'lightcoral': '#f08080',
  'lightcyan': '#e0ffff',
  'lightgoldenrodyellow': '#fafad2',
  'lightgray': '#d3d3d3',
  'lightgreen': '#90ee90',
  'lightgrey': '#d3d3d3',
  'lightpink': '#ffb6c1',
  'lightsalmon': '#ffa07a',
  'lightseagreen': '#20b2aa',
  'lightskyblue': '#87cefa',
  'lightslategray': '#778899',
  'lightslategrey': '#778899',
  'lightsteelblue': '#b0c4de',
  'lightyellow': '#ffffe0',
  'lime': '#00ff00',
  'limegreen': '#32cd32',
  'linen': '#faf0e6',
  'magenta': '#ff00ff',
  'maroon': '#800000',
  'mediumaquamarine': '#66cdaa',
  'mediumblue': '#0000cd',
  'mediumorchid': '#ba55d3',
  'mediumpurple': '#9370db',
  'mediumseagreen': '#3cb371',
  'mediumslateblue': '#7b68ee',
  'mediumspringgreen': '#00fa9a',
  'mediumturquoise': '#48d1cc',
  'mediumvioletred': '#c71585',
  'midnightblue': '#191970',
  'mintcream': '#f5fffa',
  'mistyrose': '#ffe4e1',
  'moccasin': '#ffe4b5',
  'navajowhite': '#ffdead',
  'navy': '#000080',
  'oldlace': '#fdf5e6',
  'olive': '#808000',
  'olivedrab': '#6b8e23',
  'orange': '#ffa500',
  'orangered': '#ff4500',
  'orchid': '#da70d6',
  'palegoldenrod': '#eee8aa',
  'palegreen': '#98fb98',
  'paleturquoise': '#afeeee',
  'palevioletred': '#db7093',
  'papayawhip': '#ffefd5',
  'peachpuff': '#ffdab9',
  'peru': '#cd853f',
  'pink': '#ffc0cb',
  'plum': '#dda0dd',
  'powderblue': '#b0e0e6',
  'purple': '#800080',
  'rebeccapurple': '#663399',
  'red': '#ff0000',
  'rosybrown': '#bc8f8f',
  'royalblue': '#4169e1',
  'saddlebrown': '#8b4513',
  'salmon': '#fa8072',
  'sandybrown': '#f4a460',
  'seagreen': '#2e8b57',
  'seashell': '#fff5ee',
  'sienna': '#a0522d',
  'silver': '#c0c0c0',
  'skyblue': '#87ceeb',
  'slateblue': '#6a5acd',
  'slategray': '#708090',
  'slategrey': '#708090',
  'snow': '#fffafa',
  'springgreen': '#00ff7f',
  'steelblue': '#4682b4',
  'tan': '#d2b48c',
  'teal': '#008080',
  'thistle': '#d8bfd8',
  'tomato': '#ff6347',
  'turquoise': '#40e0d0',
  'violet': '#ee82ee',
  'wheat': '#f5deb3',
  'white': '#ffffff',
  'whitesmoke': '#f5f5f5',
  'yellow': '#ffff00',
  'yellowgreen': '#9acd32',
};

final RegExp _hex6Re = RegExp(r'^#([0-9a-fA-F]{6})$');
final RegExp _hex3Re = RegExp(r'^#([0-9a-fA-F]{3})$');
final RegExp _rgbRe = RegExp(
  r'^rgba?\(\s*([0-9]+)\s*,\s*([0-9]+)\s*,\s*([0-9]+)(?:\s*,\s*([0-9]*\.?[0-9]+))?\s*\)$',
  caseSensitive: false,
);

/// Normalizes CSS color inputs (`#rgb`, `#rrggbb`, `rgb(...)`, named CSS color)
/// to lowercase `#rrggbb`, matching `bpmn-js/lib/features/modeling/cmd/SetColorHandler.js`.
String? normalizeBpmnColor(String? color) {
  if (color == null || color.trim().isEmpty) {
    return null;
  }
  final normalized = color.trim().toLowerCase();

  if (_hex6Re.hasMatch(normalized)) {
    return normalized;
  }
  final shortMatch = _hex3Re.firstMatch(normalized);
  if (shortMatch != null) {
    final s = shortMatch.group(1)!;
    return '#${s[0]}${s[0]}${s[1]}${s[1]}${s[2]}${s[2]}';
  }
  final named = _cssNamedColors[normalized];
  if (named != null) {
    return named;
  }
  final rgbMatch = _rgbRe.firstMatch(normalized);
  if (rgbMatch != null) {
    final alphaStr = rgbMatch.group(4);
    if (alphaStr != null && double.parse(alphaStr) < 1.0) {
      throw ArgumentError('invalid color value: $color');
    }
    final r = int.parse(rgbMatch.group(1)!).clamp(0, 255);
    final g = int.parse(rgbMatch.group(2)!).clamp(0, 255);
    final b = int.parse(rgbMatch.group(3)!).clamp(0, 255);
    return '#${r.toRadixString(16).padLeft(2, '0')}'
        '${g.toRadixString(16).padLeft(2, '0')}'
        '${b.toRadixString(16).padLeft(2, '0')}';
  }

  throw ArgumentError('invalid color value: $color');
}

// ---------------------------------------------------------------------------
// 1. UpdatePropertiesHandler (`element.updateProperties`)
// ---------------------------------------------------------------------------

final class UpdatePropertiesHandler extends CommandHandler {
  UpdatePropertiesHandler({
    required this.elementRegistry,
    required this.moddle,
    required this.modeling,
  });

  final ElementRegistry elementRegistry;
  final BpmnModdle moddle;
  final Modeling modeling;

  static const Set<String> _referencePropertyNames = <String>{
    'default',
    'initiatingParticipantRef',
  };

  Map<String, Object?> _unwrapBusinessObjects(Map<String, Object?> props) {
    final result = Map<String, Object?>.of(props);
    for (final name in _referencePropertyNames) {
      if (result.containsKey(name)) {
        result[name] = getBusinessObject(result[name]) ?? result[name];
      }
    }
    return result;
  }

  static Map<String, Object?> _getDiProperties(
    ModdleElement? di,
    Iterable<String> keys,
  ) {
    final result = <String, Object?>{};
    for (final key in keys) {
      result[key] = di?.get(key);
    }
    return result;
  }

  static Map<String, Object?> _getProperties(
    DiagramElement element,
    Map<String, Object?> properties,
  ) {
    final bo = getBusinessObject(element);
    final di = getDi(element);
    final result = <String, Object?>{};
    for (final entry in properties.entries) {
      if (entry.key == 'di') {
        final diMap = entry.value as Map<String, Object?>? ?? const {};
        result['di'] = _getDiProperties(di, diMap.keys);
      } else {
        result[entry.key] = bo?.get(entry.key);
      }
    }
    return result;
  }

  static void _setProperties(
    DiagramElement element,
    Map<String, Object?> properties,
  ) {
    final bo = getBusinessObject(element);
    final di = getDi(element);
    for (final entry in properties.entries) {
      if (entry.key == 'di') {
        if (di != null && entry.value is Map) {
          final diMap = (entry.value as Map).cast<String, Object?>();
          for (final diEntry in diMap.entries) {
            di.set(diEntry.key, diEntry.value);
          }
        }
      } else {
        bo?.set(entry.key, entry.value);
      }
    }
  }

  static bool _isIdChange(Map<String, Object?> props, ModdleElement? bo) {
    return props.containsKey('id') &&
        props['id'] is String &&
        props['id'] != bo?.get('id');
  }

  static final RegExp _ncNameRe = RegExp(
    r'^[A-Za-z_\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u02FF\u0370-\u037D\u037F-\u1FFF]'
    r'[A-Za-z0-9_.\-\u00B7\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u037D\u037F-\u1FFF]*$',
  );

  void _validateNewId(String newId, DiagramElement element, ModdleElement? bo) {
    if (newId.isEmpty || !_ncNameRe.hasMatch(newId)) {
      throw ArgumentError.value(newId, 'id', 'ID must be a valid XML NCName');
    }
    final assignedBo = moddle.ids.assigned(newId) ? moddle.ids[newId] : null;
    if (assignedBo != null && !identical(assignedBo, bo)) {
      throw ArgumentError.value(newId, 'id', 'ID "$newId" is already assigned');
    }
    final existingEl = elementRegistry.get(newId);
    if (existingEl != null && !identical(existingEl, element)) {
      throw ArgumentError.value(
        newId,
        'id',
        'Element with ID "$newId" already exists',
      );
    }
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final element = context['element'] as DiagramElement?;
    if (element == null) {
      throw ArgumentError('element required');
    }

    final changed = <DiagramElement>[element];
    final ids = moddle.ids;
    final bo = getBusinessObject(element);
    final rawProps = context['properties'] as Map<String, Object?>;
    final properties = _unwrapBusinessObjects(rawProps);
    final oldProperties =
        context['oldProperties'] as Map<String, Object?>? ??
        _getProperties(element, properties);

    if (_isIdChange(properties, bo)) {
      final oldId = (bo?.get('id') as String?) ?? element.id;
      final newId = properties['id']! as String;
      _validateNewId(newId, element, bo);

      ids.unclaim(oldId);
      elementRegistry.updateId(element, newId);
      if (bo != null) {
        ids.claim(newId, bo);
      }

      final label = element.label;
      if (label != null && label.id == '${oldId}_label') {
        final newLabelId = '${newId}_label';
        if (elementRegistry.get(newLabelId) == null) {
          context['renamedLabel'] = label;
          context['oldLabelId'] = label.id;
          context['newLabelId'] = newLabelId;
          elementRegistry.updateId(label, newLabelId);
          changed.add(label);
        }
      }
    }

    if (properties.containsKey('default')) {
      final nextDefault = properties['default'];
      if (nextDefault is ModdleElement) {
        final nextId = nextDefault.get('id') as String?;
        final flowEl = nextId != null ? elementRegistry.get(nextId) : null;
        if (flowEl != null) changed.add(flowEl);
      }
      final prevDefault = bo?.get('default');
      if (prevDefault is ModdleElement) {
        final prevId = prevDefault.get('id') as String?;
        final flowEl = prevId != null ? elementRegistry.get(prevId) : null;
        if (flowEl != null) changed.add(flowEl);
      }
    }

    _setProperties(element, properties);
    context['properties'] = properties;
    context['oldProperties'] = oldProperties;
    context['changed'] = changed;
    return changed;
  }

  @override
  void postExecute(CommandContext context) {
    final properties =
        context['properties'] as Map<String, Object?>? ?? const {};
    if (!properties.containsKey('name') &&
        !properties.containsKey('text') &&
        !properties.containsKey('categoryValueRef')) {
      return;
    }

    final element = context['element'] as DiagramElement?;
    final label = element?.label;
    if (label == null || element == null) return;
    final text = getLabel(element);
    if (text.isEmpty) return;

    final newBounds = getExternalLabelBounds(getDi(element), element);
    if (newBounds != label.bounds) {
      modeling.resizeShape(label, newBounds);
    }
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final element = context['element'] as DiagramElement;
    final properties = context['properties'] as Map<String, Object?>;
    final oldProperties = context['oldProperties'] as Map<String, Object?>;
    final bo = getBusinessObject(element);
    final ids = moddle.ids;

    _setProperties(element, oldProperties);

    if (_isIdChange(properties, bo)) {
      final newId = properties['id'];
      final oldId = oldProperties['id'];
      if (newId is String) ids.unclaim(newId);
      if (oldId is String) {
        elementRegistry.updateId(element, oldId);
        if (bo != null) ids.claim(oldId, bo);
      }
      final renamedLabel = context['renamedLabel'] as DiagramLabel?;
      final oldLabelId = context['oldLabelId'] as String?;
      if (renamedLabel != null && oldLabelId != null) {
        elementRegistry.updateId(renamedLabel, oldLabelId);
      }
    }

    return (context['changed'] as List<DiagramElement>?) ??
        <DiagramElement>[element];
  }
}

// ---------------------------------------------------------------------------
// 2. UpdateModdlePropertiesHandler (`element.updateModdleProperties`)
// ---------------------------------------------------------------------------

final class UpdateModdlePropertiesHandler extends CommandHandler {
  UpdateModdlePropertiesHandler(this.elementRegistry);

  final ElementRegistry elementRegistry;

  List<DiagramElement> _getVisualReferences(ModdleElement moddleElement) {
    if (!moddleElement.instanceOf('bpmn:DataObject')) {
      return const <DiagramElement>[];
    }
    return elementRegistry
        .getAll()
        .where(
          (e) =>
              isBpmn(e, 'bpmn:DataObjectReference') &&
              identical(
                getBusinessObject(e)?.get('dataObjectRef'),
                moddleElement,
              ),
        )
        .toList();
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final element = context['element'] as DiagramElement?;
    final moddleElement = context['moddleElement'] as ModdleElement?;
    final properties = context['properties'] as Map<String, Object?>;
    if (moddleElement == null) {
      throw ArgumentError('<moddleElement> required');
    }

    var changed = context['changed'] as List<DiagramElement>?;
    changed ??= <DiagramElement>[
      ..._getVisualReferences(moddleElement),
      ?element,
    ];

    var oldProperties = context['oldProperties'] as Map<String, Object?>?;
    oldProperties ??= <String, Object?>{
      for (final key in properties.keys) key: moddleElement.get(key),
    };

    for (final entry in properties.entries) {
      moddleElement.set(entry.key, entry.value);
    }

    context['oldProperties'] = oldProperties;
    context['changed'] = changed;
    return changed;
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final moddleElement = context['moddleElement'] as ModdleElement;
    final oldProperties = context['oldProperties'] as Map<String, Object?>;
    for (final entry in oldProperties.entries) {
      moddleElement.set(entry.key, entry.value);
    }
    return (context['changed'] as List<DiagramElement>?) ??
        const <DiagramElement>[];
  }
}

// ---------------------------------------------------------------------------
// 3. UpdateCanvasRootHandler (`canvas.updateRoot`)
// ---------------------------------------------------------------------------

final class UpdateCanvasRootHandler extends CommandHandler {
  UpdateCanvasRootHandler(this.canvas);

  final DiagramCanvas canvas;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final newRoot = context['newRoot'] as DiagramRoot;
    final newRootBo = getBusinessObject(newRoot)!;
    final oldRoot = canvas.rootElement!;
    final oldRootBo = getBusinessObject(oldRoot)!;
    final definitions = oldRootBo.moddleParent!;
    final diPlane = getDi(oldRoot)!;

    canvas.setRootElement(newRoot);
    canvas.removeRootElement(oldRoot);

    final rootElements = definitions.get('rootElements') as List<Object?>;
    if (!rootElements.contains(newRootBo)) {
      rootElements.add(newRootBo);
    }
    newRootBo.moddleParent = definitions;

    rootElements.remove(oldRootBo);
    oldRootBo.moddleParent = null;

    oldRoot.di = null;
    diPlane.set('bpmnElement', newRootBo);
    newRoot.di = diPlane;

    context['oldRoot'] = oldRoot;
    return const <DiagramElement>[];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final newRoot = context['newRoot'] as DiagramRoot;
    final newRootBo = getBusinessObject(newRoot)!;
    final oldRoot = context['oldRoot'] as DiagramRoot;
    final oldRootBo = getBusinessObject(oldRoot)!;
    final definitions = newRootBo.moddleParent!;
    final diPlane = getDi(newRoot)!;

    canvas.setRootElement(oldRoot);
    canvas.removeRootElement(newRoot);

    final rootElements = definitions.get('rootElements') as List<Object?>;
    rootElements.remove(newRootBo);
    newRootBo.moddleParent = null;

    if (!rootElements.contains(oldRootBo)) {
      rootElements.add(oldRootBo);
    }
    oldRootBo.moddleParent = definitions;

    newRoot.di = null;
    diPlane.set('bpmnElement', oldRootBo);
    oldRoot.di = diPlane;

    return const <DiagramElement>[];
  }
}

// ---------------------------------------------------------------------------
// 4. AddLaneHandler (`lane.add`)
// ---------------------------------------------------------------------------

final class AddLaneHandler extends CommandHandler {
  AddLaneHandler({required this.modeling, required this.elementFactory});

  final Modeling modeling;
  final BpmnElementFactory elementFactory;

  @override
  void preExecute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    var location = context['location'] as String;

    final lanesRoot = getLanesRoot(shape);
    final isRoot = identical(lanesRoot, shape);
    final laneParent = isRoot ? shape : shape.parent!;
    final existingChildLanes = getChildLanes(laneParent as DiagramShape);
    final isHorizontalLane = isHorizontal(shape);

    if (isHorizontalLane) {
      if (location == 'left') location = 'top';
      if (location == 'right') location = 'bottom';
    } else {
      if (location == 'top') location = 'left';
      if (location == 'bottom') location = 'right';
    }

    if (existingChildLanes.isEmpty) {
      final siblingBounds = isHorizontalLane
          ? DiagramRect(
              shape.x + laneIndentation,
              shape.y,
              shape.width - laneIndentation,
              shape.height,
            )
          : DiagramRect(
              shape.x,
              shape.y + laneIndentation,
              shape.width,
              shape.height - laneIndentation,
            );
      final initialLane = elementFactory.createBpmnShape(
        type: 'bpmn:Lane',
        isHorizontal: isHorizontalLane,
        x: siblingBounds.x,
        y: siblingBounds.y,
        width: siblingBounds.width,
        height: siblingBounds.height,
      );
      modeling.createShape(initialLane, siblingBounds.mid, laneParent);
    }

    // Collect affected shapes in the hierarchy while treating `shape` as leaf
    // so children of other sibling lanes shift cleanly.
    final allAffected = <DiagramShape>[];
    void collect(DiagramShape element) {
      allAffected.add(element);
      if (element.label != null) {
        allAffected.add(element.label!);
      }
      if (identical(element, shape)) return;
      for (final child in element.children) {
        if (child is DiagramShape && !identical(child, shape)) {
          collect(child);
        }
      }
    }

    collect(lanesRoot);

    late final double offset;
    late final double lanePosition;
    late final double spacePos;
    late final SpaceDirection direction;

    switch (location) {
      case 'top':
        offset = -120;
        lanePosition = shape.y;
        spacePos = lanePosition + 10;
        direction = SpaceDirection.north;
      case 'left':
        offset = -120;
        lanePosition = shape.x;
        spacePos = lanePosition + 10;
        direction = SpaceDirection.west;
      case 'bottom':
        offset = 120;
        lanePosition = shape.y + shape.height;
        spacePos = lanePosition - 10;
        direction = SpaceDirection.south;
      case 'right':
        offset = 120;
        lanePosition = shape.x + shape.width;
        spacePos = lanePosition - 10;
        direction = SpaceDirection.east;
      default:
        throw ArgumentError('Invalid lane location: $location');
    }

    final adjustments = calculateSpaceAdjustments(
      allAffected,
      direction,
      spacePos,
    );
    final delta = isHorizontalLane
        ? DiagramPoint(0, offset)
        : DiagramPoint(offset, 0);

    modeling.createSpace(
      adjustments.movingShapes,
      adjustments.resizingShapes,
      delta,
      direction,
      spacePos,
    );

    final newLaneBounds = isHorizontalLane
        ? DiagramRect(
            shape.x + (isRoot ? laneIndentation : 0),
            lanePosition - (location == 'top' ? 120 : 0),
            shape.width - (isRoot ? laneIndentation : 0),
            120,
          )
        : DiagramRect(
            lanePosition - (location == 'left' ? 120 : 0),
            shape.y + (isRoot ? laneIndentation : 0),
            120,
            shape.height - (isRoot ? laneIndentation : 0),
          );

    final newLane = elementFactory.createBpmnShape(
      type: 'bpmn:Lane',
      isHorizontal: isHorizontalLane,
      x: newLaneBounds.x,
      y: newLaneBounds.y,
      width: newLaneBounds.width,
      height: newLaneBounds.height,
    );
    modeling.createShape(newLane, newLaneBounds.mid, laneParent);
    context['newLane'] = newLane;
  }
}

// ---------------------------------------------------------------------------
// 5. ResizeLaneHandler (`lane.resize`)
// ---------------------------------------------------------------------------

final class ResizeLaneHandler extends CommandHandler {
  ResizeLaneHandler(this.modeling);

  final Modeling modeling;

  @override
  void preExecute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final newBounds = context['newBounds'] as DiagramRect;
    final balanced = context['balanced'] as bool?;

    if (balanced != false) {
      _resizeBalanced(shape, newBounds);
    } else {
      _resizeSpace(shape, newBounds);
    }
  }

  void _resizeBalanced(DiagramShape shape, DiagramRect newBounds) {
    final resizeNeeded = computeLanesResize(shape, newBounds);
    modeling.resizeShape(shape, newBounds);
    for (final r in resizeNeeded) {
      modeling.resizeShape(r.shape, r.newBounds);
    }
  }

  void _resizeSpace(DiagramShape shape, DiagramRect newBounds) {
    final shapeTrbl = _asTrbl(shape.bounds);
    final newTrbl = _asTrbl(newBounds);
    final trblDiff = _subtractTrbl(newTrbl, shapeTrbl);
    final lanesRoot = getLanesRoot(shape);

    final allAffected = <DiagramShape>[];
    final allLanes = <DiagramShape>[];
    void collect(DiagramShape element) {
      allAffected.add(element);
      if (isAnyBpmn(element, const <String>['bpmn:Lane', 'bpmn:Participant'])) {
        allLanes.add(element);
      }
      for (final child in element.children) {
        if (child is DiagramShape) collect(child);
      }
    }

    collect(lanesRoot);

    if (trblDiff.bottom != 0 || trblDiff.top != 0) {
      final isBottom = trblDiff.bottom != 0;
      final change = isBottom ? trblDiff.bottom : trblDiff.top;
      final spacePos =
          shape.y + (isBottom ? shape.height : 0) + (isBottom ? -10 : 10);
      final direction = isBottom ? SpaceDirection.south : SpaceDirection.north;

      final adjustments = calculateSpaceAdjustments(
        allAffected,
        direction,
        spacePos,
      );
      modeling.createSpace(
        adjustments.movingShapes,
        adjustments.resizingShapes,
        DiagramPoint(0, change),
        direction,
        spacePos,
      );
    }

    if (trblDiff.left != 0 || trblDiff.right != 0) {
      final isRight = trblDiff.right != 0;
      final change = isRight ? trblDiff.right : trblDiff.left;
      final spacePos =
          shape.x + (isRight ? shape.width : 0) + (isRight ? -10 : 100);
      final direction = isRight ? SpaceDirection.east : SpaceDirection.west;

      final adjustments = calculateSpaceAdjustments(
        allLanes,
        direction,
        spacePos,
      );
      modeling.createSpace(
        adjustments.movingShapes,
        adjustments.resizingShapes,
        DiagramPoint(change, 0),
        direction,
        spacePos,
      );
    }
  }
}

// ---------------------------------------------------------------------------
// 6. SplitLaneHandler (`lane.split`)
// ---------------------------------------------------------------------------

final class SplitLaneHandler extends CommandHandler {
  SplitLaneHandler({required this.modeling, required this.elementFactory});

  final Modeling modeling;
  final BpmnElementFactory elementFactory;

  @override
  void preExecute(CommandContext context) {
    final shape = context['shape'] as DiagramShape;
    final newLanesCount = context['count'] as int;

    final childLanes = getChildLanes(shape);
    final existingLanesCount = childLanes.length;
    if (existingLanesCount > newLanesCount) {
      throw StateError('more than <$newLanesCount> child lanes');
    }

    final isHorizontalLane = isHorizontal(shape);
    final laneBaseSize = isHorizontalLane ? shape.height : shape.width;
    final newLanesSize = (laneBaseSize / newLanesCount).roundToDouble();

    for (var idx = 0; idx < newLanesCount; idx++) {
      final laneSize = idx == newLanesCount - 1
          ? laneBaseSize - (newLanesSize * idx)
          : newLanesSize;

      final laneBounds = isHorizontalLane
          ? DiagramRect(
              shape.x + laneIndentation,
              shape.y + idx * newLanesSize,
              shape.width - laneIndentation,
              laneSize,
            )
          : DiagramRect(
              shape.x + idx * newLanesSize,
              shape.y + laneIndentation,
              laneSize,
              shape.height - laneIndentation,
            );

      if (idx < existingLanesCount) {
        modeling.resizeShape(childLanes[idx], laneBounds);
      } else {
        final newLane = elementFactory.createBpmnShape(
          type: 'bpmn:Lane',
          isHorizontal: isHorizontalLane,
          x: laneBounds.x,
          y: laneBounds.y,
          width: laneBounds.width,
          height: laneBounds.height,
        );
        modeling.createShape(newLane, laneBounds.mid, shape);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 7. UpdateFlowNodeRefsHandler (`lane.updateRefs`)
// ---------------------------------------------------------------------------

final class _FlowNodeLaneUpdate {
  const _FlowNodeLaneUpdate({
    required this.flowNode,
    required this.remove,
    required this.add,
  });

  final ModdleElement flowNode;
  final List<ModdleElement> remove;
  final List<ModdleElement> add;
}

final class UpdateFlowNodeRefsHandler extends CommandHandler {
  static bool _isInLaneShape(DiagramShape element, DiagramShape laneShape) {
    final laneBounds = laneShape.bounds;
    final mid = element.mid;
    return mid.x > laneBounds.left &&
        mid.x < laneBounds.right &&
        mid.y > laneBounds.top &&
        mid.y < laneBounds.bottom;
  }

  List<_FlowNodeLaneUpdate> _computeUpdates(
    List<DiagramShape> flowNodeShapes,
    List<DiagramShape> laneShapes,
  ) {
    final handledNodes = <DiagramElement>{};
    final allFlowNodeShapes = <DiagramShape>[];
    final participantCache = <String, List<DiagramShape>>{};

    void addFlowNodeShape(DiagramShape flowNodeShape) {
      if (handledNodes.add(flowNodeShape)) {
        allFlowNodeShapes.add(flowNodeShape);
      }
    }

    List<DiagramShape> getAllLaneShapes(DiagramShape flowNodeShape) {
      final root = getLanesRoot(flowNodeShape);
      return participantCache.putIfAbsent(root.id, () => collectLanes(root));
    }

    List<ModdleElement> getNewLanes(DiagramShape flowNodeShape) {
      if (flowNodeShape.parent == null) return const <ModdleElement>[];
      return getAllLaneShapes(flowNodeShape)
          .where((l) => _isInLaneShape(flowNodeShape, l))
          .map((shape) => getBusinessObject(shape)!)
          .toList();
    }

    for (final laneShape in laneShapes) {
      final root = getLanesRoot(laneShape);
      if (!handledNodes.add(root)) continue;
      for (final c in root.children) {
        if (c is DiagramShape && isBpmn(c, 'bpmn:FlowNode')) {
          addFlowNodeShape(c);
        }
      }
    }

    for (final s in flowNodeShapes) {
      addFlowNodeShape(s);
    }

    final updates = <_FlowNodeLaneUpdate>[];
    for (final flowNodeShape in allFlowNodeShapes) {
      final flowNode = getBusinessObject(flowNodeShape);
      if (flowNode == null) continue;
      final currentLanes = (flowNode.get('lanes') as List<Object?>)
          .whereType<ModdleElement>()
          .toList();
      final add = getNewLanes(flowNodeShape);
      updates.add(
        _FlowNodeLaneUpdate(flowNode: flowNode, remove: currentLanes, add: add),
      );
    }

    for (final laneShape in laneShapes) {
      if (laneShape.parent != null) continue;
      final lane = getBusinessObject(laneShape);
      if (lane == null) continue;
      final refs = lane.get('flowNodeRef') as List<Object?>;
      for (final fn in refs.whereType<ModdleElement>()) {
        updates.add(
          _FlowNodeLaneUpdate(
            flowNode: fn,
            remove: <ModdleElement>[lane],
            add: const <ModdleElement>[],
          ),
        );
      }
    }

    return updates;
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final updates =
        (context['updates'] as List<_FlowNodeLaneUpdate>?) ??
        (context['updates'] = _computeUpdates(
          (context['flowNodeShapes'] as List?)?.cast<DiagramShape>() ??
              const <DiagramShape>[],
          (context['laneShapes'] as List?)?.cast<DiagramShape>() ??
              const <DiagramShape>[],
        ));

    for (final update in updates) {
      final lanes = update.flowNode.get('lanes') as List<Object?>;
      for (final oldLane in update.remove) {
        lanes.remove(oldLane);
        (oldLane.get('flowNodeRef') as List<Object?>).remove(update.flowNode);
      }
      for (final newLane in update.add) {
        if (!lanes.contains(newLane)) lanes.add(newLane);
        final refs = newLane.get('flowNodeRef') as List<Object?>;
        if (!refs.contains(update.flowNode)) refs.add(update.flowNode);
      }
    }

    return const <DiagramElement>[];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final updates = context['updates'] as List<_FlowNodeLaneUpdate>;
    for (final update in updates) {
      final lanes = update.flowNode.get('lanes') as List<Object?>;
      for (final newLane in update.add) {
        lanes.remove(newLane);
        (newLane.get('flowNodeRef') as List<Object?>).remove(update.flowNode);
      }
      for (final oldLane in update.remove) {
        if (!lanes.contains(oldLane)) lanes.add(oldLane);
        final refs = oldLane.get('flowNodeRef') as List<Object?>;
        if (!refs.contains(update.flowNode)) refs.add(update.flowNode);
      }
    }
    return const <DiagramElement>[];
  }
}

// ---------------------------------------------------------------------------
// 8. UpdateCategoryValueRefsHandler (`group.updateRefs`)
// ---------------------------------------------------------------------------

final class _FlowElementCategoryUpdate {
  const _FlowElementCategoryUpdate({
    required this.businessObject,
    required this.add,
    required this.remove,
  });

  final ModdleElement businessObject;
  final List<ModdleElement> add;
  final List<ModdleElement> remove;
}

final class UpdateCategoryValueRefsHandler extends CommandHandler {
  UpdateCategoryValueRefsHandler({
    required this.bpmnFactory,
    required this.elementRegistry,
    required this.moddle,
  });

  final BpmnFactory bpmnFactory;
  final ElementRegistry elementRegistry;
  final BpmnModdle moddle;

  List<_FlowElementCategoryUpdate> _computeUpdates(
    List<DiagramElement> affectedFlowElements,
    List<({DiagramShape groupShape, ModdleElement? categoryValue})>
    affectedGroupEntries,
  ) {
    final allElements = elementRegistry.getAll().toList(growable: false);

    // Collect all groups in the diagram plus explicitly affected groups so
    // moving a FlowNode checks against stationary Groups and moving a Group
    // checks against stationary FlowNodes.
    final groupShapes = <DiagramShape>{
      for (final e in affectedGroupEntries) e.groupShape,
      for (final el in allElements)
        if (el is DiagramShape &&
            !el.isLabel &&
            isBpmn(el, 'bpmn:Group') &&
            el.parent != null)
          el,
    };

    final flowElements = <DiagramElement>{
      ...affectedFlowElements,
      if (affectedGroupEntries.isNotEmpty)
        for (final el in allElements)
          if (!el.isLabel &&
              el.parent != null &&
              isBpmn(el, 'bpmn:FlowElement'))
            el,
    };

    final managedCategoryValues = <ModdleElement>{
      for (final e in affectedGroupEntries)
        if (e.categoryValue != null) e.categoryValue!,
      for (final g in groupShapes)
        if (getBusinessObject(g)?.get('categoryValueRef')
            case final ModdleElement cv)
          cv,
    };

    final updates = <_FlowElementCategoryUpdate>[];
    for (final el in flowElements) {
      if (el.isLabel || !isBpmn(el, 'bpmn:FlowElement')) continue;
      final bo = getBusinessObject(el);
      if (bo == null) continue;
      final currentRefs =
          (bo.get('categoryValueRef') as List<Object?>?)
              ?.whereType<ModdleElement>()
              .toSet() ??
          <ModdleElement>{};

      final enclosingValues = <ModdleElement>{};
      if (el.parent != null) {
        for (final group in groupShapes) {
          if (group.parent == null) continue;
          final catVal = getBusinessObject(group)?.get('categoryValueRef');
          if (catVal is ModdleElement && group.bounds.containsRect(el.bounds)) {
            enclosingValues.add(catVal);
          }
        }
      }

      final toAdd = enclosingValues
          .where((cv) => !currentRefs.contains(cv))
          .toList();
      final toRemove = currentRefs
          .where(
            (cv) =>
                managedCategoryValues.contains(cv) &&
                !enclosingValues.contains(cv),
          )
          .toList();

      if (toAdd.isNotEmpty || toRemove.isNotEmpty) {
        updates.add(
          _FlowElementCategoryUpdate(
            businessObject: bo,
            add: toAdd,
            remove: toRemove,
          ),
        );
      }
    }
    return updates;
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final updates =
        (context['updates'] as List<_FlowElementCategoryUpdate>?) ??
        (context['updates'] = _computeUpdates(
          (context['affectedFlowElements'] as List?)?.cast<DiagramElement>() ??
              const <DiagramElement>[],
          (context['affectedGroupEntries']
                  as List<
                    ({DiagramShape groupShape, ModdleElement? categoryValue})
                  >?) ??
              const [],
        ));

    for (final u in updates) {
      final refs = u.businessObject.get('categoryValueRef') as List<Object?>?;
      if (refs == null) continue;
      for (final cv in u.remove) {
        refs.remove(cv);
      }
      for (final cv in u.add) {
        if (!refs.contains(cv)) refs.add(cv);
      }
    }
    return const <DiagramElement>[];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final updates = context['updates'] as List<_FlowElementCategoryUpdate>;
    for (final u in updates) {
      final refs = u.businessObject.get('categoryValueRef') as List<Object?>?;
      if (refs == null) continue;
      for (final cv in u.add) {
        refs.remove(cv);
      }
      for (final cv in u.remove) {
        if (!refs.contains(cv)) refs.add(cv);
      }
    }
    return const <DiagramElement>[];
  }
}

// ---------------------------------------------------------------------------
// 9. IdClaimHandler (`id.updateClaim`)
// ---------------------------------------------------------------------------

final class IdClaimHandler extends CommandHandler {
  IdClaimHandler(this.moddle);

  final BpmnModdle moddle;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final id = context['id'] as String?;
    final element = context['element'] as ModdleElement?;
    final claiming = context['claiming'] as bool? ?? false;

    if (id != null && id.isNotEmpty) {
      if (claiming && element != null) {
        moddle.ids.claim(id, element);
      } else if (!claiming) {
        moddle.ids.unclaim(id);
      }
    }
    return const <DiagramElement>[];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final id = context['id'] as String?;
    final element = context['element'] as ModdleElement?;
    final claiming = context['claiming'] as bool? ?? false;

    if (id != null && id.isNotEmpty) {
      if (claiming) {
        moddle.ids.unclaim(id);
      } else if (element != null) {
        moddle.ids.claim(id, element);
      }
    }
    return const <DiagramElement>[];
  }
}

// ---------------------------------------------------------------------------
// 10. SetColorHandler (`element.setColor`)
// ---------------------------------------------------------------------------

final class SetColorHandler extends CommandHandler {
  SetColorHandler(this.commandStack);

  final CommandStack commandStack;

  @override
  void postExecute(CommandContext context) {
    final elements =
        (context['elements'] as List?)?.cast<DiagramElement>() ?? const [];
    final colors = context['colors'] as Map<String, String?>? ?? const {};

    final di = <String, Object?>{};
    if (colors.containsKey('fill')) {
      final hex = normalizeBpmnColor(colors['fill']);
      di['color:background-color'] = hex;
      di['bioc:fill'] = hex;
    }
    if (colors.containsKey('stroke')) {
      final hex = normalizeBpmnColor(colors['stroke']);
      di['color:border-color'] = hex;
      di['bioc:stroke'] = hex;
    }

    for (final element in elements) {
      final elementDi = getDi(element);
      if (elementDi == null) continue;

      if (element.isLabel) {
        final labelDi = elementDi.get('label');
        if (labelDi is! ModdleElement ||
            !labelDi.instanceOf('bpmndi:BPMNLabel')) {
          continue;
        }
        commandStack.execute(
          'element.updateModdleProperties',
          <String, Object?>{
            'element': element,
            'moddleElement': labelDi,
            'properties': <String, Object?>{
              'color:color': di['color:border-color'],
            },
          },
        );
      } else {
        if (!isAnyBpmn(elementDi, const <String>[
          'bpmndi:BPMNEdge',
          'bpmndi:BPMNShape',
        ])) {
          continue;
        }

        final assignedDi = element is DiagramConnection
            ? <String, Object?>{
                if (di.containsKey('color:border-color'))
                  'color:border-color': di['color:border-color'],
                if (di.containsKey('bioc:stroke'))
                  'bioc:stroke': di['bioc:stroke'],
              }
            : Map<String, Object?>.of(di);

        commandStack.execute('element.updateProperties', <String, Object?>{
          'element': element,
          'properties': <String, Object?>{'di': assignedDi},
        });
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 11. UpdateLabelHandler (`element.updateLabel`)
// ---------------------------------------------------------------------------

final class UpdateLabelHandler extends CommandHandler {
  UpdateLabelHandler({required this.modeling, required this.elementFactory});

  final Modeling modeling;
  final BpmnElementFactory elementFactory;

  static bool _isEmptyText(String? label) =>
      label == null || label.trim().isEmpty;

  static List<DiagramElement> _setText(DiagramElement element, String? text) {
    final label = element.label ?? element;
    final labelTarget =
        (element is DiagramLabel ? element.labelTarget : null) ?? element;
    setLabel(label, text);
    return <DiagramElement>[label, labelTarget];
  }

  @override
  void preExecute(CommandContext context) {
    final element = context['element'] as DiagramElement;
    final newLabel = context['newLabel'] as String?;

    if (!element.isLabel &&
        isLabelExternal(element) &&
        !hasExternalLabel(element) &&
        !_isEmptyText(newLabel)) {
      const paddingTop = 7.0;
      final labelCenter = getExternalLabelMid(element);
      final targetCenter = DiagramPoint(
        labelCenter.x,
        labelCenter.y + paddingTop,
      );
      final labelShape = elementFactory.createLabel(
        id: '${element.id}_label',
        labelTarget: element,
        businessObject: element.businessObject,
        di: element.di,
      );
      modeling.createLabel(element, targetCenter, labelShape);
    }
  }

  @override
  List<DiagramElement> execute(CommandContext context) {
    final element = context['element'] as DiagramElement;
    context['oldLabel'] = getLabel(element);
    return _setText(element, context['newLabel'] as String?);
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final element = context['element'] as DiagramElement;
    return _setText(element, context['oldLabel'] as String?);
  }

  @override
  void postExecute(CommandContext context) {
    final element = context['element'] as DiagramElement;
    final label = element.label ?? element;
    final newLabel = context['newLabel'] as String?;
    final newBounds = context['newBounds'] as DiagramRect?;
    final hints = context['hints'] as Map<String, Object?>? ?? const {};

    if (!label.isLabel && !isBpmn(label, 'bpmn:TextAnnotation')) {
      return;
    }

    if (label is DiagramLabel && _isEmptyText(newLabel)) {
      if (hints['removeShape'] != false) {
        modeling.removeShape(
          label,
          hints: const <String, Object?>{'unsetLabel': false},
        );
      }
      return;
    }

    if (newBounds != null && label is DiagramShape) {
      modeling.resizeShape(label, newBounds);
    } else if (label is DiagramLabel && !context.containsKey('newBounds')) {
      final computedBounds = getExternalLabelBounds(getDi(element), element);
      if (computedBounds != label.bounds) {
        modeling.resizeShape(label, computedBounds);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 12. UpdateSemanticParentHandler (`element.updateSemanticParent`)
// ---------------------------------------------------------------------------

final class UpdateSemanticParentHandler extends CommandHandler {
  UpdateSemanticParentHandler(this.bpmnUpdater);

  final BpmnUpdater bpmnUpdater;

  @override
  List<DiagramElement> execute(CommandContext context) {
    final dataStoreBo = context['dataStoreBo'] as ModdleElement;
    final dataStoreDi = context['dataStoreDi'] as ModdleElement?;
    final newSemanticParent = context['newSemanticParent'] as ModdleElement?;
    final newDiParent = context['newDiParent'] as ModdleElement?;

    context['oldSemanticParent'] = dataStoreBo.moddleParent;
    context['oldDiParent'] = dataStoreDi?.moddleParent;

    bpmnUpdater.updateSemanticParent(dataStoreBo, newSemanticParent);
    if (dataStoreDi != null) {
      bpmnUpdater.updateDiParent(dataStoreDi, newDiParent);
    }
    return const <DiagramElement>[];
  }

  @override
  List<DiagramElement> revert(CommandContext context) {
    final dataStoreBo = context['dataStoreBo'] as ModdleElement;
    final dataStoreDi = context['dataStoreDi'] as ModdleElement?;
    final oldSemanticParent = context['oldSemanticParent'] as ModdleElement?;
    final oldDiParent = context['oldDiParent'] as ModdleElement?;

    bpmnUpdater.updateSemanticParent(dataStoreBo, oldSemanticParent);
    if (dataStoreDi != null) {
      bpmnUpdater.updateDiParent(dataStoreDi, oldDiParent);
    }
    return const <DiagramElement>[];
  }
}
