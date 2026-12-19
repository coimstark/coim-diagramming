import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_dmn_core/coim_dmn_core.dart';

/// OMG DMN 1.3 DRD connection and editing legality rules.
final class DmnRules {
  const DmnRules(this._definitionsProvider);

  final DmnDefinitions? Function() _definitionsProvider;

  bool canMove(DiagramElement element) => element.isShape;

  bool canResize(DiagramElement element) =>
      element.type == DmnSceneBuilder.decisionServiceType ||
      element.type == DmnSceneBuilder.textAnnotationType ||
      element.type == DmnSceneBuilder.decisionType;

  /// Determines which [DmnRequirementKind] is valid from [source] to [target],
  /// or returns `null` if the connection is forbidden (including cycles).
  DmnRequirementKind? allowedRequirementKind(String sourceId, String targetId) {
    final defs = _definitionsProvider();
    if (defs == null || sourceId == targetId) return null;
    final src = defs.elementById(sourceId);
    final tgt = defs.elementById(targetId);
    if (src == null || tgt == null) return null;

    if (src is DmnTextAnnotation || tgt is DmnTextAnnotation) {
      return DmnRequirementKind.association;
    }

    DmnRequirementKind? kind;
    if ((src is DmnInputData || src is DmnDecision) && tgt is DmnDecision) {
      kind = DmnRequirementKind.information;
    } else if (src is DmnBusinessKnowledgeModel &&
        (tgt is DmnDecision || tgt is DmnBusinessKnowledgeModel)) {
      kind = DmnRequirementKind.knowledge;
    } else if (src is DmnKnowledgeSource &&
        (tgt is DmnDecision ||
            tgt is DmnBusinessKnowledgeModel ||
            tgt is DmnKnowledgeSource)) {
      kind = DmnRequirementKind.authority;
    } else if ((src is DmnDecision || src is DmnInputData) &&
        tgt is DmnKnowledgeSource) {
      kind = DmnRequirementKind.authority;
    }
    if (kind == null) return null;

    // Prevent cycles on requirement edges.
    if (_wouldCreateCycle(defs, sourceId, targetId)) return null;
    return kind;
  }

  bool _wouldCreateCycle(
    DmnDefinitions defs,
    String newSourceId,
    String newTargetId,
  ) {
    // Adding edge newSource -> newTarget means newTarget depends on newSource.
    // Cycle exists if newSource transitively depends on newTarget.
    final visited = <String>{};
    final stack = <String>[newSourceId];
    while (stack.isNotEmpty) {
      final cur = stack.removeLast();
      if (cur == newTargetId) return true;
      if (!visited.add(cur)) continue;
      for (final r in defs.requirements) {
        if (r.kind == DmnRequirementKind.association) continue;
        if (r.targetId == cur) {
          stack.add(r.sourceId);
        }
      }
    }
    return false;
  }
}
