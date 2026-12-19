import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_flowchart_core/coim_flowchart_core.dart';

final class FlowchartRules {
  const FlowchartRules(this._getDoc, this.catalog);
  final FlowchartDocument? Function() _getDoc;
  final FlowchartNodeCatalog catalog;

  bool canMove(DiagramElement el) =>
      el.businessObject is FlowchartNode ||
      el.businessObject is FlowchartSwimlane ||
      el.businessObject is FlowchartGroup;

  bool canResize(DiagramElement el) => canMove(el);

  bool canConnect(String sourceId, String targetId) {
    if (sourceId == targetId) return false;
    final doc = _getDoc();
    if (doc == null) return false;
    final src = doc.nodeById(sourceId);
    final tgt = doc.nodeById(targetId);
    if (src == null || tgt == null) return false;
    if (src.customTypeKey != null) {
      final maxOut = catalog.get(src.customTypeKey!)?.maxOutgoing;
      if (maxOut != null && doc.edges.where((e) => e.sourceId == sourceId).length >= maxOut) {
        return false;
      }
    }
    if (tgt.customTypeKey != null) {
      final maxIn = catalog.get(tgt.customTypeKey!)?.maxIncoming;
      if (maxIn != null && doc.edges.where((e) => e.targetId == targetId).length >= maxIn) {
        return false;
      }
    }
    return true;
  }
}
