import 'package:coim_diagram_flutter/cmmn_editor.dart';
import 'package:coim_diagram_flutter/dmn_editor.dart';
import 'package:coim_diagram_flutter/flowchart_editor.dart';
import 'package:coim_diagram_flutter/mindmap_editor.dart';
import 'package:coim_diagram_flutter/uml_editor.dart';
import 'package:coim_diagram_flutter/workflow_editor.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

class DmnStudioPage extends StatefulWidget {
  const DmnStudioPage({
    super.key,
    required this.darkMode,
    this.viewerMode = false,
  });

  final bool darkMode;
  final bool viewerMode;

  @override
  State<DmnStudioPage> createState() => _DmnStudioPageState();
}

class _DmnStudioPageState extends State<DmnStudioPage> {
  late final CoimDmnController _ctrl;
  late final CoimDmnViewerController _viewerCtrl;

  DmnThemeData get _theme =>
      widget.darkMode ? DmnThemeData.dark() : DmnThemeData.light();

  @override
  void initState() {
    super.initState();
    _ctrl = CoimDmnController(theme: _theme)
      ..createBlankDiagram(name: 'Credit Approval');
    final inpScore = _ctrl.modeling.createInputData(
      id: 'inp_score',
      name: 'Credit Score',
      x: 70,
      y: 290,
    );
    final inpDebt = _ctrl.modeling.createInputData(
      id: 'inp_debt',
      name: 'Debt Ratio',
      x: 280,
      y: 290,
    );
    final bkm = _ctrl.modeling.createBkm(
      id: 'bkm_policy',
      name: 'Rate Policy',
      x: 490,
      y: 190,
    );
    final decRisk = _ctrl.modeling.createDecision(
      id: 'dec_risk',
      name: 'Risk Tier',
      x: 165,
      y: 155,
    );
    final decApprove = _ctrl.modeling.createDecision(
      id: 'dec_approve',
      name: 'Approval Decision',
      x: 165,
      y: 24,
    );
    _ctrl.modeling.updateInputClause(
      decRisk.id,
      0,
      label: 'Credit Score',
      expression: 'creditScore',
      typeRef: 'number',
    );
    _ctrl.modeling.addInputClause(
      decRisk.id,
      label: 'Debt Ratio',
      expression: 'debtRatio',
      typeRef: 'number',
    );
    _ctrl.modeling.setHitPolicy(decRisk.id, DmnHitPolicy.first);
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 0,
      isInput: true,
      columnIndex: 0,
      expression: '>= 720',
    );
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 0,
      isInput: true,
      columnIndex: 1,
      expression: '<= 0.35',
    );
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 0,
      isInput: false,
      columnIndex: 0,
      expression: '"low"',
    );
    _ctrl.modeling.addRule(decRisk.id);
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 1,
      isInput: true,
      columnIndex: 0,
      expression: '>= 640',
    );
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 1,
      isInput: true,
      columnIndex: 1,
      expression: '<= 0.50',
    );
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 1,
      isInput: false,
      columnIndex: 0,
      expression: '"medium"',
    );
    _ctrl.modeling.addRule(decRisk.id);
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 2,
      isInput: true,
      columnIndex: 0,
      expression: '-',
    );
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 2,
      isInput: true,
      columnIndex: 1,
      expression: '-',
    );
    _ctrl.modeling.setRuleCell(
      decRisk.id,
      ruleIndex: 2,
      isInput: false,
      columnIndex: 0,
      expression: '"high"',
    );
    _ctrl.modeling.setLiteralExpression(
      decApprove.id,
      'if riskTier = "low" then "Approve" else if riskTier = "medium" then "Manual Review" else "Decline"',
    );
    _ctrl.modeling.connect(inpScore.id, decRisk.id);
    _ctrl.modeling.connect(inpDebt.id, decRisk.id);
    _ctrl.modeling.connect(decRisk.id, decApprove.id);
    _ctrl.modeling.connect(bkm.id, decApprove.id);

    _viewerCtrl = CoimDmnViewerController(theme: _theme)
      ..importDefinitions(_ctrl.definitions!);
  }

  @override
  void didUpdateWidget(covariant DmnStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _ctrl.updateTheme(_theme);
      _viewerCtrl.updateTheme(_theme);
    }
    if (oldWidget.viewerMode != widget.viewerMode && widget.viewerMode) {
      final defs = _ctrl.definitions;
      if (defs != null) _viewerCtrl.importDefinitions(defs);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _viewerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.viewerMode) {
      return CoimDmnViewer.controller(controller: _viewerCtrl, theme: _theme);
    }
    return CoimDmnEditor(controller: _ctrl, theme: _theme);
  }
}

class CmmnStudioPage extends StatefulWidget {
  const CmmnStudioPage({
    super.key,
    required this.darkMode,
    this.viewerMode = false,
  });

  final bool darkMode;
  final bool viewerMode;

  @override
  State<CmmnStudioPage> createState() => _CmmnStudioPageState();
}

class _CmmnStudioPageState extends State<CmmnStudioPage> {
  late final CoimCmmnController _ctrl;
  late final CoimCmmnViewerController _viewerCtrl;
  bool _showLive = false;

  CmmnThemeData get _theme =>
      widget.darkMode ? CmmnThemeData.dark() : CmmnThemeData.light();

  @override
  void initState() {
    super.initState();
    _ctrl = CoimCmmnController(theme: _theme)
      ..createBlankCase(name: 'Insurance Claim');
    final role = _ctrl.modeling.addRole(name: 'Claim Adjuster');
    final stg = _ctrl.modeling.createStage(name: 'Investigation');
    final tAssess = _ctrl.modeling.createTask(
      name: 'Assess Damage',
      taskKind: CmmnTaskKind.human,
      parentStageId: stg.id,
    );
    _ctrl.modeling.assignRole(tAssess.id, role.id);
    final tScore = _ctrl.modeling.createTask(
      name: 'Fraud Check',
      taskKind: CmmnTaskKind.decision,
      parentStageId: stg.id,
    );
    final ms = _ctrl.modeling.createMilestone(
      name: 'Claim Approved',
      parentStageId: stg.id,
    );
    final evt = _ctrl.modeling.createEventListener(
      name: 'SLA Timer',
      listenerKind: CmmnEventListenerKind.timer,
    );
    _ctrl.modeling.connectWithSentry(
      sourcePlanItemId: tAssess.id,
      targetPlanItemId: ms.id,
      ifPart: 'approved == true',
    );
    _ctrl.modeling.connectWithSentry(
      sourcePlanItemId: tScore.id,
      targetPlanItemId: ms.id,
    );
    _ctrl.modeling.createCaseFileItem(name: 'Claim Packet');
    _ctrl.modeling.updatePlanItem(evt.id, isDiscretionary: false);
    _ctrl.runAutoLayout();

    _viewerCtrl = CoimCmmnViewerController(theme: _theme)
      ..importDefinitions(_ctrl.definitions!);
  }

  @override
  void didUpdateWidget(covariant CmmnStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _ctrl.updateTheme(_theme);
      _viewerCtrl.updateTheme(_theme);
    }
    if (oldWidget.viewerMode != widget.viewerMode && widget.viewerMode) {
      final defs = _ctrl.definitions;
      if (defs != null) _viewerCtrl.importDefinitions(defs);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _viewerCtrl.dispose();
    super.dispose();
  }

  void _toggleLive(bool v) {
    setState(() => _showLive = v);
    final cp = _ctrl.definitions?.primaryCase.casePlanModel;
    if (v && cp != null && cp.planItems.length >= 4) {
      final states = <String, CmmnLifecycleState>{
        cp.planItems[0].id: CmmnLifecycleState.active,
        cp.planItems[1].id: CmmnLifecycleState.completed,
        cp.planItems[2].id: CmmnLifecycleState.active,
        cp.planItems[3].id: CmmnLifecycleState.enabled,
      };
      _ctrl.applyCaseLifecycleState(states);
      _viewerCtrl.applyCaseLifecycleState(states);
    } else {
      _ctrl.clearLifecycleStates();
      _viewerCtrl.clearLifecycleStates();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: <Widget>[
              FilterChip(
                label: const Text('Simulate External Case Lifecycle'),
                selected: _showLive,
                onSelected: _toggleLive,
              ),
            ],
          ),
        ),
        Expanded(
          child: widget.viewerMode
              ? CoimCmmnViewer(controller: _viewerCtrl, theme: _theme)
              : CoimCmmnEditor(controller: _ctrl, theme: _theme),
        ),
      ],
    );
  }
}

class UmlStudioPage extends StatefulWidget {
  const UmlStudioPage({
    super.key,
    required this.darkMode,
    this.viewerMode = false,
  });

  final bool darkMode;
  final bool viewerMode;

  @override
  State<UmlStudioPage> createState() => _UmlStudioPageState();
}

class _UmlStudioPageState extends State<UmlStudioPage> {
  late final CoimUmlController _ctrl;
  late final CoimUmlViewerController _viewerCtrl;

  UmlThemeData get _theme =>
      widget.darkMode ? UmlThemeData.dark() : UmlThemeData.light();

  @override
  void initState() {
    super.initState();
    final customer = UmlElement(
      id: 'cls_customer',
      name: 'Customer',
      kind: UmlElementKind.umlClass,
      attributes: [
        UmlAttribute(name: 'id', type: 'UUID'),
        UmlAttribute(name: 'email', type: 'String'),
      ],
      operations: [UmlOperation(name: 'placeOrder', returnType: 'Order')],
    );
    final order = UmlElement(
      id: 'cls_order',
      name: 'Order',
      kind: UmlElementKind.umlClass,
      attributes: [
        UmlAttribute(name: 'id', type: 'UUID'),
        UmlAttribute(name: 'total', type: 'Decimal'),
      ],
      operations: [UmlOperation(name: 'pay', returnType: 'bool')],
    );
    final item = UmlElement(
      id: 'cls_item',
      name: 'OrderItem',
      kind: UmlElementKind.umlClass,
      attributes: [
        UmlAttribute(name: 'sku', type: 'String'),
        UmlAttribute(name: 'qty', type: 'int'),
      ],
    );
    final llClient = UmlElement(
      id: 'll_client',
      name: ':Client',
      kind: UmlElementKind.lifeline,
    );
    final llOrder = UmlElement(
      id: 'll_order',
      name: ':Order',
      kind: UmlElementKind.lifeline,
      classifierRef: order.id,
    );
    final llPay = UmlElement(
      id: 'll_pay',
      name: ':Gateway',
      kind: UmlElementKind.lifeline,
    );
    final frag = UmlElement(
      id: 'frag_alt',
      name: '[authorized]',
      kind: UmlElementKind.combinedFragment,
      fragmentOperator: 'alt',
    );
    final tmOrder = UmlElement(
      id: 'tm_order',
      name: 'OrderState',
      kind: UmlElementKind.timingTimeline,
      timingIntervals: [
        UmlTimingInterval(stateName: 'Draft', startTick: 0, endTick: 2),
        UmlTimingInterval(stateName: 'Paid', startTick: 2, endTick: 5),
        UmlTimingInterval(stateName: 'Shipped', startTick: 5, endTick: 8),
      ],
    );
    final tmPay = UmlElement(
      id: 'tm_pay',
      name: 'PaymentState',
      kind: UmlElementKind.timingTimeline,
      timingIntervals: [
        UmlTimingInterval(stateName: 'Pending', startTick: 0, endTick: 2),
        UmlTimingInterval(stateName: 'Captured', startTick: 2, endTick: 8),
      ],
    );
    final stInit = UmlElement(
      id: 'st_init',
      name: 'Start',
      kind: UmlElementKind.stateInitial,
    );
    final stPaid = UmlElement(
      id: 'st_paid',
      name: 'Paid',
      kind: UmlElementKind.state,
      entryAction: 'sendReceipt()',
    );
    final stDone = UmlElement(
      id: 'st_done',
      name: 'Done',
      kind: UmlElementKind.stateFinal,
    );
    final actor = UmlElement(
      id: 'act_buyer',
      name: 'Buyer',
      kind: UmlElementKind.actor,
    );
    final ucCheckout = UmlElement(
      id: 'uc_checkout',
      name: 'Checkout',
      kind: UmlElementKind.useCase,
    );

    final model = UmlModel(
      id: 'Model_Coim',
      name: 'Commerce Architecture',
      elements: [
        customer,
        order,
        item,
        llClient,
        llOrder,
        llPay,
        frag,
        tmOrder,
        tmPay,
        stInit,
        stPaid,
        stDone,
        actor,
        ucCheckout,
      ],
      relationships: [
        UmlRelationship(
          id: 'rel_places',
          kind: UmlRelationshipKind.association,
          sourceId: customer.id,
          targetId: order.id,
          label: 'places',
          sourceMultiplicity: '1',
          targetMultiplicity: '0..*',
        ),
        UmlRelationship(
          id: 'rel_comp',
          kind: UmlRelationshipKind.composition,
          sourceId: order.id,
          targetId: item.id,
          sourceMultiplicity: '1',
          targetMultiplicity: '1..*',
        ),
        UmlRelationship(
          id: 'm1',
          kind: UmlRelationshipKind.syncMessage,
          sourceId: llClient.id,
          targetId: llOrder.id,
          label: 'pay(orderId)',
        ),
        UmlRelationship(
          id: 'm2',
          kind: UmlRelationshipKind.asyncMessage,
          sourceId: llOrder.id,
          targetId: llPay.id,
          label: 'charge()',
        ),
        UmlRelationship(
          id: 'm3',
          kind: UmlRelationshipKind.replyMessage,
          sourceId: llPay.id,
          targetId: llOrder.id,
          label: 'ok: Receipt',
        ),
        UmlRelationship(
          id: 'tr_1',
          kind: UmlRelationshipKind.transition,
          sourceId: stInit.id,
          targetId: stPaid.id,
          trigger: 'paid',
        ),
        UmlRelationship(
          id: 'tr_2',
          kind: UmlRelationshipKind.transition,
          sourceId: stPaid.id,
          targetId: stDone.id,
          trigger: 'shipped',
        ),
        UmlRelationship(
          id: 'uc_rel',
          kind: UmlRelationshipKind.association,
          sourceId: actor.id,
          targetId: ucCheckout.id,
        ),
      ],
      diagrams: [
        UmlDiagram(
          id: 'd_cls',
          name: 'Classes',
          kind: UmlDiagramKind.classDiagram,
          nodes: [
            UmlDiagramNode(elementId: customer.id, x: 40, y: 80, width: 196, height: 132),
            UmlDiagramNode(elementId: order.id, x: 310, y: 80, width: 196, height: 132),
            UmlDiagramNode(elementId: item.id, x: 580, y: 80, width: 186, height: 112),
          ],
          edges: [
            UmlDiagramEdge(relationshipId: 'rel_places'),
            UmlDiagramEdge(relationshipId: 'rel_comp'),
          ],
        ),
        UmlDiagram(
          id: 'd_seq',
          name: 'Checkout Seq',
          kind: UmlDiagramKind.sequenceDiagram,
          nodes: [
            UmlDiagramNode(elementId: llClient.id, x: 60, y: 36, width: 128, height: 320),
            UmlDiagramNode(elementId: llOrder.id, x: 260, y: 36, width: 128, height: 320),
            UmlDiagramNode(elementId: llPay.id, x: 460, y: 36, width: 128, height: 320),
            UmlDiagramNode(elementId: frag.id, x: 220, y: 158, width: 396, height: 148),
          ],
          edges: [
            UmlDiagramEdge(relationshipId: 'm1', messageY: 116),
            UmlDiagramEdge(relationshipId: 'm2', messageY: 196),
            UmlDiagramEdge(relationshipId: 'm3', messageY: 256),
          ],
        ),
        UmlDiagram(
          id: 'd_time',
          name: 'Order Timing',
          kind: UmlDiagramKind.timingDiagram,
          nodes: [
            UmlDiagramNode(elementId: tmOrder.id, x: 40, y: 40, width: 640, height: 132),
            UmlDiagramNode(elementId: tmPay.id, x: 40, y: 204, width: 640, height: 132),
          ],
        ),
        UmlDiagram(
          id: 'd_state',
          name: 'Order States',
          kind: UmlDiagramKind.stateMachineDiagram,
          nodes: [
            UmlDiagramNode(elementId: stInit.id, x: 60, y: 120, width: 28, height: 28),
            UmlDiagramNode(elementId: stPaid.id, x: 180, y: 86, width: 190, height: 96),
            UmlDiagramNode(elementId: stDone.id, x: 470, y: 120, width: 28, height: 28),
          ],
          edges: [
            UmlDiagramEdge(relationshipId: 'tr_1'),
            UmlDiagramEdge(relationshipId: 'tr_2'),
          ],
        ),
        UmlDiagram(
          id: 'd_usecase',
          name: 'Use Cases',
          kind: UmlDiagramKind.useCaseDiagram,
          nodes: [
            UmlDiagramNode(elementId: actor.id, x: 80, y: 80, width: 54, height: 88),
            UmlDiagramNode(elementId: ucCheckout.id, x: 240, y: 92, width: 164, height: 64),
          ],
          edges: [UmlDiagramEdge(relationshipId: 'uc_rel')],
        ),
      ],
    );
    _ctrl = CoimUmlController(theme: _theme)..importModel(model);
    _viewerCtrl = CoimUmlViewerController(theme: _theme)..importModel(model);
  }

  @override
  void didUpdateWidget(covariant UmlStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _ctrl.updateTheme(_theme);
      _viewerCtrl.updateTheme(_theme);
    }
    if (oldWidget.viewerMode != widget.viewerMode && widget.viewerMode) {
      final m = _ctrl.model;
      if (m != null) _viewerCtrl.importModel(m, diagramId: _ctrl.activeDiagramId);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _viewerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.viewerMode) {
      return CoimUmlViewer.controller(controller: _viewerCtrl, theme: _theme);
    }
    return CoimUmlEditor(controller: _ctrl, theme: _theme);
  }
}

class FlowchartStudioPage extends StatefulWidget {
  const FlowchartStudioPage({
    super.key,
    required this.darkMode,
    this.viewerMode = false,
  });

  final bool darkMode;
  final bool viewerMode;

  @override
  State<FlowchartStudioPage> createState() => _FlowchartStudioPageState();
}

class _FlowchartStudioPageState extends State<FlowchartStudioPage> {
  late final CoimFlowchartController _ctrl;
  late final CoimFlowchartViewerController _viewerCtrl;

  FlowchartThemeData get _theme =>
      widget.darkMode ? FlowchartThemeData.dark() : FlowchartThemeData.light();

  @override
  void initState() {
    super.initState();
    _ctrl = CoimFlowchartController(theme: _theme)
      ..importMermaid(
        'flowchart TD\n'
        '  subgraph Payments\n'
        '    P["Process Payment"]\n'
        '    D[("Save Receipt")]\n'
        '  end\n'
        '  S(["Start Checkout"]) --> C{"Authorized?"}\n'
        '  C -->|Yes| P\n'
        '  C -->|No| E(["Reject Order"])\n'
        '  P --> D\n'
        '  D -.-> N["Send Email"]',
      );
    _viewerCtrl = CoimFlowchartViewerController(theme: _theme)
      ..importDocument(_ctrl.document!);
  }

  @override
  void didUpdateWidget(covariant FlowchartStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _ctrl.updateTheme(_theme);
      _viewerCtrl.updateTheme(_theme);
    }
    if (oldWidget.viewerMode != widget.viewerMode && widget.viewerMode) {
      final doc = _ctrl.document;
      if (doc != null) _viewerCtrl.importDocument(doc);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _viewerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.viewerMode) {
      return CoimFlowchartViewer(
        controller: _viewerCtrl,
        theme: _theme,
      );
    }
    return CoimFlowchartEditor(controller: _ctrl, theme: _theme);
  }
}

class MindMapStudioPage extends StatefulWidget {
  const MindMapStudioPage({
    super.key,
    required this.darkMode,
    this.viewerMode = false,
  });

  final bool darkMode;
  final bool viewerMode;

  @override
  State<MindMapStudioPage> createState() => _MindMapStudioPageState();
}

class _MindMapStudioPageState extends State<MindMapStudioPage> {
  late final CoimMindMapController _ctrl;
  late final CoimMindMapViewerController _viewerCtrl;

  MindMapThemeData get _theme =>
      widget.darkMode ? MindMapThemeData.dark() : MindMapThemeData.light();

  @override
  void initState() {
    super.initState();
    final doc = MindMapDocument(
      id: 'mm_coim',
      root: MindMapTopic(
        id: 'root',
        title: 'Coim Ecosystem',
        notes: 'Native Dart & Flutter multi-domain diagramming toolkit.',
        children: [
          MindMapTopic(
            id: 'p1',
            title: 'Process & Cases',
            colorHex: '#0F766E',
            priority: 1,
            progress: 90,
            children: [
              MindMapTopic(id: 'bpmn', title: 'BPMN 2.0.2', progress: 100),
              MindMapTopic(id: 'cmmn', title: 'CMMN 1.1', progress: 85),
              MindMapTopic(id: 'dmn', title: 'DMN 1.3', progress: 90),
            ],
          ),
          MindMapTopic(
            id: 'p2',
            title: 'Software Design',
            colorHex: '#2563EB',
            priority: 2,
            progress: 85,
            children: [
              MindMapTopic(id: 'erd', title: 'ERD (SQL DDL)', progress: 95),
              MindMapTopic(id: 'uml', title: 'UML 2.5 (14)', progress: 80),
            ],
          ),
          MindMapTopic(
            id: 'p3',
            title: 'General & Flows',
            colorHex: '#7C3AED',
            priority: 3,
            progress: 85,
            children: [
              MindMapTopic(id: 'fc', title: 'Flowchart', progress: 90),
              MindMapTopic(id: 'mm', title: 'Mind Map', progress: 90),
              MindMapTopic(id: 'wf', title: 'Workflow', progress: 85),
            ],
          ),
        ],
      ),
      relationships: [
        MindMapRelationship(
          id: 'mm_rel_1',
          sourceId: 'dmn',
          targetId: 'fc',
          label: 'FEEL rules',
        ),
      ],
    );
    _ctrl = CoimMindMapController(theme: _theme)..importDocument(doc);
    _viewerCtrl = CoimMindMapViewerController(theme: _theme)
      ..importDocument(doc);
  }

  @override
  void didUpdateWidget(covariant MindMapStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _ctrl.updateTheme(_theme);
      _viewerCtrl.updateTheme(_theme);
    }
    if (oldWidget.viewerMode != widget.viewerMode && widget.viewerMode) {
      final doc = _ctrl.document;
      if (doc != null) _viewerCtrl.importDocument(doc);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _viewerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.viewerMode) {
      return CoimMindMapViewer.controller(
        controller: _viewerCtrl,
        theme: _theme,
      );
    }
    return CoimMindMapEditor(controller: _ctrl, theme: _theme);
  }
}

class WorkflowStudioPage extends StatefulWidget {
  const WorkflowStudioPage({
    super.key,
    required this.darkMode,
    this.viewerMode = false,
  });

  final bool darkMode;
  final bool viewerMode;

  @override
  State<WorkflowStudioPage> createState() => _WorkflowStudioPageState();
}

class _WorkflowStudioPageState extends State<WorkflowStudioPage> {
  late final CoimWorkflowController _ctrl;
  late final CoimWorkflowViewerController _viewerCtrl;
  bool _showExecution = true;

  WorkflowThemeData get _theme =>
      widget.darkMode ? WorkflowThemeData.dark() : WorkflowThemeData.light();

  @override
  void initState() {
    super.initState();
    _ctrl = CoimWorkflowController(theme: _theme)
      ..createBlankWorkflow(name: 'Order Sync');
    _ctrl.modeling.addVariable(
      WorkflowVariable(name: 'apiToken', type: 'string', defaultValue: 'sk_live_demo'),
    );
    _ctrl.modeling.addVariable(
      WorkflowVariable(name: 'retryLimit', type: 'number', defaultValue: '3'),
    );
    final w = _ctrl.modeling.createNodeFromCatalog('trigger.webhook', id: 'wf_wh')!;
    final h = _ctrl.modeling.createNodeFromCatalog('action.http', id: 'wf_api')!;
    final c = _ctrl.modeling.createNodeFromCatalog('flow.condition', id: 'wf_cond')!;
    final e = _ctrl.modeling.createNodeFromCatalog('end.complete', id: 'wf_done')!;
    _ctrl.modeling.connect(w.id, 'out', h.id, 'in');
    _ctrl.modeling.connect(h.id, 'out', c.id, 'in');
    _ctrl.modeling.connect(c.id, 'true', e.id, 'in', label: '2xx OK');
    _ctrl.runAutoLayout();

    _viewerCtrl = CoimWorkflowViewerController(theme: _theme)
      ..importDocument(_ctrl.document!);
    _applyExecOverlay(true);
  }

  void _applyExecOverlay(bool enabled) {
    if (enabled) {
      final state = <String, WorkflowExecutionState>{
        'wf_wh': const WorkflowExecutionState(
          status: WorkflowExecutionStatus.succeeded,
          durationMs: 14,
          outputPreview: '200 OK',
        ),
        'wf_api': const WorkflowExecutionState(
          status: WorkflowExecutionStatus.running,
          durationMs: 182,
          outputPreview: 'POST /orders',
        ),
      };
      _ctrl.applyExecutionState(state);
      _viewerCtrl.applyExecutionState(state);
    } else {
      _ctrl.clearExecutionState();
      _viewerCtrl.clearExecutionState();
    }
  }

  @override
  void didUpdateWidget(covariant WorkflowStudioPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.darkMode != widget.darkMode) {
      _ctrl.updateTheme(_theme);
      _viewerCtrl.updateTheme(_theme);
    }
    if (oldWidget.viewerMode != widget.viewerMode && widget.viewerMode) {
      final doc = _ctrl.document;
      if (doc != null) {
        _viewerCtrl.importDocument(doc);
        if (_showExecution) _applyExecOverlay(true);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _viewerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: <Widget>[
              FilterChip(
                label: const Text('Execution Overlay'),
                selected: _showExecution,
                onSelected: (v) {
                  setState(() => _showExecution = v);
                  _applyExecOverlay(v);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: widget.viewerMode
              ? CoimWorkflowViewer(
                  controller: _viewerCtrl,
                  theme: _theme,
                )
              : CoimWorkflowEditor(controller: _ctrl, theme: _theme),
        ),
      ],
    );
  }
}
