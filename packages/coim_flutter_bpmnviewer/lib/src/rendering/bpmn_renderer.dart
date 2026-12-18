import 'dart:math' as math;

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_viewer_core/coim_bpmn_viewer_core.dart';
import 'package:coim_diagram_flutter_viewer/coim_diagram_flutter_viewer.dart';
import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:flutter/rendering.dart';

import 'bpmn_theme.dart';

/// Native Flutter [DiagramElementRenderer] painting full BPMN 2.0.2 notation
/// directly on [Canvas] using [BpmnPathMap] glyphs and `DiagramRenderCache`.
class BpmnElementRenderer extends DiagramElementRenderer {
  const BpmnElementRenderer({
    this.bpmnTheme,
    this.pathMap = const BpmnPathMap(),
  });

  final BpmnThemeData? bpmnTheme;
  final BpmnPathMap pathMap;

  @override
  int get priority => 1000;

  @override
  bool canRender(DiagramElement element) => getBusinessObject(element) != null;

  @override
  void paintShape(
    Canvas canvas,
    DiagramShape shape,
    DiagramPaintContext context,
  ) {
    final bo = getBusinessObject(shape);
    if (bo == null) return;

    final theme = bpmnTheme ?? BpmnThemeData.light();
    final fill =
        parseCssColor(getFillColor(shape)) ??
        (bo.instanceOf('bpmn:Group')
            ? const Color(0x00000000)
            : theme.defaultFill);
    final customStroke = parseCssColor(getStrokeColor(shape));
    final stroke = customStroke ?? theme.defaultStroke;
    final labelColor =
        parseCssColor(getLabelColor(shape)) ??
        customStroke ??
        theme.defaultLabelColor;

    if (bo.instanceOf('bpmn:Participant') || bo.instanceOf('bpmn:Lane')) {
      _paintPoolOrLane(
        canvas,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        context,
        theme,
      );
    } else if (bo.instanceOf('bpmn:ChoreographyActivity')) {
      _paintChoreographyActivity(
        canvas,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        context,
        theme,
      );
    } else if (bo.instanceOf('bpmn:ConversationNode')) {
      _paintConversationNode(canvas, shape, bo, fill, stroke, context);
    } else if (bo.instanceOf('bpmn:SubProcess')) {
      _paintSubProcess(
        canvas,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        context,
        theme,
      );
    } else if (bo.instanceOf('bpmn:CallActivity')) {
      _paintCallActivity(
        canvas,
        shape,
        bo,
        fill,
        stroke,
        labelColor,
        context,
        theme,
      );
    } else if (bo.instanceOf('bpmn:Activity')) {
      _paintTask(canvas, shape, bo, fill, stroke, labelColor, context, theme);
    } else if (bo.instanceOf('bpmn:Gateway')) {
      _paintGateway(canvas, shape, bo, fill, stroke, context);
    } else if (bo.instanceOf('bpmn:Event')) {
      _paintEvent(canvas, shape, bo, fill, stroke, context);
    } else if (bo.instanceOf('bpmn:DataObjectReference') ||
        bo.instanceOf('bpmn:DataInput') ||
        bo.instanceOf('bpmn:DataOutput')) {
      _paintDataObject(canvas, shape, bo, fill, stroke, context);
    } else if (bo.instanceOf('bpmn:DataStoreReference')) {
      _paintDataStore(canvas, shape, fill, stroke, context);
    } else if (bo.instanceOf('bpmn:Group')) {
      _paintGroup(canvas, shape, stroke);
    } else if (bo.instanceOf('bpmn:TextAnnotation')) {
      _paintTextAnnotation(canvas, shape, bo, stroke, labelColor, context);
    } else {
      const DefaultDiagramRenderer().paintShape(canvas, shape, context);
    }
  }

  @override
  void paintConnection(
    Canvas canvas,
    DiagramConnection connection,
    DiagramPaintContext context,
  ) {
    final bo = getBusinessObject(connection);
    if (bo == null) return;
    final wps = connection.waypoints;
    if (wps.length < 2) return;

    final theme = bpmnTheme ?? BpmnThemeData.light();
    final stroke =
        parseCssColor(getStrokeColor(connection)) ?? theme.defaultStroke;
    final fill = theme.defaultFill;

    final rawPath = _buildRoundedPolylinePath(wps, radius: 5.0);

    if (bo.instanceOf('bpmn:ConversationLink')) {
      canvas.drawPath(
        rawPath,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        rawPath,
        Paint()
          ..color = fill
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      return;
    }

    final isMessageFlow = bo.instanceOf('bpmn:MessageFlow');
    final isAssociation =
        bo.instanceOf('bpmn:Association') ||
        bo.instanceOf('bpmn:DataInputAssociation') ||
        bo.instanceOf('bpmn:DataOutputAssociation');

    final paintPath = isMessageFlow
        ? buildDashedPath(rawPath, 10, 8)
        : isAssociation
        ? buildDashedPath(rawPath, 2.5, 5.5)
        : rawPath;

    canvas.drawPath(
      paintPath,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = (isMessageFlow || isAssociation) ? 1.5 : 2.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final start = Offset(wps.first.x, wps.first.y);
    final second = Offset(wps[1].x, wps[1].y);
    final prev = Offset(wps[wps.length - 2].x, wps[wps.length - 2].y);
    final end = Offset(wps.last.x, wps.last.y);

    if (bo.instanceOf('bpmn:SequenceFlow')) {
      DefaultDiagramRenderer.drawArrowHead(
        canvas: canvas,
        from: prev,
        to: end,
        color: stroke,
        length: 11,
        filled: true,
      );
      final srcBo = connection.source?.businessObject;
      if (srcBo is ModdleElement) {
        if (identical(srcBo.get('default'), bo)) {
          _drawDefaultFlowSlash(canvas, start, second, stroke);
        } else if (bo.get('conditionExpression') != null &&
            !srcBo.instanceOf('bpmn:Gateway')) {
          _drawConditionalDiamond(canvas, start, second, fill, stroke);
        }
      }
    } else if (isMessageFlow) {
      canvas.drawCircle(
        start,
        4.0,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        start,
        4.0,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      _drawOpenTriangleArrow(canvas, prev, end, fill, stroke);

      final di = getDi(connection);
      final visibleKind = di?.get('messageVisibleKind') as String?;
      if (bo.get('messageRef') != null || visibleKind != null) {
        final mid = _polylineMidpoint(wps);
        final isInitiating = visibleKind != 'non_initiating';
        final msgFill = isInitiating ? fill : stroke;
        final msgStroke = isInitiating ? stroke : fill;
        _paintScaledPath(
          canvas,
          connection.id,
          'MESSAGE_FLOW_MARKER',
          0,
          0,
          absX: mid.x,
          absY: mid.y,
          stroke: msgStroke,
          fill: msgFill,
          strokeWidth: 1.0,
          ctx: context,
        );
      }
    } else {
      final dir = bo.get('associationDirection') as String?;
      final hasEndArrow =
          bo.instanceOf('bpmn:DataAssociation') ||
          dir == 'One' ||
          dir == 'Both';
      final hasStartArrow = dir == 'Both';
      if (hasEndArrow) {
        _drawChevronArrow(canvas, prev, end, stroke);
      }
      if (hasStartArrow) {
        _drawChevronArrow(canvas, second, start, stroke);
      }
    }
  }

  @override
  void paintLabel(
    Canvas canvas,
    DiagramLabel label,
    DiagramPaintContext context,
  ) {
    if (context.lod == DiagramLodLevel.overview) return;
    final target = label.labelTarget ?? label;
    final text = getLabel(target);
    if (text.trim().isEmpty) return;

    final theme = bpmnTheme ?? BpmnThemeData.light();
    final customStroke = parseCssColor(getStrokeColor(target));
    final color =
        parseCssColor(getLabelColor(target)) ??
        parseCssColor(getLabelColor(label)) ??
        customStroke ??
        theme.defaultLabelColor;

    final safeW = math.max(label.width + 18.0, 92.0);
    final safeH = math.max(label.height, 32.0);
    final rect = Rect.fromLTWH(
      label.x + (label.width - safeW) / 2,
      label.y,
      safeW,
      safeH,
    );
    DefaultDiagramRenderer.paintCenteredText(
      canvas: canvas,
      text: text,
      bounds: rect,
      style: context.theme.labelStyle.copyWith(color: color),
      cache: context.cache,
      cacheKey:
          '${label.id}::bpmnLbl::$text::${safeW.round()}::${color.toARGB32()}',
      verticalAlignment: Alignment.topCenter,
    );
  }

  // ---- Shape painters ----

  void _paintPoolOrLane(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    Color labelColor,
    DiagramPaintContext ctx,
    BpmnThemeData theme,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final horiz = isHorizontal(shape);
    final isParticipant = bo.instanceOf('bpmn:Participant');
    final hasProcess = isParticipant && bo.get('processRef') != null;
    final fillOpacity = isParticipant ? 0.92 : 0.35;

    canvas.drawRect(
      rect,
      Paint()
        ..color = fill.withValues(alpha: fillOpacity)
        ..style = PaintingStyle.fill,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    if (hasProcess) {
      final headerW = theme.poolHeaderWidth;
      if (horiz) {
        canvas.drawLine(
          Offset(rect.left + headerW, rect.top),
          Offset(rect.left + headerW, rect.bottom),
          Paint()
            ..color = stroke
            ..strokeWidth = 1.5,
        );
      } else {
        canvas.drawLine(
          Offset(rect.left, rect.top + headerW),
          Offset(rect.right, rect.top + headerW),
          Paint()
            ..color = stroke
            ..strokeWidth = 1.5,
        );
      }
    }

    if (isParticipant) {
      final mult = bo.get('participantMultiplicity');
      if (mult is ModdleElement) {
        final max = mult.get('maximum');
        if (max == null || (max is num && max > 1)) {
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_PARALLEL',
            shape.x,
            shape.y,
            containerW: shape.width,
            containerH: shape.height,
            posMx: (shape.width / 2 - 6) / math.max(1.0, shape.width),
            posMy: (shape.height - 15) / math.max(1.0, shape.height),
            stroke: stroke,
            strokeWidth: 2.0,
            ctx: ctx,
          );
        }
      }
    }

    final text = getLabel(shape);
    if (text.trim().isNotEmpty && ctx.lod != DiagramLodLevel.overview) {
      final headerW = theme.poolHeaderWidth;
      if (isParticipant && !hasProcess) {
        DefaultDiagramRenderer.paintCenteredText(
          canvas: canvas,
          text: text,
          bounds: rect.deflate(8),
          style: ctx.theme.labelStyle.copyWith(color: labelColor),
          cache: ctx.cache,
          cacheKey:
              '${shape.id}::poolCollapsed::$text::${rect.width.round()}x${rect.height.round()}::${labelColor.toARGB32()}',
        );
      } else if (horiz) {
        canvas.save();
        canvas.translate(rect.left + headerW / 2, rect.top + rect.height / 2);
        canvas.rotate(-math.pi / 2);
        final headerBox = Rect.fromCenter(
          center: Offset.zero,
          width: math.max(10.0, rect.height - 16),
          height: headerW - 4,
        );
        DefaultDiagramRenderer.paintCenteredText(
          canvas: canvas,
          text: text,
          bounds: headerBox,
          style: ctx.theme.labelStyle.copyWith(color: labelColor),
          cache: ctx.cache,
          cacheKey:
              '${shape.id}::poolH::$text::${rect.height.round()}::${labelColor.toARGB32()}',
        );
        canvas.restore();
      } else {
        final headerBox = Rect.fromLTWH(
          rect.left + 8,
          rect.top + 2,
          rect.width - 16,
          headerW - 4,
        );
        DefaultDiagramRenderer.paintCenteredText(
          canvas: canvas,
          text: text,
          bounds: headerBox,
          style: ctx.theme.labelStyle.copyWith(color: labelColor),
          cache: ctx.cache,
          cacheKey:
              '${shape.id}::poolV::$text::${rect.width.round()}::${labelColor.toARGB32()}',
        );
      }
    }
  }

  void _paintSubProcess(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    Color labelColor,
    DiagramPaintContext ctx,
    BpmnThemeData theme,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(theme.taskBorderRadius),
    );
    final expanded = isExpanded(shape);
    final eventSub = isEventSubProcess(shape);
    final isTx = bo.instanceOf('bpmn:Transaction');

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fill.withValues(alpha: expanded ? 0.92 : 0.96)
        ..style = PaintingStyle.fill,
    );

    final borderPath = Path()..addRRect(rrect);
    final paintedBorder = eventSub
        ? buildDashedPath(borderPath, 2.5, 4.5)
        : borderPath;
    canvas.drawPath(
      paintedBorder,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (isTx) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.deflate(3.5),
          Radius.circular(math.max(2, theme.taskBorderRadius - 3)),
        ),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    _paintActivityMarkers(
      canvas,
      shape,
      bo,
      fill,
      stroke,
      ctx,
      collapsedSub: !expanded,
    );

    // Drilldown pill indicator on collapsed SubProcess with its own plane
    final hasPlane =
        !expanded &&
        ctx.canvas.rootElements.any((r) => r.id == getPlaneIdFromShape(shape));
    if (hasPlane) {
      final pillRect = Rect.fromLTWH(rect.right - 22, rect.bottom - 18, 16, 12);
      final pill = RRect.fromRectAndRadius(pillRect, const Radius.circular(3));
      canvas.drawRRect(
        pill,
        Paint()
          ..color = theme.drilldownBadgeColor.withValues(alpha: 0.14)
          ..style = PaintingStyle.fill,
      );
      canvas.drawRRect(
        pill,
        Paint()
          ..color = theme.drilldownBadgeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1,
      );
      final c = pillRect.center;
      final arrow = Path()
        ..moveTo(c.dx - 3, c.dy)
        ..lineTo(c.dx + 3, c.dy)
        ..moveTo(c.dx + 0.5, c.dy - 2.5)
        ..lineTo(c.dx + 3, c.dy)
        ..lineTo(c.dx + 0.5, c.dy + 2.5);
      canvas.drawPath(
        arrow,
        Paint()
          ..color = theme.drilldownBadgeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    final text = getLabel(shape);
    if (text.trim().isNotEmpty && ctx.lod != DiagramLodLevel.overview) {
      final textBox = expanded
          ? Rect.fromLTWH(rect.left + 8, rect.top + 6, rect.width - 16, 28)
          : rect.deflate(8);
      DefaultDiagramRenderer.paintCenteredText(
        canvas: canvas,
        text: text,
        bounds: textBox,
        style: ctx.theme.labelStyle.copyWith(color: labelColor),
        cache: ctx.cache,
        cacheKey:
            '${shape.id}::subLbl::$text::${expanded ? 1 : 0}::${labelColor.toARGB32()}',
        verticalAlignment: expanded ? Alignment.topCenter : Alignment.center,
      );
    }
  }

  void _paintCallActivity(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    Color labelColor,
    DiagramPaintContext ctx,
    BpmnThemeData theme,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(theme.taskBorderRadius),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );

    _paintActivityMarkers(
      canvas,
      shape,
      bo,
      fill,
      stroke,
      ctx,
      collapsedSub: true,
    );

    final text = getLabel(shape);
    if (text.trim().isNotEmpty && ctx.lod != DiagramLodLevel.overview) {
      DefaultDiagramRenderer.paintCenteredText(
        canvas: canvas,
        text: text,
        bounds: rect.deflate(8),
        style: ctx.theme.labelStyle.copyWith(color: labelColor),
        cache: ctx.cache,
        cacheKey: '${shape.id}::callLbl::$text::${labelColor.toARGB32()}',
      );
    }
  }

  void _paintTask(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    Color labelColor,
    DiagramPaintContext ctx,
    BpmnThemeData theme,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular(theme.taskBorderRadius),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    if (ctx.lod != DiagramLodLevel.overview) {
      _paintTaskBadge(canvas, shape, bo, fill, stroke, ctx);
    }
    _paintActivityMarkers(
      canvas,
      shape,
      bo,
      fill,
      stroke,
      ctx,
      collapsedSub: false,
    );

    final text = getLabel(shape);
    if (text.trim().isNotEmpty && ctx.lod != DiagramLodLevel.overview) {
      DefaultDiagramRenderer.paintCenteredText(
        canvas: canvas,
        text: text,
        bounds: rect.deflate(8),
        style: ctx.theme.labelStyle.copyWith(color: labelColor),
        cache: ctx.cache,
        cacheKey:
            '${shape.id}::taskLbl::$text::${rect.width.round()}::${labelColor.toARGB32()}',
      );
    }
  }

  void _paintTaskBadge(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx,
  ) {
    final ox = shape.x;
    final oy = shape.y;

    if (bo.instanceOf('bpmn:UserTask')) {
      for (final key in const <String>[
        'TASK_TYPE_USER_1',
        'TASK_TYPE_USER_2',
        'TASK_TYPE_USER_3',
      ]) {
        _paintScaledPath(
          canvas,
          shape.id,
          key,
          ox,
          oy,
          absX: 15,
          absY: 12,
          stroke: stroke,
          strokeWidth: 0.8,
          fill: key == 'TASK_TYPE_USER_1'
              ? fill
              : (key == 'TASK_TYPE_USER_3' ? stroke : null),
          ctx: ctx,
        );
      }
    } else if (bo.instanceOf('bpmn:ServiceTask')) {
      canvas.drawCircle(
        Offset(ox + 16, oy + 16),
        8.0,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill,
      );
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_SERVICE',
        ox,
        oy,
        absX: 12,
        absY: 18,
        stroke: stroke,
        strokeWidth: 0.9,
        fill: fill,
        ctx: ctx,
      );
      canvas.drawCircle(
        Offset(ox + 21, oy + 20),
        8.0,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill,
      );
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_SERVICE',
        ox,
        oy,
        absX: 17,
        absY: 22,
        stroke: stroke,
        strokeWidth: 0.9,
        fill: fill,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:SendTask')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_SEND',
        ox,
        oy,
        xScale: 1,
        yScale: 1,
        containerW: 21,
        containerH: 14,
        posMx: 0.285,
        posMy: 0.357,
        stroke: fill,
        strokeWidth: 1.0,
        fill: stroke,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:ReceiveTask')) {
      if (bo.get('instantiate') == true) {
        final c = Offset(ox + 14, oy + 14);
        canvas.drawCircle(
          c,
          8.8,
          Paint()
            ..color = fill
            ..style = PaintingStyle.fill,
        );
        canvas.drawCircle(
          c,
          8.8,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0,
        );
        _paintScaledPath(
          canvas,
          shape.id,
          'TASK_TYPE_INSTANTIATING_SEND',
          ox,
          oy,
          absX: 7.77,
          absY: 9.52,
          stroke: stroke,
          strokeWidth: 1.0,
          fill: fill,
          ctx: ctx,
        );
      } else {
        _paintScaledPath(
          canvas,
          shape.id,
          'TASK_TYPE_SEND',
          ox,
          oy,
          xScale: 0.9,
          yScale: 0.9,
          containerW: 21,
          containerH: 14,
          posMx: 0.3,
          posMy: 0.4,
          stroke: stroke,
          strokeWidth: 1.0,
          fill: fill,
          ctx: ctx,
        );
      }
    } else if (bo.instanceOf('bpmn:ManualTask')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_MANUAL',
        ox,
        oy,
        absX: 17,
        absY: 15,
        stroke: stroke,
        strokeWidth: 0.6,
        fill: fill,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:BusinessRuleTask')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_BUSINESS_RULE_HEADER',
        ox,
        oy,
        absX: 8,
        absY: 8,
        stroke: stroke,
        strokeWidth: 1.0,
        fill: Color.lerp(fill, stroke, 0.28) ?? const Color(0xFFAAAAAA),
        ctx: ctx,
      );
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_BUSINESS_RULE_MAIN',
        ox,
        oy,
        absX: 8,
        absY: 8,
        stroke: stroke,
        strokeWidth: 1.0,
        fill: fill,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:ScriptTask')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'TASK_TYPE_SCRIPT',
        ox,
        oy,
        absX: 15,
        absY: 20,
        stroke: stroke,
        strokeWidth: 0.8,
        fill: fill,
        ctx: ctx,
      );
    }
  }

  void _paintActivityMarkers(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx, {
    required bool collapsedSub,
  }) {
    if (ctx.lod == DiagramLodLevel.overview) return;

    final markers = <String>[];
    if (collapsedSub) markers.add('subProcess');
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
          final box = Rect.fromLTWH(shape.x + ox, shape.y + baseY - 3, 14, 14);
          canvas.drawRect(
            box,
            Paint()
              ..color = fill
              ..style = PaintingStyle.fill,
          );
          canvas.drawRect(
            box,
            Paint()
              ..color = stroke
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_SUB_PROCESS',
            shape.x,
            shape.y,
            absX: ox,
            absY: baseY - 3,
            stroke: stroke,
            strokeWidth: 1.5,
            ctx: ctx,
          );
        case 'parallel':
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_PARALLEL',
            shape.x,
            shape.y,
            absX: ox,
            absY: baseY,
            stroke: stroke,
            strokeWidth: 1.5,
            ctx: ctx,
          );
        case 'sequential':
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_SEQUENTIAL',
            shape.x,
            shape.y,
            absX: ox,
            absY: baseY,
            stroke: stroke,
            strokeWidth: 1.5,
            ctx: ctx,
          );
        case 'loop':
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_LOOP',
            shape.x,
            shape.y,
            absX: ox + 7,
            absY: baseY + 12,
            stroke: stroke,
            strokeWidth: 1.5,
            ctx: ctx,
          );
        case 'compensation':
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_COMPENSATION',
            shape.x,
            shape.y,
            absX: ox,
            absY: baseY + 6,
            stroke: stroke,
            strokeWidth: 1.5,
            ctx: ctx,
          );
        case 'adhoc':
          _paintScaledPath(
            canvas,
            shape.id,
            'MARKER_ADHOC',
            shape.x,
            shape.y,
            absX: ox,
            absY: baseY + 5,
            stroke: stroke,
            fill: stroke,
            strokeWidth: 0.5,
            ctx: ctx,
          );
      }
    }
  }

  void _paintChoreographyActivity(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    Color labelColor,
    DiagramPaintContext ctx,
    BpmnThemeData theme,
  ) {
    final isCall = bo.instanceOf('bpmn:CallChoreography');
    final isSub = bo.instanceOf('bpmn:SubChoreography');
    final isDark = theme.defaultFill.computeLuminance() < 0.5;
    final nonInitFill = isDark
        ? const Color(0xFF334155)
        : const Color(0xFFE5E7EB);

    final bands = resolveChoreographyBands(shape);
    final topTotal = bands.topBands.fold<double>(
      0.0,
      (acc, b) => acc + b.bounds.height,
    );
    final bottomTotal = bands.bottomBands.fold<double>(
      0.0,
      (acc, b) => acc + b.bounds.height,
    );

    final outerRect = Rect.fromLTWH(
      shape.x,
      shape.y,
      shape.width,
      shape.height,
    );
    final outerRRect = RRect.fromRectAndRadius(
      outerRect,
      const Radius.circular(10),
    );

    canvas.drawRRect(
      outerRRect,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );

    void drawBand(ChoreographyBandSpec band, {required bool isTop}) {
      final bRect = Rect.fromLTWH(
        band.bounds.x,
        band.bounds.y,
        shape.width,
        band.bounds.height,
      );
      final bandFill = band.isInitiating ? fill : nonInitFill;

      canvas.save();
      canvas.clipRRect(outerRRect);
      canvas.drawRect(
        bRect,
        Paint()
          ..color = bandFill
          ..style = PaintingStyle.fill,
      );
      final dividerY = isTop ? bRect.bottom : bRect.top;
      canvas.drawLine(
        Offset(bRect.left, dividerY),
        Offset(bRect.right, dividerY),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.restore();

      if (ctx.lod != DiagramLodLevel.overview && band.name.isNotEmpty) {
        final labelRect = Rect.fromLTWH(
          bRect.left + 4,
          bRect.top,
          math.max(10.0, bRect.width - 8),
          band.isMultiInstance ? math.max(8.0, bRect.height - 9) : bRect.height,
        );
        final bandStyle = ctx.theme.labelStyle.copyWith(
          color: labelColor,
          fontSize: math.max(9.0, (ctx.theme.labelStyle.fontSize ?? 12.0) - 1),
        );
        DefaultDiagramRenderer.paintCenteredText(
          canvas: canvas,
          text: band.name,
          bounds: labelRect,
          style: bandStyle,
          cache: ctx.cache,
          cacheKey:
              '${shape.id}::chorBand::${band.name}::${bRect.width.round()}::${labelColor.toARGB32()}',
        );
      }

      if (band.isMultiInstance && ctx.lod != DiagramLodLevel.overview) {
        _paintScaledPath(
          canvas,
          shape.id,
          'MARKER_PARALLEL',
          bRect.left,
          bRect.top,
          absX: bRect.width / 2 - 5,
          absY: bRect.height - 9,
          stroke: stroke,
          strokeWidth: 1.3,
          ctx: ctx,
        );
      }

      if (band.isMessageVisible && ctx.lod != DiagramLodLevel.overview) {
        const envW = 22.0;
        const envH = 14.0;
        final cx = bRect.left + bRect.width / 2;
        final ex = cx - envW / 2;
        final ey = isTop ? (bRect.top - 22.0) : (bRect.bottom + 8.0);
        final stemStartY = isTop ? bRect.top : bRect.bottom;
        final stemEndY = isTop ? (ey + envH) : ey;
        final stemPath = Path()
          ..moveTo(cx, stemStartY)
          ..lineTo(cx, stemEndY);
        canvas.drawPath(
          buildDashedPath(stemPath, 3, 3),
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        final envRect = Rect.fromLTWH(ex, ey, envW, envH);
        final envFill = band.isInitiating ? fill : const Color(0xFF9CA3AF);
        final flapColor = band.isInitiating ? stroke : const Color(0xFFFFFFFF);
        canvas.drawRect(
          envRect,
          Paint()
            ..color = envFill
            ..style = PaintingStyle.fill,
        );
        canvas.drawRect(
          envRect,
          Paint()
            ..color = stroke
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
        final flap = Path()
          ..moveTo(ex, ey)
          ..lineTo(cx, ey + envH * 0.6)
          ..lineTo(ex + envW, ey);
        canvas.drawPath(
          flap,
          Paint()
            ..color = flapColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2,
        );
      }
    }

    for (final b in bands.topBands) {
      drawBand(b, isTop: true);
    }
    for (final b in bands.bottomBands) {
      drawBand(b, isTop: false);
    }

    canvas.drawRRect(
      outerRRect,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = isCall ? 3.5 : 2.0,
    );

    final text = getLabel(shape);
    if (text.trim().isNotEmpty && ctx.lod != DiagramLodLevel.overview) {
      final midTop = shape.y + topTotal;
      final midBottom = shape.y + shape.height - bottomTotal;
      final midHeight = math.max(16.0, midBottom - midTop);
      final labelRect = (isSub && !shape.collapsed)
          ? Rect.fromLTWH(
              shape.x + 8,
              midTop + 6,
              math.max(20.0, shape.width - 16),
              24,
            )
          : Rect.fromLTWH(
              shape.x + 8,
              midTop,
              math.max(20.0, shape.width - 16),
              midHeight,
            );
      DefaultDiagramRenderer.paintCenteredText(
        canvas: canvas,
        text: text,
        bounds: labelRect,
        style: ctx.theme.labelStyle.copyWith(color: labelColor),
        cache: ctx.cache,
        cacheKey:
            '${shape.id}::chorLbl::$text::${shape.width.round()}::${labelColor.toARGB32()}',
      );
    }

    if (ctx.lod != DiagramLodLevel.overview) {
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
        final markerY = math.max(
          topTotal + 16.0,
          shape.height - bottomTotal - 20.0,
        );
        final totalWidth = markerNames.length * 16.0;
        final startX = (shape.width - totalWidth) / 2;
        for (var i = 0; i < markerNames.length; i++) {
          final ox = startX + i * 16.0;
          switch (markerNames[i]) {
            case 'sub-process':
              final box = Rect.fromLTWH(
                shape.x + ox,
                shape.y + markerY,
                14,
                14,
              );
              canvas.drawRect(
                box,
                Paint()
                  ..color = fill
                  ..style = PaintingStyle.fill,
              );
              canvas.drawRect(
                box,
                Paint()
                  ..color = stroke
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 1.0,
              );
              _paintScaledPath(
                canvas,
                shape.id,
                'MARKER_SUB_PROCESS',
                shape.x,
                shape.y,
                absX: ox,
                absY: markerY,
                stroke: stroke,
                strokeWidth: 1.5,
                ctx: ctx,
              );
            case 'parallel':
              _paintScaledPath(
                canvas,
                shape.id,
                'MARKER_PARALLEL',
                shape.x,
                shape.y,
                absX: ox + 2,
                absY: markerY,
                stroke: stroke,
                strokeWidth: 1.5,
                ctx: ctx,
              );
            case 'sequential':
              _paintScaledPath(
                canvas,
                shape.id,
                'MARKER_SEQUENTIAL',
                shape.x,
                shape.y,
                absX: ox + 2,
                absY: markerY,
                stroke: stroke,
                strokeWidth: 1.5,
                ctx: ctx,
              );
            case 'loop':
              _paintScaledPath(
                canvas,
                shape.id,
                'MARKER_LOOP',
                shape.x,
                shape.y,
                absX: ox + 7,
                absY: markerY + 12,
                stroke: stroke,
                strokeWidth: 1.5,
                ctx: ctx,
              );
          }
        }
      }
    }
  }

  void _paintConversationNode(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx,
  ) {
    final x = shape.x;
    final y = shape.y;
    final w = shape.width;
    final h = shape.height;
    final isCall = bo.instanceOf('bpmn:CallConversation');
    final isSub = bo.instanceOf('bpmn:SubConversation');

    final hex = Path()
      ..moveTo(x + w * 0.25, y)
      ..lineTo(x + w * 0.75, y)
      ..lineTo(x + w, y + h * 0.5)
      ..lineTo(x + w * 0.75, y + h)
      ..lineTo(x + w * 0.25, y + h)
      ..lineTo(x, y + h * 0.5)
      ..close();

    canvas.drawPath(
      hex,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      hex,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = isCall ? 3.5 : 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    if (isSub && ctx.lod != DiagramLodLevel.overview) {
      final bx = x + w / 2 - 5;
      final by = y + h - 12;
      final box = Rect.fromLTWH(bx, by, 10, 10);
      canvas.drawRect(
        box,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      canvas.drawLine(
        Offset(x + w / 2, by + 2),
        Offset(x + w / 2, by + 8),
        Paint()
          ..color = stroke
          ..strokeWidth = 1.2,
      );
      canvas.drawLine(
        Offset(bx + 2, by + 5),
        Offset(bx + 8, by + 5),
        Paint()
          ..color = stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  void _paintGateway(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final cx = rect.center.dx;
    final cy = rect.center.dy;

    final diamond = Path()
      ..moveTo(cx, rect.top)
      ..lineTo(rect.right, cy)
      ..lineTo(cx, rect.bottom)
      ..lineTo(rect.left, cy)
      ..close();

    canvas.drawPath(
      diamond,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      diamond,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..strokeJoin = StrokeJoin.round,
    );

    final di = getDi(shape);
    if (bo.instanceOf('bpmn:ParallelGateway')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'GATEWAY_PARALLEL',
        shape.x,
        shape.y,
        xScale: 0.6,
        yScale: 0.6,
        containerW: shape.width,
        containerH: shape.height,
        posMx: 0.46,
        posMy: 0.25,
        stroke: stroke,
        fill: stroke,
        strokeWidth: 1.0,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:ExclusiveGateway')) {
      if (di?.get('isMarkerVisible') != false) {
        _paintScaledPath(
          canvas,
          shape.id,
          'GATEWAY_EXCLUSIVE',
          shape.x,
          shape.y,
          xScale: 0.4,
          yScale: 0.4,
          containerW: shape.width,
          containerH: shape.height,
          posMx: 0.32,
          posMy: 0.3,
          stroke: stroke,
          fill: stroke,
          strokeWidth: 1.0,
          ctx: ctx,
        );
      }
    } else if (bo.instanceOf('bpmn:InclusiveGateway')) {
      canvas.drawCircle(
        Offset(cx, cy),
        shape.width * 0.25,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    } else if (bo.instanceOf('bpmn:ComplexGateway')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'GATEWAY_COMPLEX',
        shape.x,
        shape.y,
        xScale: 0.5,
        yScale: 0.5,
        containerW: shape.width,
        containerH: shape.height,
        posMx: 0.46,
        posMy: 0.26,
        stroke: stroke,
        fill: stroke,
        strokeWidth: 1.0,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:EventBasedGateway')) {
      final gwType = bo.get('eventGatewayType') as String? ?? 'Exclusive';
      final instantiate = bo.get('instantiate') == true;
      canvas.drawCircle(
        Offset(cx, cy),
        shape.height * 0.20,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
      if (gwType == 'Parallel') {
        _paintScaledPath(
          canvas,
          shape.id,
          'GATEWAY_PARALLEL',
          shape.x,
          shape.y,
          xScale: 0.4,
          yScale: 0.4,
          containerW: shape.width,
          containerH: shape.height,
          posMx: 0.474,
          posMy: 0.296,
          stroke: stroke,
          strokeWidth: 1.0,
          ctx: ctx,
        );
      } else {
        if (!instantiate) {
          canvas.drawCircle(
            Offset(cx, cy),
            shape.height * 0.26,
            Paint()
              ..color = stroke
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.0,
          );
        }
        _paintScaledPath(
          canvas,
          shape.id,
          'GATEWAY_EVENT_BASED',
          shape.x,
          shape.y,
          xScale: 0.18,
          yScale: 0.18,
          containerW: shape.width,
          containerH: shape.height,
          posMx: 0.36,
          posMy: 0.44,
          stroke: stroke,
          strokeWidth: 1.6,
          ctx: ctx,
        );
      }
    }
  }

  void _paintEvent(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final center = rect.center;
    final r = math.min(shape.width, shape.height) / 2;
    final isEnd = bo.instanceOf('bpmn:EndEvent');
    final isInter =
        bo.instanceOf('bpmn:IntermediateCatchEvent') ||
        bo.instanceOf('bpmn:IntermediateThrowEvent') ||
        bo.instanceOf('bpmn:BoundaryEvent');
    final interrupting = isInterrupting(shape);

    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );

    final outerStrokeWidth = isEnd ? 4.0 : (isInter ? 1.5 : 2.0);
    final outerCircle = Path()
      ..addOval(
        Rect.fromCircle(center: center, radius: r - outerStrokeWidth / 2),
      );
    canvas.drawPath(
      interrupting ? outerCircle : buildDashedPath(outerCircle, 5, 4),
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = outerStrokeWidth,
    );

    if (isInter) {
      final inner = Path()
        ..addOval(
          Rect.fromCircle(center: center, radius: math.max(2, r - 3.2)),
        );
      canvas.drawPath(
        interrupting ? inner : buildDashedPath(inner, 4, 3.5),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    final rawDefs = bo.get('eventDefinitions') as List<Object?>? ?? const [];
    final isThrow = bo.instanceOf('bpmn:ThrowEvent');

    if (rawDefs.length > 1) {
      if (bo.get('parallelMultiple') == true) {
        _paintScaledPath(
          canvas,
          shape.id,
          'EVENT_PARALLEL_MULTIPLE',
          shape.x,
          shape.y,
          xScale: 1.2,
          yScale: 1.2,
          containerW: shape.width,
          containerH: shape.height,
          posMx: 0.458,
          posMy: 0.194,
          stroke: stroke,
          fill: fill,
          strokeWidth: 1.0,
          ctx: ctx,
        );
      } else {
        _paintScaledPath(
          canvas,
          shape.id,
          'EVENT_MULTIPLE',
          shape.x,
          shape.y,
          xScale: 1.1,
          yScale: 1.1,
          containerW: shape.width,
          containerH: shape.height,
          posMx: 0.211,
          posMy: 0.36,
          stroke: stroke,
          fill: isThrow ? stroke : fill,
          strokeWidth: 1.0,
          ctx: ctx,
        );
      }
      return;
    }

    final def = getEventDefinition(bo);
    if (def == null) return;

    if (def.instanceOf('bpmn:TerminateEventDefinition')) {
      canvas.drawCircle(
        center,
        r * 0.55,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.fill,
      );
      return;
    }

    if (def.instanceOf('bpmn:TimerEventDefinition')) {
      canvas.drawCircle(
        center,
        r * 0.6,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        center,
        r * 0.6,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
      _paintScaledPath(
        canvas,
        shape.id,
        'EVENT_TIMER_WH',
        shape.x,
        shape.y,
        xScale: 0.75,
        yScale: 0.75,
        containerW: shape.width,
        containerH: shape.height,
        posMx: 0.5,
        posMy: 0.5,
        stroke: stroke,
        strokeWidth: 1.4,
        ctx: ctx,
      );
      for (var i = 0; i < 12; i++) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(i * math.pi / 6);
        canvas.translate(-center.dx, -center.dy);
        _paintScaledPath(
          canvas,
          shape.id,
          'EVENT_TIMER_LINE',
          shape.x,
          shape.y,
          xScale: 0.75,
          yScale: 0.75,
          containerW: shape.width,
          containerH: shape.height,
          posMx: 0.5,
          posMy: 0.5,
          stroke: stroke,
          strokeWidth: 1.0,
          ctx: ctx,
        );
        canvas.restore();
      }
      return;
    }

    if (def.instanceOf('bpmn:CancelEventDefinition')) {
      canvas.save();
      canvas.translate(shape.x, shape.y);
      canvas.rotate(math.pi / 4);
      canvas.translate(-shape.x, -shape.y);
      _paintScaledPath(
        canvas,
        shape.id,
        'EVENT_CANCEL_45',
        shape.x,
        shape.y,
        xScale: 1.0,
        yScale: 1.0,
        containerW: shape.width,
        containerH: shape.height,
        posMx: 0.638,
        posMy: -0.055,
        stroke: stroke,
        fill: isThrow ? stroke : null,
        strokeWidth: 1.0,
        ctx: ctx,
      );
      canvas.restore();
      return;
    }

    final glyphSpec = _eventGlyphSpec(def);
    if (glyphSpec != null) {
      _paintScaledPath(
        canvas,
        shape.id,
        glyphSpec.key,
        shape.x,
        shape.y,
        xScale: glyphSpec.scale,
        yScale: glyphSpec.scale,
        containerW: shape.width,
        containerH: shape.height,
        posMx: glyphSpec.posMx,
        posMy: glyphSpec.posMy,
        stroke: isThrow && glyphSpec.invertThrowStroke ? fill : stroke,
        fill: glyphSpec.alwaysBackgroundFill ? fill : (isThrow ? stroke : fill),
        strokeWidth: glyphSpec.strokeWidth,
        ctx: ctx,
      );
    }
  }

  void _paintDataObject(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx,
  ) {
    _paintScaledPath(
      canvas,
      shape.id,
      'DATA_OBJECT_PATH',
      shape.x,
      shape.y,
      xScale: 1,
      yScale: 1,
      containerW: shape.width,
      containerH: shape.height,
      posMx: 0.474,
      posMy: 0.296,
      stroke: stroke,
      fill: fill,
      strokeWidth: 2.0,
      ctx: ctx,
    );
    if (bo.instanceOf('bpmn:DataInput')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'DATA_ARROW',
        shape.x,
        shape.y,
        absX: 0,
        absY: 0,
        stroke: stroke,
        strokeWidth: 1.0,
        ctx: ctx,
      );
    } else if (bo.instanceOf('bpmn:DataOutput')) {
      _paintScaledPath(
        canvas,
        shape.id,
        'DATA_ARROW',
        shape.x,
        shape.y,
        absX: 0,
        absY: 0,
        stroke: stroke,
        fill: stroke,
        strokeWidth: 1.0,
        ctx: ctx,
      );
    }
    final dataObj = bo.get('dataObjectRef') as ModdleElement?;
    final isCollection =
        bo.get('isCollection') == true ||
        (dataObj != null && dataObj.get('isCollection') == true);
    if (isCollection) {
      _paintScaledPath(
        canvas,
        shape.id,
        'DATA_OBJECT_COLLECTION_PATH',
        shape.x,
        shape.y,
        containerW: shape.width,
        containerH: shape.height,
        posMx: (shape.width / 2 - 6) / math.max(1.0, shape.width),
        posMy: (shape.height - 15) / math.max(1.0, shape.height),
        stroke: stroke,
        strokeWidth: 2.0,
        ctx: ctx,
      );
    }
  }

  void _paintDataStore(
    Canvas canvas,
    DiagramShape shape,
    Color fill,
    Color stroke,
    DiagramPaintContext ctx,
  ) {
    _paintScaledPath(
      canvas,
      shape.id,
      'DATA_STORE',
      shape.x,
      shape.y,
      xScale: 1,
      yScale: 1,
      containerW: shape.width,
      containerH: shape.height,
      posMx: 0.0,
      posMy: 0.133,
      stroke: stroke,
      fill: fill,
      strokeWidth: 2.0,
      ctx: ctx,
    );
  }

  void _paintGroup(Canvas canvas, DiagramShape shape, Color stroke) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)));
    canvas.drawPath(
      buildDashPatternPath(path, const <double>[10, 6, 1.5, 6]),
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintTextAnnotation(
    Canvas canvas,
    DiagramShape shape,
    ModdleElement bo,
    Color stroke,
    Color labelColor,
    DiagramPaintContext ctx,
  ) {
    final rect = Rect.fromLTWH(shape.x, shape.y, shape.width, shape.height);
    final bracket = Path()
      ..moveTo(rect.left + 10, rect.top)
      ..lineTo(rect.left, rect.top)
      ..lineTo(rect.left, rect.bottom)
      ..lineTo(rect.left + 10, rect.bottom);
    canvas.drawPath(
      bracket,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final text = getLabel(shape);
    if (text.trim().isNotEmpty && ctx.lod != DiagramLodLevel.overview) {
      DefaultDiagramRenderer.paintCenteredText(
        canvas: canvas,
        text: text,
        bounds: rect.deflate(6),
        style: ctx.theme.labelStyle.copyWith(color: labelColor),
        cache: ctx.cache,
        cacheKey:
            '${shape.id}::ann::$text::${rect.width.round()}::${labelColor.toARGB32()}',
        textAlign: TextAlign.left,
      );
    }
  }

  // ---- PathMap & decorator helpers ----

  void _paintScaledPath(
    Canvas canvas,
    String elementId,
    String pathId,
    double ox,
    double oy, {
    double containerW = 0,
    double containerH = 0,
    double xScale = 1,
    double yScale = 1,
    double? absX,
    double? absY,
    double? posMx,
    double? posMy,
    required Color stroke,
    Color? fill,
    double strokeWidth = 1.5,
    required DiagramPaintContext ctx,
  }) {
    final d = pathMap.getScaledPath(
      pathId,
      containerWidth: containerW,
      containerHeight: containerH,
      xScaleFactor: xScale,
      yScaleFactor: yScale,
      absX: absX,
      absY: absY,
      posMx: posMx,
      posMy: posMy,
    );
    final key =
        '$elementId::$pathId::${containerW.round()}x${containerH.round()}::'
        '${xScale.toStringAsFixed(2)}x${yScale.toStringAsFixed(2)}::'
        '${absX?.toStringAsFixed(1)}::${absY?.toStringAsFixed(1)}::'
        '${posMx?.toStringAsFixed(3)}::${posMy?.toStringAsFixed(3)}';
    final path = ctx.cache.getOrCreatePath(key, () => svgPathToFlutterPath(d));

    canvas.save();
    canvas.translate(ox, oy);
    if (fill != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = fill
          ..style = PaintingStyle.fill,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  static ({
    String key,
    double scale,
    double posMx,
    double posMy,
    bool invertThrowStroke,
    bool alwaysBackgroundFill,
    double strokeWidth,
  })?
  _eventGlyphSpec(ModdleElement def) {
    if (def.instanceOf('bpmn:MessageEventDefinition')) {
      return (
        key: 'EVENT_MESSAGE',
        scale: 0.9,
        posMx: 0.235,
        posMy: 0.315,
        invertThrowStroke: true,
        alwaysBackgroundFill: false,
        strokeWidth: 1.2,
      );
    }
    if (def.instanceOf('bpmn:EscalationEventDefinition')) {
      return (
        key: 'EVENT_ESCALATION',
        scale: 1.0,
        posMx: 0.5,
        posMy: 0.15,
        invertThrowStroke: false,
        alwaysBackgroundFill: false,
        strokeWidth: 1.2,
      );
    }
    if (def.instanceOf('bpmn:ConditionalEventDefinition')) {
      return (
        key: 'EVENT_CONDITIONAL',
        scale: 1.0,
        posMx: 0.5,
        posMy: 0.222,
        invertThrowStroke: false,
        alwaysBackgroundFill: true,
        strokeWidth: 1.0,
      );
    }
    if (def.instanceOf('bpmn:LinkEventDefinition')) {
      return (
        key: 'EVENT_LINK',
        scale: 0.9,
        posMx: 0.57,
        posMy: 0.263,
        invertThrowStroke: false,
        alwaysBackgroundFill: false,
        strokeWidth: 1.2,
      );
    }
    if (def.instanceOf('bpmn:ErrorEventDefinition')) {
      return (
        key: 'EVENT_ERROR',
        scale: 1.1,
        posMx: 0.313,
        posMy: 0.718,
        invertThrowStroke: false,
        alwaysBackgroundFill: false,
        strokeWidth: 1.2,
      );
    }
    if (def.instanceOf('bpmn:CompensateEventDefinition')) {
      return (
        key: 'EVENT_COMPENSATION',
        scale: 1.0,
        posMx: 0.22,
        posMy: 0.5,
        invertThrowStroke: false,
        alwaysBackgroundFill: false,
        strokeWidth: 1.2,
      );
    }
    if (def.instanceOf('bpmn:SignalEventDefinition')) {
      return (
        key: 'EVENT_SIGNAL',
        scale: 0.9,
        posMx: 0.5,
        posMy: 0.2,
        invertThrowStroke: false,
        alwaysBackgroundFill: false,
        strokeWidth: 1.2,
      );
    }
    if (def.instanceOf('bpmn:MultipleEventDefinition')) {
      return (
        key: 'EVENT_MULTIPLE',
        scale: 1.1,
        posMx: 0.211,
        posMy: 0.36,
        invertThrowStroke: false,
        alwaysBackgroundFill: false,
        strokeWidth: 1.0,
      );
    }
    if (def.instanceOf('bpmn:ParallelMultipleEventDefinition')) {
      return (
        key: 'EVENT_PARALLEL_MULTIPLE',
        scale: 1.2,
        posMx: 0.458,
        posMy: 0.194,
        invertThrowStroke: false,
        alwaysBackgroundFill: true,
        strokeWidth: 1.0,
      );
    }
    return null;
  }

  static Path _buildRoundedPolylinePath(
    List<DiagramPoint> waypoints, {
    double radius = 5.0,
  }) {
    final path = Path()..moveTo(waypoints.first.x, waypoints.first.y);
    if (waypoints.length == 2 || radius <= 0) {
      for (var i = 1; i < waypoints.length; i++) {
        path.lineTo(waypoints[i].x, waypoints[i].y);
      }
      return path;
    }

    for (var i = 1; i < waypoints.length - 1; i++) {
      final prev = waypoints[i - 1];
      final curr = waypoints[i];
      final next = waypoints[i + 1];

      final d1x = curr.x - prev.x;
      final d1y = curr.y - prev.y;
      final len1 = math.sqrt(d1x * d1x + d1y * d1y);
      final d2x = next.x - curr.x;
      final d2y = next.y - curr.y;
      final len2 = math.sqrt(d2x * d2x + d2y * d2y);

      final r = math.min(radius, math.min(len1, len2) * 0.45);
      if (r < 0.5 || len1 < 1e-3 || len2 < 1e-3) {
        path.lineTo(curr.x, curr.y);
        continue;
      }

      final beforeX = curr.x - (d1x / len1) * r;
      final beforeY = curr.y - (d1y / len1) * r;
      final afterX = curr.x + (d2x / len2) * r;
      final afterY = curr.y + (d2y / len2) * r;

      path.lineTo(beforeX, beforeY);
      path.quadraticBezierTo(curr.x, curr.y, afterX, afterY);
    }

    path.lineTo(waypoints.last.x, waypoints.last.y);
    return path;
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

  static void _drawDefaultFlowSlash(
    Canvas canvas,
    Offset start,
    Offset next,
    Color color,
  ) {
    final dx = next.dx - start.dx;
    final dy = next.dy - start.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1) return;
    final ux = dx / len;
    final uy = dy / len;
    final anchor = Offset(start.dx + ux * 10, start.dy + uy * 10);
    canvas.drawLine(
      Offset(anchor.dx - uy * 5 - ux * 3, anchor.dy + ux * 5 - uy * 3),
      Offset(anchor.dx + uy * 5 + ux * 3, anchor.dy - ux * 5 + uy * 3),
      Paint()
        ..color = color
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  static void _drawConditionalDiamond(
    Canvas canvas,
    Offset start,
    Offset next,
    Color fill,
    Color stroke,
  ) {
    final dx = next.dx - start.dx;
    final dy = next.dy - start.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 1) return;
    final angle = math.atan2(dy, dx);
    canvas.save();
    canvas.translate(start.dx, start.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(7, -5)
      ..lineTo(14, 0)
      ..lineTo(7, 5)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.restore();
  }

  static void _drawOpenTriangleArrow(
    Canvas canvas,
    Offset from,
    Offset to,
    Color fill,
    Color stroke,
  ) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.001) return;
    final angle = math.atan2(dy, dx);
    const len = 10.0;
    const spread = 0.45;
    final p1 = Offset(
      to.dx - len * math.cos(angle - spread),
      to.dy - len * math.sin(angle - spread),
    );
    final p2 = Offset(
      to.dx - len * math.cos(angle + spread),
      to.dy - len * math.sin(angle + spread),
    );
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(p1.dx, p1.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  static void _drawChevronArrow(
    Canvas canvas,
    Offset from,
    Offset to,
    Color stroke,
  ) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 0.001) return;
    final angle = math.atan2(dy, dx);
    const len = 10.0;
    const spread = 0.48;
    final p1 = Offset(
      to.dx - len * math.cos(angle - spread),
      to.dy - len * math.sin(angle - spread),
    );
    final p2 = Offset(
      to.dx - len * math.cos(angle + spread),
      to.dy - len * math.sin(angle + spread),
    );
    final path = Path()
      ..moveTo(p1.dx, p1.dy)
      ..lineTo(to.dx, to.dy)
      ..lineTo(p2.dx, p2.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}
