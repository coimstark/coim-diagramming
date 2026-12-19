import 'package:coim_diagram_scene/coim_diagram_scene.dart';
import 'package:coim_workflow_modeler/coim_workflow_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('WorkflowModeling enforces port direction/type and undo/redo', () {
    final m = HeadlessWorkflowModeler()..createBlankWorkflow(name: 'Sync');
    final t = m.workflowModeling.createNodeFromCatalog('trigger.webhook')!;
    final h = m.workflowModeling.createNodeFromCatalog('action.http')!;
    expect(m.workflowModeling.connect(t.id, 'out', h.id, 'in'), isNotNull);
    expect(m.workflowModeling.connect(h.id, 'in', t.id, 'out'), isNull);
    m.undo();
    expect(m.document!.edges, isEmpty);
    m.dispose();
  });

  test('WorkflowRules enforces port multiplicity and disallows cycles unless allowLoops', () {
    final catalog = WorkflowNodeCatalog(custom: const [
      WorkflowNodeDefinition(
        id: 'custom.single',
        displayName: 'Single',
        category: 'Custom',
        ports: [
          WorkflowPortDefinition(id: 'in', name: 'in', direction: WorkflowPortDirection.input, multiple: false),
          WorkflowPortDefinition(id: 'out', name: 'out', direction: WorkflowPortDirection.output, multiple: false),
        ],
      ),
    ]);
    final m = HeadlessWorkflowModeler(catalog: catalog)..createBlankWorkflow();
    addTearDown(m.dispose);
    final a = m.workflowModeling.createNodeFromCatalog('custom.single', id: 'a')!;
    final b = m.workflowModeling.createNodeFromCatalog('custom.single', id: 'b')!;
    final c = m.workflowModeling.createNodeFromCatalog('custom.single', id: 'c')!;

    expect(m.workflowModeling.connect(a.id, 'out', b.id, 'in'), isNotNull);
    // Single-cardinality output and input reject second connection.
    expect(m.workflowModeling.connect(a.id, 'out', c.id, 'in'), isNull);
    expect(m.workflowModeling.connect(c.id, 'out', b.id, 'in'), isNull);
    expect(
      m.workflowRules.compatibilityError(a.id, 'out', c.id, 'in'),
      contains('one connection'),
    );

    // Cycle disallowed by default.
    expect(m.workflowModeling.connect(b.id, 'out', a.id, 'in'), isNull);
    expect(m.workflowRules.compatibilityError(b.id, 'out', a.id, 'in'), contains('Cycles'));

    // Cycle allowed when doc.allowLoops is true.
    m.document!.allowLoops = true;
    expect(m.workflowModeling.connect(b.id, 'out', a.id, 'in'), isNotNull);

    // Also allowed on a cycle containing flow.loop even with allowLoops = false.
    m.document!.allowLoops = false;
    final l = m.workflowModeling.createNodeFromCatalog('flow.loop', id: 'loop1')!;
    final h = m.workflowModeling.createNodeFromCatalog('action.http', id: 'http1')!;
    expect(m.workflowModeling.connect(l.id, 'body', h.id, 'in'), isNotNull);
    expect(m.workflowModeling.connect(h.id, 'out', l.id, 'in'), isNotNull);
  });

  test('WorkflowModeling supports rename, variables CRUD, groups, edge updates, and resize sync', () {
    final m = HeadlessWorkflowModeler()..createBlankWorkflow();
    addTearDown(m.dispose);
    final n1 = m.workflowModeling.createNodeFromCatalog('trigger.webhook', id: 'n1')!;
    final n2 = m.workflowModeling.createNodeFromCatalog('action.http', id: 'n2')!;
    final edge = m.workflowModeling.connect(n1.id, 'out', n2.id, 'in', id: 'e1')!;

    m.workflowModeling.renameNode(n1.id, 'Order Webhook');
    expect(m.document!.nodeById(n1.id)?.title, 'Order Webhook');

    m.workflowModeling.addVariable(WorkflowVariable(name: 'baseUrl', type: 'string', defaultValue: 'https://a.test'));
    m.workflowModeling.updateVariable('baseUrl', WorkflowVariable(name: 'apiHost', type: 'string', defaultValue: 'https://b.test'));
    expect(m.document!.variables.single.name, 'apiHost');
    expect(m.document!.variables.single.defaultValue, 'https://b.test');
    m.workflowModeling.removeVariable('apiHost');
    expect(m.document!.variables, isEmpty);

    final g = m.workflowModeling.createGroup(id: 'g1', name: 'Stage 1', x: 10, y: 20, width: 300, height: 180);
    m.workflowModeling.updateGroup(g.id, name: 'Ingress', width: 360);
    expect(m.document!.groupById('g1')?.name, 'Ingress');
    expect(m.document!.groupById('g1')?.width, 360);
    m.workflowModeling.assignNodeToGroup(n1.id, g.id);
    expect(m.document!.nodeById(n1.id)?.groupId, g.id);

    m.workflowModeling.updateEdge(edge.id, label: 'ok', condition: 'status == 200');
    expect(m.document!.edgeById(edge.id)?.label, 'ok');
    expect(m.document!.edgeById(edge.id)?.condition, 'status == 200');
    m.workflowModeling.updateEdge(edge.id, clearCondition: true);
    expect(m.document!.edgeById(edge.id)?.condition, isNull);
    expect(m.document!.edgeById(edge.id)?.label, 'ok');

    // Group resize syncs back to WorkflowGroup bounds on execute & revert.
    final gShape = m.elementRegistry.get('g1')! as DiagramShape;
    m.diagram.modeling.resizeShape(gShape, const DiagramRect(15, 25, 500, 320));
    expect(m.document!.groupById('g1')?.width, 500);
    expect(m.document!.groupById('g1')?.height, 320);
    m.undo();
    expect(m.document!.groupById('g1')?.width, 360);
    expect(m.document!.groupById('g1')?.height, 180);

    // Deleting a group clears member node groupId.
    m.workflowModeling.deleteElement(g.id);
    expect(m.document!.nodeById(n1.id)?.groupId, isNull);
  });
}
