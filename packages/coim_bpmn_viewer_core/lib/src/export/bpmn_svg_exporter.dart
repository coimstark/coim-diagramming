import 'dart:math' as math;

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../headless_bpmn_viewer.dart';
import '../util/choreography_util.dart';
import '../util/di_util.dart';
import '../util/label_util.dart';
import '../util/model_util.dart';
import 'bpmn_path_map.dart';

/// Rendering customization options for [BpmnSvgExporter].
final class BpmnSvgExportOptions {
  const BpmnSvgExportOptions({
    this.padding = 24.0,
    this.backgroundColor,
    this.defaultStroke = '#22242a',
    this.defaultFill = '#ffffff',
    this.fontFamily = 'Arial, Helvetica, sans-serif',
    this.fontSize = 12.0,
  });

  final double padding;
  final String? backgroundColor;
  final String defaultStroke;
  final String defaultFill;
  final String fontFamily;
  final double fontSize;
}

/// Pure-Dart standalone BPMN 2.0.2 SVG 1.1 exporter using [BpmnPathMap] glyphs,
/// markers, pools/lanes, events, activities, gateways, artifacts, labels, and
/// `color:*`/`bioc:*` styling.
class BpmnSvgExporter {
  const BpmnSvgExporter({this.pathMap = const BpmnPathMap()});

  final BpmnPathMap pathMap;

  static final RegExp _safeHexColorRe = RegExp(
    r'^#(?:[0-9a-fA-F]{3,4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$',
  );
  static final RegExp _safeFuncColorRe = RegExp(
    r'^(?:rgb|rgba|hsl|hsla)\(\s*[\d.\-%+\s,/]+\s*\)$',
    caseSensitive: false,
  );
  static final RegExp _safeNamedColorRe = RegExp(r'^[a-zA-Z]{1,32}$');

  /// Returns [raw] if it matches a safe CSS color literal, otherwise [fallback].
  static String _sanitizeColor(String? raw, String fallback) {
    final safeFallback = _isSafeColor(fallback) ? fallback.trim() : '#22242a';
    if (raw == null) return safeFallback;
    final trimmed = raw.trim();
    if (_isSafeColor(trimmed)) return trimmed;
    return safeFallback;
  }

  static bool _isSafeColor(String value) {
    if (value.isEmpty || value.length > 64) return false;
    final lower = value.toLowerCase();
    if (lower.contains('url(') ||
        lower.contains('expression(') ||
        lower.contains('javascript:') ||
        lower.contains(';') ||
        lower.contains('<') ||
        lower.contains('>') ||
        lower.contains('"') ||
        lower.contains("'")) {
      return false;
    }
    return _safeHexColorRe.hasMatch(value) ||
        _safeFuncColorRe.hasMatch(value) ||
        _safeNamedColorRe.hasMatch(value);
  }

  /// Exports the active diagram of [viewer] to a standalone SVG string.
  String exportViewer(
    HeadlessBpmnViewer viewer, {
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) {
    return exportCanvas(viewer.canvas, options: options);
  }

  /// Exports [canvas] directly (usable without a modeler).
  String exportCanvas(
    DiagramCanvas canvas, {
    BpmnSvgExportOptions options = const BpmnSvgExportOptions(),
  }) {
    final root = canvas.rootElement;
    if (root == null) {
      return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"/>';
    }

    final defaultStroke = _sanitizeColor(options.defaultStroke, '#22242a');
    final defaultFill = _sanitizeColor(options.defaultFill, '#ffffff');
    final safeBg = options.backgroundColor != null
        ? _sanitizeColor(options.backgroundColor, '#ffffff')
        : null;

    final visible = <DiagramElement>[];
    void collect(DiagramElement el) {
      if (el.hidden) return;
      if (!identical(el, root)) {
        visible.add(el);
      }
      if (el is DiagramShape &&
          el.collapsed &&
          (isBpmn(el, 'bpmn:SubProcess') ||
              isBpmn(el, 'bpmn:SubChoreography'))) {
        return;
      }
      if (el is DiagramContainer) {
        for (final c in (el as DiagramContainer).children) {
          collect(c);
        }
      }
    }

    collect(root);

    var minX = double.infinity;
    var minY = double.infinity;
    var maxX = double.negativeInfinity;
    var maxY = double.negativeInfinity;

    for (final el in visible) {
      final b = el.bounds;
      if (b.width <= 0 && b.height <= 0) continue;
      minX = math.min(minX, b.left);
      minY = math.min(minY, b.top);
      maxX = math.max(maxX, b.right);
      maxY = math.max(maxY, b.bottom);
    }

    if (!minX.isFinite) {
      minX = 0;
      minY = 0;
      maxX = 100;
      maxY = 100;
    }

    final vbX = minX - options.padding;
    final vbY = minY - options.padding;
    final vbW = math.max(10.0, (maxX - minX) + options.padding * 2);
    final vbH = math.max(10.0, (maxY - minY) + options.padding * 2);

    final buf = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="utf-8"?>')
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'width="${_n(vbW)}" height="${_n(vbH)}" '
        'viewBox="${_n(vbX)} ${_n(vbY)} ${_n(vbW)} ${_n(vbH)}">',
      );

    if (safeBg != null) {
      buf.writeln(
        '  <rect x="${_n(vbX)}" y="${_n(vbY)}" width="${_n(vbW)}" '
        'height="${_n(vbH)}" fill="${_esc(safeBg)}"/>',
      );
    }

    // Layer order matching bpmn-js / diagram-js:
    // 1. Pools & Lanes (containers behind)
    // 2. Normal shapes & SubProcesses
    // 3. Connections & markers
    // 4. Boundary events
    // 5. Labels
    final poolsAndLanes = <DiagramShape>[];
    final shapes = <DiagramShape>[];
    final connections = <DiagramConnection>[];
    final boundaries = <DiagramShape>[];
    final labels = <DiagramLabel>[];

    final markerPalette = <String, int>{};
    final markerPairs = <({String stroke, String fill})>[];

    int registerMarkerPair(String stroke, String fill) {
      final key = '$stroke|$fill';
      return markerPalette.putIfAbsent(key, () {
        final idx = markerPairs.length;
        markerPairs.add((stroke: stroke, fill: fill));
        return idx;
      });
    }

    registerMarkerPair(defaultStroke, defaultFill);

    for (final el in visible) {
      if (el is DiagramLabel) {
        labels.add(el);
      } else if (el is DiagramConnection) {
        connections.add(el);
        final cStroke = _sanitizeColor(
          getStrokeColor(el, defaultStroke),
          defaultStroke,
        );
        final cFill = _sanitizeColor(
          getFillColor(el, defaultFill),
          defaultFill,
        );
        registerMarkerPair(cStroke, cFill);
      } else if (el is DiagramShape) {
        if (isAnyBpmn(el, const <String>['bpmn:Participant', 'bpmn:Lane'])) {
          poolsAndLanes.add(el);
        } else if (isBpmn(el, 'bpmn:BoundaryEvent')) {
          boundaries.add(el);
        } else {
          shapes.add(el);
        }
      }
    }

    _writeDefs(buf, markerPairs);

    buf.writeln('  <g class="bpmn-layer-containers">');
    for (final s in poolsAndLanes) {
      _renderShape(buf, s, options, defaultFill, defaultStroke);
    }
    buf.writeln('  </g>');

    buf.writeln('  <g class="bpmn-layer-shapes">');
    for (final s in shapes) {
      _renderShape(buf, s, options, defaultFill, defaultStroke);
    }
    buf.writeln('  </g>');

    buf.writeln('  <g class="bpmn-layer-connections">');
    for (final c in connections) {
      final cStroke = _sanitizeColor(
        getStrokeColor(c, defaultStroke),
        defaultStroke,
      );
      final cFill = _sanitizeColor(getFillColor(c, defaultFill), defaultFill);
      final markerIndex = markerPalette['$cStroke|$cFill'] ?? 0;
      _renderConnection(buf, c, markerIndex, cStroke, cFill);
    }
    buf.writeln('  </g>');

    buf.writeln('  <g class="bpmn-layer-boundaries">');
    for (final s in boundaries) {
      _renderShape(buf, s, options, defaultFill, defaultStroke);
    }
    buf.writeln('  </g>');

    buf.writeln('  <g class="bpmn-layer-labels">');
    for (final l in labels) {
      _renderExternalLabel(buf, l, options, defaultStroke);
    }
    buf.writeln('  </g>');

    buf.writeln('</svg>');
    return buf.toString();
  }

  void _writeDefs(
    StringBuffer buf,
    List<({String stroke, String fill})> markerPairs,
  ) {
    buf.writeln('  <defs>');
    for (var i = 0; i < markerPairs.length; i++) {
      final stroke = _esc(markerPairs[i].stroke);
      final fill = _esc(markerPairs[i].fill);
      final suffix = i == 0 ? '' : '-$i';
      buf.writeln(
        '    <marker id="sequenceflow-end$suffix" viewBox="0 0 20 20" refX="11" refY="10" '
        'markerWidth="10" markerHeight="10" orient="auto">'
        '<path d="M 1 5 L 11 10 L 1 15 Z" fill="$stroke" stroke="$stroke" stroke-width="1"/>'
        '</marker>',
      );
      buf.writeln(
        '    <marker id="conditional-flow-start$suffix" viewBox="0 0 20 20" refX="-1" refY="10" '
        'markerWidth="10" markerHeight="10" orient="auto">'
        '<path d="M 0 10 L 8 6 L 16 10 L 8 14 Z" fill="$fill" stroke="$stroke" stroke-width="1.2"/>'
        '</marker>',
      );
      buf.writeln(
        '    <marker id="conditional-default-flow-slash$suffix" viewBox="0 0 20 20" refX="0" refY="10" '
        'markerWidth="10" markerHeight="10" orient="auto">'
        '<path d="M 6 4 L 10 16" stroke="$stroke" stroke-width="1.5" fill="none"/>'
        '</marker>',
      );
      buf.writeln(
        '    <marker id="messageflow-start$suffix" viewBox="0 0 20 20" refX="6" refY="6" '
        'markerWidth="20" markerHeight="20" orient="auto">'
        '<circle cx="6" cy="6" r="3.5" fill="$fill" stroke="$stroke" stroke-width="1.5"/>'
        '</marker>',
      );
      buf.writeln(
        '    <marker id="messageflow-end$suffix" viewBox="0 0 20 20" refX="8.5" refY="5" '
        'markerWidth="20" markerHeight="20" orient="auto">'
        '<path d="m 1 5 l 0 -3 l 7 3 l -7 3 z" fill="$fill" stroke="$stroke" stroke-width="1.5"/>'
        '</marker>',
      );
      buf.writeln(
        '    <marker id="association-start$suffix" viewBox="0 0 20 20" refX="1" refY="10" '
        'markerWidth="10" markerHeight="10" orient="auto">'
        '<path d="M 11 5 L 1 10 L 11 15" fill="none" stroke="$stroke" stroke-width="1.5"/>'
        '</marker>',
      );
      buf.writeln(
        '    <marker id="association-end$suffix" viewBox="0 0 20 20" refX="11" refY="10" '
        'markerWidth="10" markerHeight="10" orient="auto">'
        '<path d="M 1 5 L 11 10 L 1 15" fill="none" stroke="$stroke" stroke-width="1.5"/>'
        '</marker>',
      );
    }
    buf.writeln('  </defs>');
  }

  void _renderShape(
    StringBuffer buf,
    DiagramShape shape,
    BpmnSvgExportOptions options,
    String defaultFill,
    String defaultStroke,
  ) {
    final bo = getBusinessObject(shape);
    if (bo == null) return;
    final fill = _sanitizeColor(getFillColor(shape, defaultFill), defaultFill);
    final stroke = _sanitizeColor(
      getStrokeColor(shape, defaultStroke),
      defaultStroke,
    );
    final labelColor = _sanitizeColor(getLabelColor(shape, stroke), stroke);
    final labelText = getLabel(shape);

    buf.writeln(
      '    <g data-element-id="${_esc(shape.id)}" '
      'transform="translate(${_n(shape.x)} ${_n(shape.y)})">',
    );

    if (bo.instanceOf('bpmn:Participant') || bo.instanceOf('bpmn:Lane')) {
      final horiz = isHorizontal(shape);
      final isParticipant = bo.instanceOf('bpmn:Participant');
      final hasProcess = isParticipant && bo.get('processRef') != null;
      buf.writeln(
        '      <rect x="0" y="0" width="${_n(shape.width)}" height="${_n(shape.height)}" '
        'fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
      );
      if (hasProcess) {
        if (horiz) {
          buf.writeln(
            '      <line x1="30" y1="0" x2="30" y2="${_n(shape.height)}" '
            'stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        } else {
          buf.writeln(
            '      <line x1="0" y1="30" x2="${_n(shape.width)}" y2="30" '
            'stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        }
      }
      if (labelText.isNotEmpty) {
        if (isParticipant && !hasProcess) {
          _renderMultilineText(
            buf,
            text: labelText,
            x: shape.width / 2,
            centerY: shape.height / 2,
            maxWidth: math.max(40.0, shape.width - 16),
            color: labelColor,
            options: options,
          );
        } else if (horiz) {
          final cx = 15.0;
          final cy = shape.height / 2;
          buf.writeln(
            '      <text x="${_n(cx)}" y="${_n(cy)}" text-anchor="middle" '
            'dominant-baseline="middle" transform="rotate(-90 ${_n(cx)} ${_n(cy)})" '
            'fill="${_esc(labelColor)}" font-family="${_esc(options.fontFamily)}" '
            'font-size="${_n(options.fontSize)}">${_esc(labelText)}</text>',
          );
        } else {
          buf.writeln(
            '      <text x="${_n(shape.width / 2)}" y="15" text-anchor="middle" '
            'dominant-baseline="middle" fill="${_esc(labelColor)}" '
            'font-family="${_esc(options.fontFamily)}" '
            'font-size="${_n(options.fontSize)}">${_esc(labelText)}</text>',
          );
        }
      }
      if (isParticipant) {
        final mult = bo.get('participantMultiplicity');
        if (mult is ModdleElement) {
          final max = mult.get('maximum');
          if (max == null || (max is num && max > 1)) {
            final d = pathMap.getScaledPath(
              'MARKER_PARALLEL',
              containerWidth: shape.width,
              containerHeight: shape.height,
              posMx: (shape.width / 2 - 6) / math.max(1.0, shape.width),
              posMy: (shape.height - 15) / math.max(1.0, shape.height),
            );
            buf.writeln(
              '      <path d="$d" fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="2"/>',
            );
          }
        }
      }
    } else if (bo.instanceOf('bpmn:Event')) {
      _renderEvent(buf, shape, bo, fill, stroke);
    } else if (bo.instanceOf('bpmn:Gateway')) {
      _renderGateway(buf, shape, bo, fill, stroke);
    } else if (bo.instanceOf('bpmn:ChoreographyActivity')) {
      _renderChoreographyActivity(
        buf,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        labelText,
        options,
      );
    } else if (bo.instanceOf('bpmn:ConversationNode')) {
      _renderConversationNode(buf, shape, bo, fill, stroke);
    } else if (bo.instanceOf('bpmn:SubProcess')) {
      _renderSubProcess(
        buf,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        labelText,
        options,
      );
    } else if (bo.instanceOf('bpmn:Activity')) {
      _renderActivity(
        buf,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        labelText,
        options,
      );
    } else if (bo.instanceOf('bpmn:DataObjectReference') ||
        bo.instanceOf('bpmn:DataInput') ||
        bo.instanceOf('bpmn:DataOutput')) {
      final pathD = pathMap.getScaledPath(
        'DATA_OBJECT_PATH',
        containerWidth: shape.width,
        containerHeight: shape.height,
        xScaleFactor: 1,
        yScaleFactor: 1,
        posMx: 0.474,
        posMy: 0.296,
      );
      buf.writeln(
        '      <path d="$pathD" fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="2"/>',
      );
      if (bo.instanceOf('bpmn:DataInput')) {
        final arrowD = pathMap.getRawPath('DATA_ARROW');
        buf.writeln(
          '      <path d="$arrowD" fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      } else if (bo.instanceOf('bpmn:DataOutput')) {
        final arrowD = pathMap.getRawPath('DATA_ARROW');
        buf.writeln(
          '      <path d="$arrowD" fill="${_esc(stroke)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      }
      final refObj = bo.get('dataObjectRef');
      final isColl =
          bo.get('isCollection') == true ||
          (refObj is ModdleElement && refObj.get('isCollection') == true);
      if (isColl) {
        final collD = pathMap.getScaledPath(
          'DATA_OBJECT_COLLECTION_PATH',
          containerWidth: shape.width,
          containerHeight: shape.height,
          posMx: (shape.width / 2 - 6) / math.max(1.0, shape.width),
          posMy: (shape.height - 15) / math.max(1.0, shape.height),
        );
        buf.writeln(
          '      <path d="$collD" fill="none" stroke="${_esc(stroke)}" stroke-width="2"/>',
        );
      }
    } else if (bo.instanceOf('bpmn:DataStoreReference')) {
      final pathD = pathMap.getScaledPath(
        'DATA_STORE',
        containerWidth: shape.width,
        containerHeight: shape.height,
        xScaleFactor: 1,
        yScaleFactor: 1,
        posMx: 0,
        posMy: 0.133,
      );
      buf.writeln(
        '      <path d="$pathD" fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="2"/>',
      );
    } else if (bo.instanceOf('bpmn:Group')) {
      buf.writeln(
        '      <rect x="0" y="0" width="${_n(shape.width)}" height="${_n(shape.height)}" '
        'rx="10" ry="10" fill="none" stroke="${_esc(stroke)}" '
        'stroke-width="1.5" stroke-dasharray="10, 6, 0, 6"/>',
      );
    } else if (bo.instanceOf('bpmn:TextAnnotation')) {
      final bracketD = pathMap.getScaledPath(
        'TEXT_ANNOTATION',
        containerWidth: shape.width,
        containerHeight: shape.height,
        xScaleFactor: 1,
        yScaleFactor: shape.height / 30.0,
        posMx: 0,
        posMy: 0,
      );
      buf.writeln(
        '      <path d="$bracketD" fill="none" stroke="${_esc(stroke)}" stroke-width="2"/>',
      );
      if (labelText.isNotEmpty) {
        _renderMultilineText(
          buf,
          text: labelText,
          x: 6,
          topY: 8,
          maxWidth: math.max(30.0, shape.width - 12),
          color: labelColor,
          options: options,
          textAnchor: 'start',
        );
      }
    }

    buf.writeln('    </g>');
  }

  void _renderEvent(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke,
  ) {
    final cx = shape.width / 2;
    final cy = shape.height / 2;
    final r = math.min(cx, cy);
    final isEnd = bo.instanceOf('bpmn:EndEvent');
    final isIntermediate =
        bo.instanceOf('bpmn:IntermediateCatchEvent') ||
        bo.instanceOf('bpmn:IntermediateThrowEvent') ||
        bo.instanceOf('bpmn:BoundaryEvent');
    final dashed = !isInterrupting(shape) ? ' stroke-dasharray="6"' : '';
    final outerWidth = isEnd ? 4.0 : 2.0;

    buf.writeln(
      '      <circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(r)}" '
      'fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="${_n(outerWidth)}"$dashed/>',
    );
    if (isIntermediate) {
      buf.writeln(
        '      <circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(math.max(1.0, r - 3))}" '
        'fill="none" stroke="${_esc(stroke)}" stroke-width="1"$dashed/>',
      );
    }

    final rawDefs = bo.get('eventDefinitions') as List<Object?>? ?? const [];
    final isThrow = bo.instanceOf('bpmn:ThrowEvent');
    final glyphFill = isThrow ? stroke : fill;

    if (rawDefs.length > 1) {
      final isParallel = bo.get('parallelMultiple') == true;
      if (isParallel) {
        final d = pathMap.getScaledPath(
          'EVENT_PARALLEL_MULTIPLE',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.2,
          yScaleFactor: 1.2,
          posMx: 0.458,
          posMy: 0.194,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      } else {
        final d = pathMap.getScaledPath(
          'EVENT_MULTIPLE',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.1,
          yScaleFactor: 1.1,
          posMx: 0.211,
          posMy: 0.36,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      }
      return;
    }

    final def = getEventDefinition(shape);
    if (def != null) {
      if (def.instanceOf('bpmn:MessageEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_MESSAGE',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 0.9,
          yScaleFactor: 0.9,
          posMx: 0.235,
          posMy: 0.315,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
      } else if (def.instanceOf('bpmn:TimerEventDefinition')) {
        buf.writeln(
          '      <circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(r * 0.6)}" '
          'fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
        final wh = pathMap.getScaledPath(
          'EVENT_TIMER_WH',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 0.75,
          yScaleFactor: 0.75,
          posMx: 0.5,
          posMy: 0.5,
        );
        buf.writeln(
          '      <path d="$wh" fill="none" stroke="${_esc(stroke)}" stroke-width="1.4"/>',
        );
        final tickD = pathMap.getScaledPath(
          'EVENT_TIMER_LINE',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 0.75,
          yScaleFactor: 0.75,
          posMx: 0.5,
          posMy: 0.5,
        );
        for (var i = 0; i < 12; i++) {
          buf.writeln(
            '      <path d="$tickD" fill="none" stroke="${_esc(stroke)}" stroke-width="1" '
            'transform="rotate(${i * 30}, ${_n(cx)}, ${_n(cy)})"/>',
          );
        }
      } else if (def.instanceOf('bpmn:SignalEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_SIGNAL',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 0.9,
          yScaleFactor: 0.9,
          posMx: 0.5,
          posMy: 0.2,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
      } else if (def.instanceOf('bpmn:ErrorEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_ERROR',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.1,
          yScaleFactor: 1.1,
          posMx: 0.313,
          posMy: 0.718,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
      } else if (def.instanceOf('bpmn:EscalationEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_ESCALATION',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.0,
          yScaleFactor: 1.0,
          posMx: 0.5,
          posMy: 0.15,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
      } else if (def.instanceOf('bpmn:TerminateEventDefinition')) {
        buf.writeln(
          '      <circle cx="${_n(cx)}" cy="${_n(cy)}" r="${_n(r * 0.55)}" '
          'fill="${_esc(stroke)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      } else if (def.instanceOf('bpmn:LinkEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_LINK',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 0.9,
          yScaleFactor: 0.9,
          posMx: 0.57,
          posMy: 0.263,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
      } else if (def.instanceOf('bpmn:ConditionalEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_CONDITIONAL',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.0,
          yScaleFactor: 1.0,
          posMx: 0.5,
          posMy: 0.222,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      } else if (def.instanceOf('bpmn:CompensateEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_COMPENSATION',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.0,
          yScaleFactor: 1.0,
          posMx: 0.22,
          posMy: 0.5,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(glyphFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
      } else if (def.instanceOf('bpmn:CancelEventDefinition')) {
        final d = pathMap.getScaledPath(
          'EVENT_CANCEL_45',
          containerWidth: shape.width,
          containerHeight: shape.height,
          xScaleFactor: 1.0,
          yScaleFactor: 1.0,
          posMx: 0.638,
          posMy: -0.055,
        );
        final cancelFill = isThrow ? stroke : 'none';
        buf.writeln(
          '      <path d="$d" transform="rotate(45)" '
          'fill="${_esc(cancelFill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      }
    }
  }

  void _renderChoreographyActivity(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke,
    String labelColor,
    String labelText,
    BpmnSvgExportOptions options,
  ) {
    final isCall = bo.instanceOf('bpmn:CallChoreography');
    final isSub = bo.instanceOf('bpmn:SubChoreography');
    final bands = resolveChoreographyBands(shape);
    final w = shape.width;
    final h = shape.height;

    final topTotal = bands.topBands.fold<double>(
      0.0,
      (acc, b) => acc + b.bounds.height,
    );
    final bottomTotal = bands.bottomBands.fold<double>(
      0.0,
      (acc, b) => acc + b.bounds.height,
    );

    // Rounded background box
    buf.writeln(
      '      <rect x="0" y="0" width="${_n(w)}" height="${_n(h)}" rx="10" ry="10" '
      'fill="${_esc(fill)}" stroke="none"/>',
    );

    // Participant bands
    void drawBand(
      ChoreographyBandSpec band, {
      required bool isTop,
      required bool isOuter,
    }) {
      final bx = band.bounds.x - shape.x;
      final by = band.bounds.y - shape.y;
      final bh = band.bounds.height;
      final bandFill = band.isInitiating ? fill : '#e5e7eb';
      if (isOuter) {
        final d = isTop
            ? 'M 10 ${_n(by)} L ${_n(w - 10)} ${_n(by)} Q ${_n(w)} ${_n(by)} ${_n(w)} ${_n(by + 10)} '
                  'L ${_n(w)} ${_n(by + bh)} L 0 ${_n(by + bh)} L 0 ${_n(by + 10)} Q 0 ${_n(by)} 10 ${_n(by)} Z'
            : 'M 0 ${_n(by)} L ${_n(w)} ${_n(by)} L ${_n(w)} ${_n(by + bh - 10)} '
                  'Q ${_n(w)} ${_n(by + bh)} ${_n(w - 10)} ${_n(by + bh)} L 10 ${_n(by + bh)} '
                  'Q 0 ${_n(by + bh)} 0 ${_n(by + bh - 10)} Z';
        buf.writeln(
          '      <path d="$d" fill="${_esc(bandFill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      } else {
        buf.writeln(
          '      <rect x="${_n(bx)}" y="${_n(by)}" width="${_n(w)}" height="${_n(bh)}" '
          'fill="${_esc(bandFill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      }
      if (band.name.isNotEmpty) {
        final textY = by + (band.isMultiInstance ? (bh - 8) / 2 : bh / 2);
        buf.writeln(
          '      <text x="${_n(w / 2)}" y="${_n(textY)}" text-anchor="middle" '
          'dominant-baseline="middle" fill="${_esc(labelColor)}" '
          'font-family="${_esc(options.fontFamily)}" '
          'font-size="${_n(math.max(9.0, options.fontSize - 1))}">${_esc(band.name)}</text>',
        );
      }
      if (band.isMultiInstance) {
        final md = pathMap.getScaledPath(
          'MARKER_PARALLEL',
          absX: w / 2 - 5,
          absY: by + bh - 9,
        );
        buf.writeln(
          '      <path d="$md" fill="none" stroke="${_esc(stroke)}" stroke-width="1.3"/>',
        );
      }
      if (band.isMessageVisible) {
        final envW = 22.0;
        final envH = 14.0;
        final ex = (w - envW) / 2;
        final ey = isTop ? (by - 22.0) : (by + bh + 8.0);
        final stemStartY = isTop ? by : (by + bh);
        final stemEndY = isTop ? (ey + envH) : ey;
        buf.writeln(
          '      <line x1="${_n(w / 2)}" y1="${_n(stemStartY)}" x2="${_n(w / 2)}" y2="${_n(stemEndY)}" '
          'stroke="${_esc(stroke)}" stroke-width="1.2" stroke-dasharray="3, 3"/>',
        );
        final envFill = band.isInitiating ? fill : '#9ca3af';
        final flapStroke = band.isInitiating ? stroke : '#ffffff';
        buf.writeln(
          '      <rect x="${_n(ex)}" y="${_n(ey)}" width="$envW" height="$envH" '
          'fill="${_esc(envFill)}" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
        );
        buf.writeln(
          '      <polyline points="${_n(ex)},${_n(ey)} ${_n(w / 2)},${_n(ey + envH * 0.6)} ${_n(ex + envW)},${_n(ey)}" '
          'fill="none" stroke="${_esc(flapStroke)}" stroke-width="1.2"/>',
        );
      }
    }

    for (var i = 0; i < bands.topBands.length; i++) {
      drawBand(bands.topBands[i], isTop: true, isOuter: i == 0);
    }
    for (var i = 0; i < bands.bottomBands.length; i++) {
      drawBand(
        bands.bottomBands[i],
        isTop: false,
        isOuter: i == bands.bottomBands.length - 1,
      );
    }

    // Outer rounded frame (thick stroke for CallChoreography)
    buf.writeln(
      '      <rect x="0" y="0" width="${_n(w)}" height="${_n(h)}" rx="10" ry="10" '
      'fill="none" stroke="${_esc(stroke)}" stroke-width="${isCall ? '3.5' : '2'}"/>',
    );

    // Activity label inside middle section
    if (labelText.isNotEmpty) {
      final midTop = topTotal;
      final midBottom = h - bottomTotal;
      if (isSub && !shape.collapsed) {
        _renderMultilineText(
          buf,
          text: labelText,
          x: w / 2,
          topY: midTop + 8,
          maxWidth: math.max(40.0, w - 16),
          color: labelColor,
          options: options,
        );
      } else {
        _renderMultilineText(
          buf,
          text: labelText,
          x: w / 2,
          centerY: (midTop + midBottom) / 2,
          maxWidth: math.max(40.0, w - 16),
          color: labelColor,
          options: options,
        );
      }
    }

    // Loop / MI / SubChoreography '+' markers just above bottom bands
    final markerNames = <String>[];
    final loopType = bo.get('loopType') as String?;
    if (loopType == 'Standard') {
      markerNames.add('loop');
    } else if (loopType == 'MultiInstanceParallel') {
      markerNames.add('parallel');
    } else if (loopType == 'MultiInstanceSequential') {
      markerNames.add('sequential');
    }
    if (isSub && shape.collapsed) {
      markerNames.add('sub-process');
    }
    if (markerNames.isNotEmpty) {
      final markerY = math.max(topTotal + 16.0, h - bottomTotal - 20.0);
      final totalWidth = markerNames.length * 16.0;
      final startX = (w - totalWidth) / 2;
      for (var i = 0; i < markerNames.length; i++) {
        final ox = startX + i * 16.0;
        switch (markerNames[i]) {
          case 'sub-process':
            buf.writeln(
              '      <rect x="${_n(ox)}" y="${_n(markerY)}" width="14" height="14" '
              'fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
            );
            final plusD = pathMap.getScaledPath(
              'MARKER_SUB_PROCESS',
              absX: ox + 7,
              absY: markerY + 7,
            );
            buf.writeln(
              '      <path d="$plusD" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
            );
          case 'parallel':
            final d = pathMap.getScaledPath(
              'MARKER_PARALLEL',
              absX: ox + 2,
              absY: markerY,
            );
            buf.writeln(
              '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
            );
          case 'sequential':
            final d = pathMap.getScaledPath(
              'MARKER_SEQUENTIAL',
              absX: ox + 2,
              absY: markerY,
            );
            buf.writeln(
              '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
            );
          case 'loop':
            final d = pathMap.getScaledPath(
              'MARKER_LOOP',
              absX: ox + 7,
              absY: markerY + 12,
            );
            buf.writeln(
              '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
            );
        }
      }
    }
  }

  void _renderConversationNode(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke,
  ) {
    final w = shape.width;
    final h = shape.height;
    final isCall = bo.instanceOf('bpmn:CallConversation');
    final isSub = bo.instanceOf('bpmn:SubConversation');
    final pts = <DiagramPoint>[
      DiagramPoint(w * 0.25, 0),
      DiagramPoint(w * 0.75, 0),
      DiagramPoint(w, h * 0.5),
      DiagramPoint(w * 0.75, h),
      DiagramPoint(w * 0.25, h),
      DiagramPoint(0, h * 0.5),
    ];
    final poly = pts.map((p) => '${_n(p.x)},${_n(p.y)}').join(' ');
    buf.writeln(
      '      <polygon points="$poly" fill="${_esc(fill)}" stroke="${_esc(stroke)}" '
      'stroke-width="${isCall ? '3.5' : '2'}"/>',
    );
    if (isSub) {
      final bx = w / 2 - 5;
      final by = h - 12;
      buf.writeln(
        '      <rect x="${_n(bx)}" y="${_n(by)}" width="10" height="10" '
        'fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
      );
      buf.writeln(
        '      <path d="M ${_n(w / 2)} ${_n(by + 2)} L ${_n(w / 2)} ${_n(by + 8)} '
        'M ${_n(bx + 2)} ${_n(by + 5)} L ${_n(bx + 8)} ${_n(by + 5)}" '
        'fill="none" stroke="${_esc(stroke)}" stroke-width="1.2"/>',
      );
    }
  }

  void _renderGateway(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke,
  ) {
    final w = shape.width;
    final h = shape.height;
    final hw = w / 2;
    final hh = h / 2;
    buf.writeln(
      '      <polygon points="${_n(hw)},0 ${_n(w)},${_n(hh)} ${_n(hw)},${_n(h)} 0,${_n(hh)}" '
      'fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="2"/>',
    );

    if (bo.instanceOf('bpmn:ExclusiveGateway')) {
      final di = getDi(shape);
      if (di?.get('isMarkerVisible') != false) {
        final d = pathMap.getScaledPath(
          'GATEWAY_EXCLUSIVE',
          containerWidth: w,
          containerHeight: h,
          xScaleFactor: 0.4,
          yScaleFactor: 0.4,
          posMx: 0.32,
          posMy: 0.3,
        );
        buf.writeln(
          '      <path d="$d" fill="${_esc(stroke)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      }
    } else if (bo.instanceOf('bpmn:ParallelGateway')) {
      final d = pathMap.getScaledPath(
        'GATEWAY_PARALLEL',
        containerWidth: w,
        containerHeight: h,
        xScaleFactor: 0.6,
        yScaleFactor: 0.6,
        posMx: 0.46,
        posMy: 0.25,
      );
      buf.writeln(
        '      <path d="$d" fill="${_esc(stroke)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
      );
    } else if (bo.instanceOf('bpmn:InclusiveGateway')) {
      buf.writeln(
        '      <circle cx="${_n(hw)}" cy="${_n(hh)}" r="${_n(w * 0.25)}" '
        'fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="2.5"/>',
      );
    } else if (bo.instanceOf('bpmn:ComplexGateway')) {
      final d = pathMap.getScaledPath(
        'GATEWAY_COMPLEX',
        containerWidth: w,
        containerHeight: h,
        xScaleFactor: 0.5,
        yScaleFactor: 0.5,
        posMx: 0.46,
        posMy: 0.26,
      );
      buf.writeln(
        '      <path d="$d" fill="${_esc(stroke)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
      );
    } else if (bo.instanceOf('bpmn:EventBasedGateway')) {
      final gwType = bo.get('eventGatewayType') as String? ?? 'Exclusive';
      final instantiate = bo.get('instantiate') == true;
      buf.writeln(
        '      <circle cx="${_n(hw)}" cy="${_n(hh)}" r="${_n(h * 0.20)}" '
        'fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
      );
      if (gwType == 'Parallel') {
        final d = pathMap.getScaledPath(
          'GATEWAY_PARALLEL',
          containerWidth: w,
          containerHeight: h,
          xScaleFactor: 0.4,
          yScaleFactor: 0.4,
          posMx: 0.474,
          posMy: 0.296,
        );
        buf.writeln(
          '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
        );
      } else {
        if (!instantiate) {
          buf.writeln(
            '      <circle cx="${_n(hw)}" cy="${_n(hh)}" r="${_n(h * 0.26)}" '
            'fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
          );
        }
        final d = pathMap.getScaledPath(
          'GATEWAY_EVENT_BASED',
          containerWidth: w,
          containerHeight: h,
          xScaleFactor: 0.18,
          yScaleFactor: 0.18,
          posMx: 0.36,
          posMy: 0.44,
        );
        buf.writeln(
          '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="2"/>',
        );
      }
    }
  }

  void _renderActivity(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke,
    String labelColor,
    String labelText,
    BpmnSvgExportOptions options,
  ) {
    final isCall = bo.instanceOf('bpmn:CallActivity');
    final strokeW = isCall ? 5.0 : 2.0;
    final escFill = _esc(fill);
    final escStroke = _esc(stroke);

    buf.writeln(
      '      <rect x="0" y="0" width="${_n(shape.width)}" height="${_n(shape.height)}" '
      'rx="10" ry="10" fill="$escFill" stroke="$escStroke" stroke-width="${_n(strokeW)}"/>',
    );

    if (bo.instanceOf('bpmn:UserTask')) {
      final d1 = pathMap.getScaledPath('TASK_TYPE_USER_1', absX: 15, absY: 12);
      final d2 = pathMap.getScaledPath('TASK_TYPE_USER_2', absX: 15, absY: 12);
      final d3 = pathMap.getScaledPath('TASK_TYPE_USER_3', absX: 15, absY: 12);
      buf.writeln(
        '      <path d="$d1" fill="$escFill" stroke="$escStroke" stroke-width="0.8"/>',
      );
      buf.writeln(
        '      <path d="$d2" fill="none" stroke="$escStroke" stroke-width="0.8"/>',
      );
      buf.writeln(
        '      <path d="$d3" fill="$escStroke" stroke="$escStroke" stroke-width="0.8"/>',
      );
    } else if (bo.instanceOf('bpmn:ServiceTask')) {
      buf.writeln(
        '      <circle cx="16" cy="16" r="10" fill="$escFill" stroke="none"/>',
      );
      final d1 = pathMap.getScaledPath('TASK_TYPE_SERVICE', absX: 12, absY: 18);
      buf.writeln(
        '      <path d="$d1" fill="$escFill" stroke="$escStroke" stroke-width="1"/>',
      );
      buf.writeln(
        '      <circle cx="21" cy="20" r="10" fill="$escFill" stroke="none"/>',
      );
      final d2 = pathMap.getScaledPath('TASK_TYPE_SERVICE', absX: 17, absY: 22);
      buf.writeln(
        '      <path d="$d2" fill="$escFill" stroke="$escStroke" stroke-width="1"/>',
      );
    } else if (bo.instanceOf('bpmn:SendTask')) {
      final d = pathMap.getScaledPath(
        'TASK_TYPE_SEND',
        containerWidth: 21,
        containerHeight: 14,
        xScaleFactor: 1,
        yScaleFactor: 1,
        posMx: 0.285,
        posMy: 0.357,
      );
      buf.writeln(
        '      <path d="$d" fill="$escStroke" stroke="$escFill" stroke-width="1"/>',
      );
    } else if (bo.instanceOf('bpmn:ReceiveTask')) {
      if (bo.get('instantiate') == true) {
        buf.writeln(
          '      <circle cx="14" cy="14" r="8.8" fill="$escFill" '
          'stroke="$escStroke" stroke-width="1"/>',
        );
        final d = pathMap.getScaledPath(
          'TASK_TYPE_INSTANTIATING_SEND',
          absX: 7.77,
          absY: 9.52,
        );
        buf.writeln(
          '      <path d="$d" fill="$escFill" stroke="$escStroke" stroke-width="1"/>',
        );
      } else {
        final d = pathMap.getScaledPath(
          'TASK_TYPE_SEND',
          containerWidth: 21,
          containerHeight: 14,
          xScaleFactor: 0.9,
          yScaleFactor: 0.9,
          posMx: 0.3,
          posMy: 0.4,
        );
        buf.writeln(
          '      <path d="$d" fill="$escFill" stroke="$escStroke" stroke-width="1"/>',
        );
      }
    } else if (bo.instanceOf('bpmn:ScriptTask')) {
      final d = pathMap.getScaledPath('TASK_TYPE_SCRIPT', absX: 15, absY: 20);
      buf.writeln(
        '      <path d="$d" fill="$escFill" stroke="$escStroke" stroke-width="0.8"/>',
      );
    } else if (bo.instanceOf('bpmn:ManualTask')) {
      final d = pathMap.getScaledPath('TASK_TYPE_MANUAL', absX: 17, absY: 15);
      buf.writeln(
        '      <path d="$d" fill="$escFill" stroke="$escStroke" stroke-width="0.6"/>',
      );
    } else if (bo.instanceOf('bpmn:BusinessRuleTask')) {
      final dh = pathMap.getScaledPath(
        'TASK_TYPE_BUSINESS_RULE_HEADER',
        absX: 8,
        absY: 8,
      );
      final dm = pathMap.getScaledPath(
        'TASK_TYPE_BUSINESS_RULE_MAIN',
        absX: 8,
        absY: 8,
      );
      buf.writeln(
        '      <path d="$dh" fill="#aaaaaa" stroke="$escStroke" stroke-width="1"/>',
      );
      buf.writeln(
        '      <path d="$dm" fill="$escFill" stroke="$escStroke" stroke-width="1"/>',
      );
    }

    _renderActivityMarkers(
      buf,
      shape,
      bo,
      fill,
      stroke,
      includeSubProcessMarker: isCall,
    );

    if (labelText.isNotEmpty) {
      _renderMultilineText(
        buf,
        text: labelText,
        x: shape.width / 2,
        centerY: shape.height / 2,
        maxWidth: math.max(36.0, shape.width - 16),
        color: labelColor,
        options: options,
      );
    }
  }

  void _renderSubProcess(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke,
    String labelColor,
    String labelText,
    BpmnSvgExportOptions options,
  ) {
    final dashed = isEventSubProcess(shape) ? ' stroke-dasharray="1, 2"' : '';
    buf.writeln(
      '      <rect x="0" y="0" width="${_n(shape.width)}" height="${_n(shape.height)}" '
      'rx="10" ry="10" fill="${_esc(fill)}" stroke="${_esc(stroke)}" '
      'stroke-width="2"$dashed/>',
    );
    if (bo.instanceOf('bpmn:Transaction')) {
      buf.writeln(
        '      <rect x="3" y="3" width="${_n(math.max(4.0, shape.width - 6))}" '
        'height="${_n(math.max(4.0, shape.height - 6))}" rx="7" ry="7" '
        'fill="none" stroke="${_esc(stroke)}" stroke-width="1"/>',
      );
    }

    _renderActivityMarkers(
      buf,
      shape,
      bo,
      fill,
      stroke,
      includeSubProcessMarker: !isExpanded(shape),
    );

    if (labelText.isNotEmpty) {
      if (isExpanded(shape)) {
        _renderMultilineText(
          buf,
          text: labelText,
          x: shape.width / 2,
          topY: 12.0,
          maxWidth: math.max(40.0, shape.width - 20),
          color: labelColor,
          options: options,
        );
      } else {
        _renderMultilineText(
          buf,
          text: labelText,
          x: shape.width / 2,
          centerY: shape.height / 2,
          maxWidth: math.max(40.0, shape.width - 16),
          color: labelColor,
          options: options,
        );
      }
    }
  }

  void _renderActivityMarkers(
    StringBuffer buf,
    DiagramShape shape,
    ModdleElement bo,
    String fill,
    String stroke, {
    bool includeSubProcessMarker = false,
  }) {
    final markers = <String>[];
    if (includeSubProcessMarker) {
      markers.add('subProcess');
    }

    final loop = bo.get('loopCharacteristics') as ModdleElement?;
    if (loop != null) {
      if (loop.instanceOf('bpmn:MultiInstanceLoopCharacteristics')) {
        markers.add(
          loop.get('isSequential') == true ? 'sequential' : 'parallel',
        );
      } else if (loop.instanceOf('bpmn:StandardLoopCharacteristics')) {
        markers.add('loop');
      }
    }
    if (bo.get('isForCompensation') == true) {
      markers.add('compensation');
    }
    if (bo.instanceOf('bpmn:AdHocSubProcess')) {
      markers.add('adhoc');
    }

    if (markers.isEmpty) return;

    const spacing = 18.0;
    const slotSize = 14.0;
    final totalSpan = markers.length * slotSize + (markers.length - 1) * 4.0;
    final startX = shape.width / 2 - totalSpan / 2;
    final baseY = shape.height - 17;

    for (var i = 0; i < markers.length; i++) {
      final ox = startX + i * spacing;
      switch (markers[i]) {
        case 'subProcess':
          buf.writeln(
            '      <rect x="${_n(ox)}" y="${_n(baseY - 3)}" width="14" height="14" '
            'fill="${_esc(fill)}" stroke="${_esc(stroke)}" stroke-width="1"/>',
          );
          final d = pathMap.getScaledPath(
            'MARKER_SUB_PROCESS',
            absX: ox,
            absY: baseY - 3,
          );
          buf.writeln(
            '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        case 'parallel':
          final d = pathMap.getScaledPath(
            'MARKER_PARALLEL',
            absX: ox,
            absY: baseY,
          );
          buf.writeln(
            '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        case 'sequential':
          final d = pathMap.getScaledPath(
            'MARKER_SEQUENTIAL',
            absX: ox,
            absY: baseY,
          );
          buf.writeln(
            '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        case 'loop':
          final d = pathMap.getScaledPath(
            'MARKER_LOOP',
            absX: ox + 7,
            absY: baseY + 12,
          );
          buf.writeln(
            '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        case 'compensation':
          final d = pathMap.getScaledPath(
            'MARKER_COMPENSATION',
            absX: ox,
            absY: baseY + 6,
          );
          buf.writeln(
            '      <path d="$d" fill="none" stroke="${_esc(stroke)}" stroke-width="1.5"/>',
          );
        case 'adhoc':
          final d = pathMap.getScaledPath(
            'MARKER_ADHOC',
            absX: ox,
            absY: baseY + 5,
          );
          buf.writeln(
            '      <path d="$d" fill="${_esc(stroke)}" stroke="${_esc(stroke)}" stroke-width="0.5"/>',
          );
      }
    }
  }

  void _renderConnection(
    StringBuffer buf,
    DiagramConnection conn,
    int markerIndex,
    String stroke,
    String fill,
  ) {
    if (conn.waypoints.length < 2) return;
    final bo = getBusinessObject(conn);
    final suffix = markerIndex == 0 ? '' : '-$markerIndex';
    final pts = conn.waypoints.map((p) => '${_n(p.x)},${_n(p.y)}').join(' ');

    var dash = '';
    var markerStart = '';
    var markerEnd = '';
    var isMessageFlow = false;

    if (bo != null && bo.instanceOf('bpmn:ConversationLink')) {
      buf.writeln(
        '    <g data-element-id="${_esc(conn.id)}">'
        '<polyline points="$pts" fill="none" stroke="${_esc(stroke)}" stroke-width="5" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
        '<polyline points="$pts" fill="none" stroke="${_esc(fill)}" stroke-width="2" '
        'stroke-linecap="round" stroke-linejoin="round"/>'
        '</g>',
      );
      return;
    }

    if (bo != null && bo.instanceOf('bpmn:SequenceFlow')) {
      markerEnd = ' marker-end="url(#sequenceflow-end$suffix)"';
      final srcBo = getBusinessObject(conn.source);
      if (srcBo != null && identical(srcBo.get('default'), bo)) {
        markerStart =
            ' marker-start="url(#conditional-default-flow-slash$suffix)"';
      } else if (bo.get('conditionExpression') != null &&
          conn.source != null &&
          !isBpmn(conn.source, 'bpmn:Gateway')) {
        markerStart = ' marker-start="url(#conditional-flow-start$suffix)"';
      }
    } else if (bo != null && bo.instanceOf('bpmn:MessageFlow')) {
      isMessageFlow = true;
      dash = ' stroke-dasharray="10, 12"';
      markerStart = ' marker-start="url(#messageflow-start$suffix)"';
      markerEnd = ' marker-end="url(#messageflow-end$suffix)"';
    } else if (bo != null &&
        (bo.instanceOf('bpmn:Association') ||
            bo.instanceOf('bpmn:DataAssociation'))) {
      dash = ' stroke-dasharray="0.5, 5"';
      final dir = bo.get('associationDirection');
      if (bo.instanceOf('bpmn:DataAssociation') ||
          dir == 'One' ||
          dir == 'Both') {
        markerEnd = ' marker-end="url(#association-end$suffix)"';
      }
      if (dir == 'Both') {
        markerStart = ' marker-start="url(#association-start$suffix)"';
      }
    }

    buf.writeln(
      '    <polyline data-element-id="${_esc(conn.id)}" points="$pts" '
      'fill="none" stroke="${_esc(stroke)}" stroke-width="2" '
      'stroke-linecap="round" stroke-linejoin="round"'
      '$dash$markerStart$markerEnd/>',
    );

    if (isMessageFlow && bo != null) {
      final di = getDi(conn);
      final visibleKind = di?.get('messageVisibleKind') as String?;
      if (bo.get('messageRef') != null || visibleKind != null) {
        final mid = _polylineMidpoint(conn.waypoints);
        final d = pathMap.getScaledPath(
          'MESSAGE_FLOW_MARKER',
          absX: mid.x,
          absY: mid.y,
        );
        final isInitiating = visibleKind != 'non_initiating';
        final msgFill = isInitiating ? fill : stroke;
        final msgStroke = isInitiating ? stroke : fill;
        buf.writeln(
          '    <path data-element-id="${_esc(conn.id)}_msg" d="$d" '
          'fill="${_esc(msgFill)}" stroke="${_esc(msgStroke)}" stroke-width="1"/>',
        );
      }
    }
  }

  void _renderExternalLabel(
    StringBuffer buf,
    DiagramLabel label,
    BpmnSvgExportOptions options,
    String defaultStroke,
  ) {
    final text = getLabel(label.labelTarget ?? label);
    if (text.isEmpty) return;
    final color = _sanitizeColor(
      getLabelColor(label, defaultStroke),
      defaultStroke,
    );
    _renderMultilineText(
      buf,
      text: text,
      x: label.x + label.width / 2,
      centerY: label.y + label.height / 2,
      maxWidth: math.max(50.0, label.width),
      color: color,
      options: options,
      elementId: label.id,
      indent: '    ',
    );
  }

  static void _renderMultilineText(
    StringBuffer buf, {
    required String text,
    required double x,
    double? centerY,
    double? topY,
    required double maxWidth,
    required String color,
    required BpmnSvgExportOptions options,
    String textAnchor = 'middle',
    String? elementId,
    String indent = '      ',
  }) {
    final lines = _wrapTextLines(text, maxWidth, options.fontSize);
    final lineHeight = options.fontSize * 1.2;
    final firstY = topY != null
        ? topY + options.fontSize * 0.5
        : (centerY ?? 0.0) - ((lines.length - 1) * lineHeight) / 2;

    final idAttr = elementId != null
        ? ' data-element-id="${_esc(elementId)}"'
        : '';
    final baselineAttr = textAnchor == 'start'
        ? 'dominant-baseline="hanging"'
        : 'dominant-baseline="middle"';

    if (lines.length == 1) {
      buf.writeln(
        '$indent<text$idAttr x="${_n(x)}" y="${_n(firstY)}" '
        'text-anchor="$textAnchor" $baselineAttr fill="${_esc(color)}" '
        'font-family="${_esc(options.fontFamily)}" '
        'font-size="${_n(options.fontSize)}">${_esc(lines.first)}</text>',
      );
      return;
    }

    buf.write(
      '$indent<text$idAttr x="${_n(x)}" y="${_n(firstY)}" '
      'text-anchor="$textAnchor" $baselineAttr fill="${_esc(color)}" '
      'font-family="${_esc(options.fontFamily)}" '
      'font-size="${_n(options.fontSize)}">',
    );
    for (var i = 0; i < lines.length; i++) {
      final dy = i == 0 ? '0' : _n(lineHeight);
      buf.write('<tspan x="${_n(x)}" dy="$dy">${_esc(lines[i])}</tspan>');
    }
    buf.writeln('</text>');
  }

  static List<String> _wrapTextLines(
    String text,
    double maxWidth,
    double fontSize,
  ) {
    final maxChars = math.max(6, (maxWidth / (fontSize * 0.55)).floor());
    final lines = <String>[];
    for (final rawLine in text.split('\n')) {
      final trimmed = rawLine.trimRight();
      if (trimmed.isEmpty) {
        lines.add('');
        continue;
      }
      if (trimmed.length <= maxChars) {
        lines.add(trimmed);
        continue;
      }
      final words = trimmed.split(RegExp(r'\s+'));
      final current = StringBuffer();
      for (final word in words) {
        if (current.isEmpty) {
          current.write(word);
        } else if (current.length + 1 + word.length <= maxChars) {
          current.write(' ');
          current.write(word);
        } else {
          lines.add(current.toString());
          current.clear();
          current.write(word);
        }
      }
      if (current.isNotEmpty) {
        lines.add(current.toString());
      }
    }
    return lines.isEmpty ? <String>[text] : lines;
  }

  static DiagramPoint _polylineMidpoint(List<DiagramPoint> waypoints) {
    var total = 0.0;
    for (var i = 1; i < waypoints.length; i++) {
      total += waypoints[i - 1].distanceTo(waypoints[i]);
    }
    if (total <= 0) return waypoints.first;
    final half = total / 2;
    var acc = 0.0;
    for (var i = 1; i < waypoints.length; i++) {
      final a = waypoints[i - 1];
      final b = waypoints[i];
      final seg = a.distanceTo(b);
      if (acc + seg >= half && seg > 0) {
        final t = (half - acc) / seg;
        return DiagramPoint(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t);
      }
      acc += seg;
    }
    return waypoints[waypoints.length ~/ 2];
  }

  static String _n(double v) {
    final r = (v * 100).round() / 100;
    return r == r.roundToDouble() ? r.round().toString() : r.toString();
  }

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');
}

typedef OffsetPair = ({double x, double y});
