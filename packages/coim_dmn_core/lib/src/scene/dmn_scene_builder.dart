import 'package:coim_diagram_scene/coim_diagram_scene.dart';

import '../model/dmn_model.dart';

/// Builds a [DiagramScene] DRD graph from a [DmnDefinitions] model.
final class DmnSceneBuilder {
  const DmnSceneBuilder();

  static const String decisionType = 'dmn:Decision';
  static const String inputDataType = 'dmn:InputData';
  static const String bkmType = 'dmn:BusinessKnowledgeModel';
  static const String knowledgeSourceType = 'dmn:KnowledgeSource';
  static const String decisionServiceType = 'dmn:DecisionService';
  static const String textAnnotationType = 'dmn:TextAnnotation';
  static const String infoReqType = 'dmn:InformationRequirement';
  static const String knowledgeReqType = 'dmn:KnowledgeRequirement';
  static const String authorityReqType = 'dmn:AuthorityRequirement';
  static const String associationType = 'dmn:Association';

  void build(DmnDefinitions defs, DiagramScene scene) {
    final prevIds = scene.selection.selectedElements.map((e) => e.id).toList();
    scene.selection.clear();
    scene.canvas.clear();
    final root = scene.elementFactory.createRoot(
      id: defs.diagramId,
      type: 'dmn:DRD',
      businessObject: defs,
    );
    scene.canvas.addRootElement(root, activate: true);

    final shapes = <String, DiagramShape>{};

    // Decision services first so enclosed decisions render above them.
    for (final ds in defs.decisionServices) {
      final b = ds.bounds ?? DmnBounds(x: 100, y: 60, width: 380, height: 260);
      final shape = scene.elementFactory.createShape(
        id: ds.id,
        type: decisionServiceType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: ds,
        metadata: <String, Object?>{'name': ds.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[ds.id] = shape;
    }

    for (final dec in defs.decisions) {
      final b = dec.bounds ?? DmnBounds(x: 160, y: 120, width: 180, height: 80);
      final shape = scene.elementFactory.createShape(
        id: dec.id,
        type: decisionType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: dec,
        metadata: <String, Object?>{'name': dec.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[dec.id] = shape;
    }

    for (final inp in defs.inputData) {
      final b = inp.bounds ?? DmnBounds(x: 160, y: 280, width: 140, height: 48);
      final shape = scene.elementFactory.createShape(
        id: inp.id,
        type: inputDataType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: inp,
        metadata: <String, Object?>{'name': inp.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[inp.id] = shape;
    }

    for (final bkm in defs.businessKnowledgeModels) {
      final b = bkm.bounds ?? DmnBounds(x: 160, y: 390, width: 150, height: 52);
      final shape = scene.elementFactory.createShape(
        id: bkm.id,
        type: bkmType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: bkm,
        metadata: <String, Object?>{'name': bkm.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[bkm.id] = shape;
    }

    for (final ks in defs.knowledgeSources) {
      final b = ks.bounds ?? DmnBounds(x: 430, y: 270, width: 120, height: 68);
      final shape = scene.elementFactory.createShape(
        id: ks.id,
        type: knowledgeSourceType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: ks,
        metadata: <String, Object?>{'name': ks.name},
      );
      scene.canvas.addShape(shape, root);
      shapes[ks.id] = shape;
    }

    for (final ann in defs.textAnnotations) {
      final b = ann.bounds ?? DmnBounds(x: 460, y: 120, width: 140, height: 56);
      final shape = scene.elementFactory.createShape(
        id: ann.id,
        type: textAnnotationType,
        x: b.x,
        y: b.y,
        width: b.width,
        height: b.height,
        businessObject: ann,
        metadata: <String, Object?>{'name': ann.text},
      );
      scene.canvas.addShape(shape, root);
      shapes[ann.id] = shape;
    }

    for (final req in defs.requirements) {
      final src = shapes[req.sourceId];
      final tgt = shapes[req.targetId];
      if (src == null || tgt == null) continue;
      final wps = req.waypoints.isNotEmpty
          ? req.waypoints.map((w) => DiagramPoint(w.x, w.y)).toList()
          : autoWaypoints(src.bounds, tgt.bounds);
      final conn = scene.elementFactory.createConnection(
        id: req.id,
        type: requirementType(req.kind),
        source: src,
        target: tgt,
        waypoints: wps,
        businessObject: req,
      );
      scene.canvas.addConnection(conn, root);
    }

    if (prevIds.isNotEmpty) {
      final restored = <DiagramElement>[
        for (final id in prevIds)
          if (scene.elementRegistry.get(id) case final DiagramElement el) el,
      ];
      if (restored.isNotEmpty) {
        scene.selection.select(restored);
      }
    }
  }

  static String requirementType(DmnRequirementKind kind) => switch (kind) {
    DmnRequirementKind.information => infoReqType,
    DmnRequirementKind.knowledge => knowledgeReqType,
    DmnRequirementKind.authority => authorityReqType,
    DmnRequirementKind.association => associationType,
  };

  /// Computes clipped straight-line waypoints between two DRD node rectangles.
  static List<DiagramPoint> autoWaypoints(DiagramRect a, DiagramRect b) {
    final ac = a.exactMid;
    final bc = b.exactMid;
    final start = _clipToRect(a, bc);
    final end = _clipToRect(b, ac);
    return <DiagramPoint>[start, end];
  }

  static DiagramPoint _clipToRect(DiagramRect r, DiagramPoint toward) {
    final cx = r.x + r.width / 2;
    final cy = r.y + r.height / 2;
    final dx = toward.x - cx;
    final dy = toward.y - cy;
    if (dx == 0 && dy == 0) return DiagramPoint(cx, cy);
    final sx = (r.width / 2) / (dx.abs() < 1e-6 ? 1e-6 : dx.abs());
    final sy = (r.height / 2) / (dy.abs() < 1e-6 ? 1e-6 : dy.abs());
    final s = sx < sy ? sx : sy;
    return DiagramPoint(cx + dx * s, cy + dy * s);
  }
}
