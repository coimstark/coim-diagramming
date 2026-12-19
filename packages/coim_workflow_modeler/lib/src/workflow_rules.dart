import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';

final class WorkflowRules {
  const WorkflowRules(this._getDoc, this.catalog, {this.policy = const PortCompatibilityPolicy()});
  final WorkflowDocument? Function() _getDoc;
  final WorkflowNodeCatalog catalog;
  final PortCompatibilityPolicy policy;

  bool canMove(DiagramElement el) => el.businessObject is WorkflowNode || el.businessObject is WorkflowGroup;
  bool canResize(DiagramElement el) => el.businessObject is WorkflowGroup;

  /// Returns `null` when connecting `(sourceNodeId, sourcePortId)` to
  /// `(targetNodeId, targetPortId)` is allowed, or a concise explanation of
  /// why the connection is rejected.
  String? compatibilityError(
    String sourceNodeId,
    String sourcePortId,
    String targetNodeId,
    String targetPortId,
  ) {
    if (sourceNodeId == targetNodeId) {
      return 'Cannot connect a node to itself.';
    }
    final doc = _getDoc();
    if (doc == null) return 'No workflow loaded.';
    final src = doc.nodeById(sourceNodeId);
    final tgt = doc.nodeById(targetNodeId);
    if (src == null || tgt == null) {
      return 'Source or target node does not exist.';
    }
    final sp = catalog.get(src.definitionId)?.portById(sourcePortId);
    final tp = catalog.get(tgt.definitionId)?.portById(targetPortId);
    if (sp != null && sp.direction != WorkflowPortDirection.output) {
      return 'Source port "${sp.name}" is not an output port.';
    }
    if (tp != null && tp.direction != WorkflowPortDirection.input) {
      return 'Target port "${tp.name}" is not an input port.';
    }
    if (sp != null && tp != null && !policy.isCompatible(sp.dataType, tp.dataType)) {
      return 'Incompatible port types (${sp.dataType} -> ${tp.dataType}).';
    }
    if (doc.edges.any(
      (e) =>
          e.sourceNodeId == sourceNodeId &&
          e.sourcePortId == sourcePortId &&
          e.targetNodeId == targetNodeId &&
          e.targetPortId == targetPortId,
    )) {
      return 'Those ports are already connected.';
    }
    if (sp != null &&
        !sp.multiple &&
        doc.edges.any((e) => e.sourceNodeId == sourceNodeId && e.sourcePortId == sourcePortId)) {
      return 'Output port "${sp.name}" allows only one connection.';
    }
    if (tp != null &&
        !tp.multiple &&
        doc.edges.any((e) => e.targetNodeId == targetNodeId && e.targetPortId == targetPortId)) {
      return 'Input port "${tp.name}" allows only one connection.';
    }
    if (!doc.allowLoops) {
      const graph = WorkflowGraphProcessor();
      final downFromTarget = graph.downstreamOf(doc, targetNodeId);
      if (downFromTarget.contains(sourceNodeId)) {
        final onCycle = <String>{
          sourceNodeId,
          targetNodeId,
          ...downFromTarget.intersection(graph.upstreamOf(doc, sourceNodeId)),
        };
        final hasLoopBack = onCycle.any((id) {
          final n = doc.nodeById(id);
          return n != null && (catalog.get(n.definitionId)?.allowLoopBack ?? false);
        });
        if (!hasLoopBack) {
          return 'Cycles are disallowed unless loops are enabled or a loop node is included.';
        }
      }
    }
    return null;
  }

  bool canConnect(String sourceNodeId, String sourcePortId, String targetNodeId, String targetPortId) =>
      compatibilityError(sourceNodeId, sourcePortId, targetNodeId, targetPortId) == null;
}
