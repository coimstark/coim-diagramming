import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/cmmn_model.dart';

/// Builds a [DiagramScene] from a OMG CMMN 1.1 [CmmnDefinitions] document.
final class CmmnSceneBuilder {
  const CmmnSceneBuilder();

  static const String casePlanType = 'cmmn:CasePlanModel';
  static const String stageType = 'cmmn:Stage';
  static const String taskType = 'cmmn:Task';
  static const String milestoneType = 'cmmn:Milestone';
  static const String eventListenerType = 'cmmn:EventListener';
  static const String criterionType = 'cmmn:Criterion';
  static const String caseFileItemType = 'cmmn:CaseFileItem';
  static const String textAnnotationType = 'cmmn:TextAnnotation';
  static const String onPartType = 'cmmn:PlanItemOnPart';
  static const String associationType = 'cmmn:Association';

  void build(CmmnDefinitions defs, DiagramScene scene) {
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: defs.diagramId,
      type: 'cmmn:Diagram',
      businessObject: defs,
    );
    scene.canvas.addRootElement(root, activate: true);

    final shapes = <String, DiagramShape>{};
    final c = defs.primaryCase;
    final cp = c.casePlanModel;
    final cpBounds = cp.bounds ?? CmmnBounds(x: 40, y: 40, width: 760, height: 440);
    final cpShape = scene.elementFactory.createShape(
      id: cp.id,
      type: casePlanType,
      x: cpBounds.x,
      y: cpBounds.y,
      width: cpBounds.width,
      height: cpBounds.height,
      isFrame: true,
      businessObject: cp,
      metadata: <String, Object?>{'name': cp.name},
    );
    scene.canvas.addShape(cpShape, root);
    shapes[cp.id] = cpShape;

    // Stages first so nested plan items paint above them.
    final orderedItems = <CmmnPlanItem>[
      ...cp.planItems.where((p) => p.kind == CmmnPlanItemKind.stage),
      ...cp.planItems.where((p) => p.kind != CmmnPlanItemKind.stage),
    ];

    for (final p in orderedItems) {
      final defSize = switch (p.kind) {
        CmmnPlanItemKind.stage => (280.0, 170.0),
        CmmnPlanItemKind.task => (140.0, 80.0),
        CmmnPlanItemKind.milestone => (140.0, 48.0),
        CmmnPlanItemKind.eventListener => (44.0, 44.0),
      };
      final b = p.bounds ?? CmmnBounds(x: 90, y: 100, width: defSize.$1, height: defSize.$2);
      final type = switch (p.kind) {
        CmmnPlanItemKind.stage => stageType,
        CmmnPlanItemKind.task => taskType,
        CmmnPlanItemKind.milestone => milestoneType,
        CmmnPlanItemKind.eventListener => eventListenerType,
      };
      final shape = scene.elementFactory.createShape(
        id: p.id,
        type: type,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        collapsed: p.collapsed,
        businessObject: p,
        metadata: <String, Object?>{'name': p.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[p.id] = shape;
    }

    for (final f in cp.caseFileItems) {
      final b = f.bounds ?? CmmnBounds(x: 90, y: 310, width: 84, height: 64);
      final shape = scene.elementFactory.createShape(
        id: f.id,
        type: caseFileItemType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: f,
        metadata: <String, Object?>{'name': f.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[f.id] = shape;
    }

    for (final a in cp.textAnnotations) {
      final b = a.bounds ?? CmmnBounds(x: 560, y: 90, width: 140, height: 56);
      final shape = scene.elementFactory.createShape(
        id: a.id,
        type: textAnnotationType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: a,
        metadata: <String, Object?>{'name': a.text},
      );
      scene.canvas.addShape(shape, root);
      shapes[a.id] = shape;
    }

    for (final cr in cp.criteria) {
      final owner = shapes[cr.planItemId];
      final b = cr.bounds ??
          (owner == null
              ? CmmnBounds(x: 80, y: 120, width: 16, height: 22)
              : CmmnBounds(
                  x: cr.kind == CmmnCriterionKind.entry
                      ? owner.x - 8
                      : owner.x + owner.width - 8,
                  y: owner.y + owner.height / 2 - 11,
                  width: 16,
                  height: 22,
                ));
      final shape = scene.elementFactory.createShape(
        id: cr.id,
        type: criterionType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: cr,
        metadata: <String, Object?>{'name': cr.kind.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[cr.id] = shape;
    }

    // Connect sentry onParts directly to criteria shapes referencing that sentry.
    for (final cr in cp.criteria) {
      final sentry = cp.sentryById(cr.sentryRef);
      final targetShape = shapes[cr.id];
      if (sentry == null || targetShape == null) continue;
      for (final op in sentry.onParts) {
        final srcShape = shapes[op.sourceRef];
        if (srcShape == null) continue;
        final wps = op.waypoints.length >= 2
            ? op.waypoints.map((w) => DiagramPoint(w.x, w.y)).toList()
            : _edgeWaypoints(srcShape.bounds, targetShape.bounds);
        final conn = scene.elementFactory.createConnection(
          id: op.id,
          type: onPartType,
          source: srcShape,
          target: targetShape,
          waypoints: wps,
          businessObject: op,
          metadata: <String, Object?>{'name': op.standardEvent.name},
        );
        scene.canvas.addConnection(conn, root);
      }
    }

    for (final assoc in cp.associations) {
      final src = shapes[assoc.sourceRef];
      final tgt = shapes[assoc.targetRef];
      if (src == null || tgt == null) continue;
      final wps = assoc.waypoints.length >= 2
          ? assoc.waypoints.map((w) => DiagramPoint(w.x, w.y)).toList()
          : _edgeWaypoints(src.bounds, tgt.bounds);
      final conn = scene.elementFactory.createConnection(
        id: assoc.id,
        type: associationType,
        source: src,
        target: tgt,
        waypoints: wps,
        businessObject: assoc,
      );
      scene.canvas.addConnection(conn, root);
    }
  }

  static List<DiagramPoint> _edgeWaypoints(DiagramRect a, DiagramRect b) {
    final ac = a.exactMid;
    final bc = b.exactMid;
    return <DiagramPoint>[_clip(a, bc), _clip(b, ac)];
  }

  static DiagramPoint _clip(DiagramRect r, DiagramPoint to) {
    final cx = r.x + r.width / 2;
    final cy = r.y + r.height / 2;
    final dx = to.x - cx;
    final dy = to.y - cy;
    if (dx == 0 && dy == 0) return DiagramPoint(cx, cy);
    final sx = (r.width / 2) / (dx.abs() < 1e-6 ? 1e-6 : dx.abs());
    final sy = (r.height / 2) / (dy.abs() < 1e-6 ? 1e-6 : dy.abs());
    final s = sx < sy ? sx : sy;
    return DiagramPoint(cx + dx * s, cy + dy * s);
  }
}
