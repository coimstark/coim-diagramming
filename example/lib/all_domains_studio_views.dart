import 'package:coim_flutter_cmmn/cmmn.dart';
import 'package:coim_flutter_dmn/dmn.dart';
import 'package:coim_flutter_flowchart/flowchart.dart';
import 'package:coim_flutter_mindmap/mindmap.dart';
import 'package:coim_flutter_uml/uml.dart';
import 'package:coim_flutter_workflow/workflow.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class DmnStudioPage extends StatefulWidget {
  const DmnStudioPage({super.key, required this.darkMode});
  final bool darkMode;
  @override
  State<DmnStudioPage> createState() => _DmnStudioPageState();
}

class _DmnStudioPageState extends State<DmnStudioPage> {
  late final CoimDmnController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimDmnController(
      theme: widget.darkMode ? DmnThemeData.dark() : DmnThemeData.light(),
    )..createBlankDiagram(name: 'Credit Approval');
    final inp = _ctrl.modeling.createInputData(id: 'inp_score', name: 'Credit Score', x: 180, y: 270);
    final dec = _ctrl.modeling.createDecision(id: 'dec_risk', name: 'Risk Tier', x: 160, y: 110);
    _ctrl.modeling.updateInputClause(dec.id, 0, label: 'Score', expression: 'credit_Score', typeRef: 'number');
    _ctrl.modeling.setRuleCell(dec.id, ruleIndex: 0, isInput: true, columnIndex: 0, expression: '>= 700');
    _ctrl.modeling.setRuleCell(dec.id, ruleIndex: 0, isInput: false, columnIndex: 0, expression: '"low"');
    _ctrl.modeling.addRule(dec.id);
    _ctrl.modeling.setRuleCell(dec.id, ruleIndex: 1, isInput: true, columnIndex: 0, expression: '< 700');
    _ctrl.modeling.setRuleCell(dec.id, ruleIndex: 1, isInput: false, columnIndex: 0, expression: '"review"');
    _ctrl.modeling.connect(inp.id, dec.id);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimDmnEditor(
      controller: _ctrl,
      theme: widget.darkMode ? DmnThemeData.dark() : DmnThemeData.light(),
    );
  }
}

class CmmnStudioPage extends StatefulWidget {
  const CmmnStudioPage({super.key, required this.darkMode});
  final bool darkMode;
  @override
  State<CmmnStudioPage> createState() => _CmmnStudioPageState();
}

class _CmmnStudioPageState extends State<CmmnStudioPage> {
  late final CoimCmmnController _ctrl;
  bool _showLive = false;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimCmmnController(
      theme: widget.darkMode ? CmmnThemeData.dark() : CmmnThemeData.light(),
    )..createBlankCase(name: 'Insurance Claim');
    final stg = _ctrl.modeling.createStage(name: 'Investigation');
    final t1 = _ctrl.modeling.createTask(name: 'Assess Damage', taskKind: CmmnTaskKind.human, parentStageId: stg.id);
    final ms = _ctrl.modeling.createMilestone(name: 'Claim Approved', parentStageId: stg.id, x: 310, y: 156);
    _ctrl.modeling.connectWithSentry(sourcePlanItemId: t1.id, targetPlanItemId: ms.id, ifPart: 'approved == true');
    _ctrl.modeling.createCaseFileItem(name: 'Claim Packet');
    _ctrl.modeling.runAutoLayout();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              FilterChip(
                label: const Text('Simulate External Case Lifecycle'),
                selected: _showLive,
                onSelected: (v) {
                  setState(() => _showLive = v);
                  final cp = _ctrl.definitions?.primaryCase.casePlanModel;
                  if (v && cp != null && cp.planItems.length >= 3) {
                    _ctrl.applyCaseLifecycleState({
                      cp.planItems[0].id: CmmnLifecycleState.active,
                      cp.planItems[1].id: CmmnLifecycleState.completed,
                      cp.planItems[2].id: CmmnLifecycleState.enabled,
                    });
                  } else {
                    _ctrl.clearLifecycleStates();
                  }
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: CoimCmmnEditor(
            controller: _ctrl,
            theme: widget.darkMode ? CmmnThemeData.dark() : CmmnThemeData.light(),
          ),
        ),
      ],
    );
  }
}

class UmlStudioPage extends StatefulWidget {
  const UmlStudioPage({super.key, required this.darkMode});
  final bool darkMode;
  @override
  State<UmlStudioPage> createState() => _UmlStudioPageState();
}

class _UmlStudioPageState extends State<UmlStudioPage> {
  late final CoimUmlController _ctrl;

  @override
  void initState() {
    super.initState();
    final order = UmlElement(
      id: 'cls_order',
      name: 'Order',
      kind: UmlElementKind.umlClass,
      attributes: [UmlAttribute(name: 'id', type: 'UUID'), UmlAttribute(name: 'total', type: 'Decimal')],
      operations: [UmlOperation(name: 'pay', returnType: 'bool')],
    );
    final llClient = UmlElement(id: 'll_client', name: ':Client', kind: UmlElementKind.lifeline);
    final llOrder = UmlElement(id: 'll_order', name: ':Order', kind: UmlElementKind.lifeline, classifierRef: order.id);
    final timeline = UmlElement(
      id: 'tm_order',
      name: 'OrderState',
      kind: UmlElementKind.timingTimeline,
      timingIntervals: [
        UmlTimingInterval(stateName: 'Draft', startTick: 0, endTick: 2),
        UmlTimingInterval(stateName: 'Paid', startTick: 2, endTick: 5),
        UmlTimingInterval(stateName: 'Shipped', startTick: 5, endTick: 8),
      ],
    );
    final model = UmlModel(
      id: 'Model_Coim',
      name: 'Commerce Architecture',
      elements: [order, llClient, llOrder, timeline],
      relationships: [
        UmlRelationship(id: 'm1', kind: UmlRelationshipKind.syncMessage, sourceId: llClient.id, targetId: llOrder.id, label: 'pay()'),
      ],
      diagrams: [
        UmlDiagram(
          id: 'd_cls',
          name: 'Classes',
          kind: UmlDiagramKind.classDiagram,
          nodes: [UmlDiagramNode(elementId: order.id, x: 120, y: 100, width: 200, height: 130)],
        ),
        UmlDiagram(
          id: 'd_seq',
          name: 'Checkout Seq',
          kind: UmlDiagramKind.sequenceDiagram,
          nodes: [
            UmlDiagramNode(elementId: llClient.id, x: 80, y: 40, width: 128, height: 300),
            UmlDiagramNode(elementId: llOrder.id, x: 300, y: 40, width: 128, height: 300),
          ],
          edges: [UmlDiagramEdge(relationshipId: 'm1', messageY: 140)],
        ),
        UmlDiagram(
          id: 'd_time',
          name: 'Order Timing',
          kind: UmlDiagramKind.timingDiagram,
          nodes: [UmlDiagramNode(elementId: timeline.id, x: 48, y: 60, width: 620, height: 140)],
        ),
      ],
    );
    _ctrl = CoimUmlController(theme: widget.darkMode ? UmlThemeData.dark() : UmlThemeData.light())
      ..importModel(model);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimUmlEditor(
      controller: _ctrl,
      theme: widget.darkMode ? UmlThemeData.dark() : UmlThemeData.light(),
    );
  }
}

class FlowchartStudioPage extends StatefulWidget {
  const FlowchartStudioPage({super.key, required this.darkMode});
  final bool darkMode;
  @override
  State<FlowchartStudioPage> createState() => _FlowchartStudioPageState();
}

class _FlowchartStudioPageState extends State<FlowchartStudioPage> {
  late final CoimFlowchartController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimFlowchartController(
      theme: widget.darkMode ? FlowchartThemeData.dark() : FlowchartThemeData.light(),
    )..importMermaid('flowchart TD\n  S(["Start"]) --> C{"Authorized?"}\n  C -->|Yes| P["Process Payment"]\n  C -->|No| E(["Reject"])\n  P --> D[("Save Receipt")]');
    _ctrl.runAutoLayout();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimFlowchartEditor(
      controller: _ctrl,
      theme: widget.darkMode ? FlowchartThemeData.dark() : FlowchartThemeData.light(),
    );
  }
}

class MindMapStudioPage extends StatefulWidget {
  const MindMapStudioPage({super.key, required this.darkMode});
  final bool darkMode;
  @override
  State<MindMapStudioPage> createState() => _MindMapStudioPageState();
}

class _MindMapStudioPageState extends State<MindMapStudioPage> {
  late final CoimMindMapController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimMindMapController(
      theme: widget.darkMode ? MindMapThemeData.dark() : MindMapThemeData.light(),
    )..importDocument(
        MindMapDocument(
          id: 'mm_coim',
          root: MindMapTopic(
            id: 'root',
            title: 'Coim Ecosystem',
            children: [
              MindMapTopic(id: 'p1', title: 'Process', children: [MindMapTopic(id: 'bpmn', title: 'BPMN 2.0.2'), MindMapTopic(id: 'cmmn', title: 'CMMN 1.1'), MindMapTopic(id: 'dmn', title: 'DMN 1.3')]),
              MindMapTopic(id: 'p2', title: 'Design', children: [MindMapTopic(id: 'erd', title: 'ERD'), MindMapTopic(id: 'uml', title: 'UML (14)')]),
              MindMapTopic(id: 'p3', title: 'General', children: [MindMapTopic(id: 'fc', title: 'Flowchart'), MindMapTopic(id: 'mm', title: 'Mind Map'), MindMapTopic(id: 'wf', title: 'Workflow')]),
            ],
          ),
        ),
      );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimMindMapEditor(
      controller: _ctrl,
      theme: widget.darkMode ? MindMapThemeData.dark() : MindMapThemeData.light(),
    );
  }
}

class WorkflowStudioPage extends StatefulWidget {
  const WorkflowStudioPage({super.key, required this.darkMode});
  final bool darkMode;
  @override
  State<WorkflowStudioPage> createState() => _WorkflowStudioPageState();
}

class _WorkflowStudioPageState extends State<WorkflowStudioPage> {
  late final CoimWorkflowController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimWorkflowController(
      theme: widget.darkMode ? WorkflowThemeData.dark() : WorkflowThemeData.light(),
    )..createBlankWorkflow(name: 'Order Sync');
    final w = _ctrl.modeling.createNodeFromCatalog('trigger.webhook', id: 'wf_wh')!;
    final h = _ctrl.modeling.createNodeFromCatalog('action.http', id: 'wf_api')!;
    final c = _ctrl.modeling.createNodeFromCatalog('flow.condition', id: 'wf_cond')!;
    final e = _ctrl.modeling.createNodeFromCatalog('end.complete', id: 'wf_done')!;
    _ctrl.modeling.connect(w.id, 'out', h.id, 'in');
    _ctrl.modeling.connect(h.id, 'out', c.id, 'in');
    _ctrl.modeling.connect(c.id, 'true', e.id, 'in');
    _ctrl.runAutoLayout();
    _ctrl.applyExecutionState({
      w.id: const WorkflowExecutionState(status: WorkflowExecutionStatus.succeeded, badge: '200 OK'),
      h.id: const WorkflowExecutionState(status: WorkflowExecutionStatus.running, badge: 'running'),
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CoimWorkflowEditor(
      controller: _ctrl,
      theme: widget.darkMode ? WorkflowThemeData.dark() : WorkflowThemeData.light(),
    );
  }
}
