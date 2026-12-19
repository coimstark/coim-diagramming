import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_core/coim_workflow_core.dart';

final class WorkflowRules {
  const WorkflowRules(this._getDoc, this.catalog, {this.policy = const PortCompatibilityPolicy()});
  final WorkflowDocument? Function() _getDoc;
  final WorkflowNodeCatalog catalog;
  final PortCompatibilityPolicy policy;

  bool canMove(DiagramElement el) => el.businessObject is WorkflowNode || el.businessObject is WorkflowGroup;
  bool canResize(DiagramElement el) => el.businessObject is WorkflowGroup;

  bool canConnect(String sourceNodeId, String sourcePortId, String targetNodeId, String targetPortId) {
    if (sourceNodeId == targetNodeId) return false;
    final doc = _getDoc();
    if (doc == null) return false;
    final src = doc.nodeById(sourceNodeId);
    final tgt = doc.nodeById(targetNodeId);
    if (src == null || tgt == null) return false;
    final sp = catalog.get(src.definitionId)?.portById(sourcePortId);
    final tp = catalog.get(tgt.definitionId)?.portById(targetPortId);
    if (sp != null && sp.direction != WorkflowPortDirection.output) return false;
    if (tp != null && tp.direction != WorkflowPortDirection.input) return false;
    if (sp != null && tp != null && !policy.isCompatible(sp.dataType, tp.dataType)) return false;
    return true;
  }
}
