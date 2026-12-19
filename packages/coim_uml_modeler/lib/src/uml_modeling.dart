import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:coim_uml_core/coim_uml_core.dart';

import 'uml_auto_layout.dart';
import 'uml_rules.dart';

/// Transactional undo/redo modeling API over a shared [UmlModel] and multiple
/// typed [UmlDiagram] views.
final class UmlModeling {
  UmlModeling({
    required this.commandStack,
    required this.diagram,
    required this.rules,
    required this.getModel,
    required this.setModel,
    required String? Function() getActiveDiagramId,
    required void Function(String) setActiveDiagramId,
  }) : _getDiagId = getActiveDiagramId,
       _setDiagId = setActiveDiagramId {
    commandStack.register(
      'uml.model.mutate',
      _UmlMutateHandler(setModel: setModel, rebuild: rebuildScene),
    );
  }

  final CommandStack commandStack;
  final Diagram diagram;
  final UmlRules rules;
  final UmlModel? Function() getModel;
  final void Function(UmlModel) setModel;
  final String? Function() _getDiagId;
  final void Function(String) _setDiagId;
  int _seq = 0;

  String _nextId(String prefix) {
    final existing = getModel()?.allIds ?? const <String>{};
    while (true) {
      final c = '${prefix}_${++_seq}';
      if (!existing.contains(c)) return c;
    }
  }

  void rebuildScene() {
    final m = getModel();
    final id = _getDiagId();
    if (m == null || id == null) return;
    final d = m.diagramById(id) ?? m.diagrams.firstOrNull;
    if (d == null) return;
    const UmlSceneBuilder().build(m, d, diagram);
  }

  void mutate(
    String action,
    void Function(UmlModel draft) apply, {
    String? elementId,
  }) {
    final before = getModel();
    if (before == null) throw StateError('No UML model loaded.');
    final after = before.copy();
    apply(after);
    commandStack.execute('uml.model.mutate', <String, Object?>{
      'action': action,
      'elementId': ?elementId,
      '__before': before,
      '__after': after,
    });
  }

  void syncBoundsFromScene(DiagramElement el) {
    final m = getModel();
    final id = _getDiagId();
    if (m == null || id == null || el is! DiagramShape) return;
    final d = m.diagramById(id);
    final node = d?.nodeFor(el.id);
    if (node == null) return;
    node
      ..x = el.x
      ..y = el.y
      ..width = el.width
      ..height = el.height;
  }

  UmlDiagram createDiagram({
    String? id,
    required String name,
    required UmlDiagramKind kind,
    bool activate = true,
  }) {
    final diag = UmlDiagram(id: id ?? _nextId('diag'), name: name, kind: kind);
    mutate('createDiagram', (m) => m.diagrams.add(diag.copy()), elementId: diag.id);
    if (activate) {
      _setDiagId(diag.id);
      rebuildScene();
    }
    return diag;
  }

  UmlElement createElement({
    String? id,
    required String name,
    required UmlElementKind kind,
    String? diagramId,
    double? x,
    double? y,
    String? stereotype,
    String? fragmentOperator,
    List<UmlTimingInterval>? timingIntervals,
  }) {
    final targetDiagId = diagramId ?? _getDiagId();
    final size = _defaultSize(kind);
    final el = UmlElement(
      id: id ?? _nextId(kind.name),
      name: name,
      kind: kind,
      stereotype: stereotype,
      fragmentOperator: fragmentOperator,
      timingIntervals: timingIntervals,
    );
    mutate('createElement', (m) {
      m.elements.add(el.copy());
      final d = targetDiagId == null ? m.diagrams.firstOrNull : m.diagramById(targetDiagId);
      if (d != null) {
        final idx = d.nodes.length;
        d.nodes.add(
          UmlDiagramNode(
            elementId: el.id,
            x: x ?? (64.0 + (idx % 3) * 240.0),
            y: y ?? (64.0 + (idx ~/ 3) * 164.0),
            width: size.$1,
            height: size.$2,
          ),
        );
      }
    }, elementId: el.id);
    return el;
  }

  /// Places an existing shared [UmlElement] onto another [UmlDiagram] so edits
  /// propagate everywhere it is referenced.
  void placeExistingElement(String elementId, String diagramId, {double x = 80, double y = 80}) {
    mutate('placeExistingElement', (m) {
      final el = m.elementById(elementId);
      final d = m.diagramById(diagramId);
      if (el == null || d == null || d.nodeFor(elementId) != null) return;
      final size = _defaultSize(el.kind);
      d.nodes.add(UmlDiagramNode(elementId: elementId, x: x, y: y, width: size.$1, height: size.$2));
    }, elementId: elementId);
  }

  void renameElement(String elementId, String newName) {
    mutate('renameElement', (m) {
      final el = m.elementById(elementId);
      if (el != null) el.name = newName;
    }, elementId: elementId);
  }

  void addAttribute(String elementId, UmlAttribute attr) {
    mutate('addAttribute', (m) {
      m.elementById(elementId)?.attributes.add(attr.copy());
    }, elementId: elementId);
  }

  void addOperation(String elementId, UmlOperation op) {
    mutate('addOperation', (m) {
      m.elementById(elementId)?.operations.add(op.copy());
    }, elementId: elementId);
  }

  UmlRelationship? connect({
    String? id,
    required UmlRelationshipKind kind,
    required String sourceId,
    required String targetId,
    String label = '',
    String? sourceMultiplicity,
    String? targetMultiplicity,
    String? guard,
    String? trigger,
    String? effect,
    String? sequenceNumber,
    String? diagramId,
  }) {
    final model = getModel();
    final dId = diagramId ?? _getDiagId();
    final diag = model == null || dId == null ? null : model.diagramById(dId);
    final src = model?.elementById(sourceId);
    final tgt = model?.elementById(targetId);
    if (diag == null || src == null || tgt == null) return null;
    if (!rules.canConnect(diag.kind, kind, src, tgt)) return null;
    final rel = UmlRelationship(
      id: id ?? _nextId('rel'),
      kind: kind,
      sourceId: sourceId,
      targetId: targetId,
      label: label,
      sourceMultiplicity: sourceMultiplicity,
      targetMultiplicity: targetMultiplicity,
      guard: guard,
      trigger: trigger,
      effect: effect,
      sequenceNumber: sequenceNumber,
    );
    mutate('connect', (m) {
      m.relationships.add(rel.copy());
      m.diagramById(dId!)?.edges.add(UmlDiagramEdge(relationshipId: rel.id));
    }, elementId: rel.id);
    return rel;
  }

  void deleteElement(String elementId) {
    mutate('deleteElement', (m) {
      m.elements.removeWhere((e) => e.id == elementId);
      final removedRels = m.relationships
          .where((r) => r.id == elementId || r.sourceId == elementId || r.targetId == elementId)
          .map((r) => r.id)
          .toSet();
      m.relationships.removeWhere((r) => removedRels.contains(r.id));
      for (final d in m.diagrams) {
        d.nodes.removeWhere((n) => n.elementId == elementId);
        d.edges.removeWhere((e) => removedRels.contains(e.relationshipId));
      }
    }, elementId: elementId);
  }

  void runAutoLayout({String? diagramId}) {
    final dId = diagramId ?? _getDiagId();
    if (dId == null) return;
    mutate('autoLayout', (m) {
      final d = m.diagramById(dId);
      if (d != null) const UmlAutoLayout().layout(m, d);
    });
  }

  (double, double) _defaultSize(UmlElementKind k) => switch (k) {
    UmlElementKind.activityInitial ||
    UmlElementKind.activityFinal ||
    UmlElementKind.flowFinal ||
    UmlElementKind.stateInitial ||
    UmlElementKind.stateFinal ||
    UmlElementKind.stateJunction => (28, 28),
    UmlElementKind.decisionNode ||
    UmlElementKind.mergeNode ||
    UmlElementKind.stateChoice => (44, 44),
    UmlElementKind.forkNode || UmlElementKind.joinNode => (110, 10),
    UmlElementKind.actor => (54, 88),
    UmlElementKind.useCase => (156, 62),
    UmlElementKind.lifeline => (128, 340),
    UmlElementKind.timingTimeline => (620, 126),
    UmlElementKind.umlPackage ||
    UmlElementKind.systemBoundary ||
    UmlElementKind.profile ||
    UmlElementKind.combinedFragment => (300, 190),
    UmlElementKind.umlInterface => (148, 86),
    _ => (180, 108),
  };
}

final class _UmlMutateHandler implements CommandHandler {
  _UmlMutateHandler({required this.setModel, required this.rebuild});
  final void Function(UmlModel) setModel;
  final void Function() rebuild;

  @override
  void preExecute(CommandContext context) {}

  @override
  List<DiagramElement> execute(CommandContext context) {
    setModel(context['__after']! as UmlModel);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  void postExecute(CommandContext context) {}

  @override
  List<DiagramElement> revert(CommandContext context) {
    setModel(context['__before']! as UmlModel);
    rebuild();
    return const <DiagramElement>[];
  }

  @override
  bool? canExecute(CommandContext context) => true;
}
