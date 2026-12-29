import 'package:coim_diagram_flutter/bpmn_editor.dart';

/// Built-in representative BPMN 2.0.2 sample models for the example app.
final class SampleBpmnDocument {
  const SampleBpmnDocument({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.profile,
    required this.xml,
    this.iconType = 'bpmn:SubProcess',
    this.requiresAutoLayout = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final BpmnModdleProfile profile;
  final String xml;
  final String iconType;
  final bool requiresAutoLayout;
}

const List<SampleBpmnDocument> sampleBpmnDocuments = <SampleBpmnDocument>[
  SampleBpmnDocument(
    id: 'order_fulfillment',
    title: 'Order Fulfillment Collaboration',
    subtitle: 'Pools, swimlanes, boundary timer, colors & message flows',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:Participant',
    xml: _orderFulfillmentXml,
  ),
  SampleBpmnDocument(
    id: 'zeebe_payment',
    title: 'Payment Orchestration (Zeebe)',
    subtitle: 'Camunda 8 / Zeebe TaskDefinition, Assignment & Form bindings',
    profile: BpmnModdleProfile.zeebe,
    iconType: 'bpmn:ServiceTask',
    xml: _zeebePaymentXml,
  ),
  SampleBpmnDocument(
    id: 'camunda7_invoice',
    title: 'Invoice Approval (Camunda 7)',
    subtitle: 'camunda:assignee, candidateGroups & async continuations',
    profile: BpmnModdleProfile.camunda7,
    iconType: 'bpmn:UserTask',
    xml: _camunda7InvoiceXml,
  ),
  SampleBpmnDocument(
    id: 'incident_escalation',
    title: 'Incident Escalation Sub-Process',
    subtitle: 'Expanded SubProcess, Link events & Parallel/XOR gateways',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:SubProcess',
    xml: _incidentEscalationXml,
  ),
  SampleBpmnDocument(
    id: 'collapsed_subprocess_drilldown',
    title: 'Order Verification (Sub-Process Drilldown)',
    subtitle: 'Collapsed SubProcess with child plane — double-tap to drill in',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:CallActivity',
    xml: _collapsedDrilldownXml,
  ),
  SampleBpmnDocument(
    id: 'transaction_compensation',
    title: 'Booking Transaction & Compensation',
    subtitle: 'Transaction scope, Event SubProcess, Compensation & Group',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:Transaction',
    xml: _transactionCompensationXml,
  ),
  SampleBpmnDocument(
    id: 'zeebe_feel_order',
    title: 'Connector Templates & FEEL Routing',
    subtitle: 'JSON Element Templates + FEEL expressions & DMN routing',
    profile: BpmnModdleProfile.zeebe,
    iconType: 'bpmn:ServiceTask',
    xml: _zeebeFeelTemplateXml,
  ),
  SampleBpmnDocument(
    id: 'choreography_order',
    title: 'Order Negotiation (Choreography)',
    subtitle: 'OMG BPMN 2.0.2 ChoreographyTask, Participant bands & SubChoreography',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:ChoreographyTask',
    xml: _choreographyOrderXml,
  ),
  SampleBpmnDocument(
    id: 'conversation_arch',
    title: 'Partner Sync (Conversation)',
    subtitle: 'OMG BPMN 2.0.2 Conversation, SubConversation & ConversationLink',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:Conversation',
    xml: _conversationArchXml,
  ),
  SampleBpmnDocument(
    id: 'auto_layout_demo',
    title: 'Auto-Layout Semantic Graph',
    subtitle: 'DI-less semantic process automatically laid out on import',
    profile: BpmnModdleProfile.standard,
    iconType: 'bpmn:ExclusiveGateway',
    requiresAutoLayout: true,
    xml: _autoLayoutSemanticXml,
  ),
];

/// Built-in Camunda / Zeebe Element Templates JSON catalog registered in the
/// reference studio using the public `registerElementTemplatesJson` SDK API.
const String builtInElementTemplatesJson = r'''
[
  {
    "$schema": "https://unpkg.com/@camunda/zeebe-element-templates-json-schema/resources/schema.json",
    "id": "io.camunda.connectors.HttpJson.v2",
    "name": "HTTP REST Connector",
    "description": "Invokes an external REST API using Zeebe TaskDefinition & Headers.",
    "version": 2,
    "appliesTo": ["bpmn:Task", "bpmn:ServiceTask"],
    "elementType": { "value": "bpmn:ServiceTask" },
    "groups": [
      { "id": "endpoint", "label": "HTTP Endpoint" },
      { "id": "payload", "label": "Payload & Retries" }
    ],
    "properties": [
      {
        "type": "Hidden",
        "value": "io.camunda:http-json:1",
        "binding": { "type": "zeebe:taskDefinition:type" }
      },
      {
        "id": "method",
        "label": "HTTP Method",
        "type": "Dropdown",
        "group": "endpoint",
        "value": "POST",
        "choices": [
          { "name": "GET", "value": "GET" },
          { "name": "POST", "value": "POST" },
          { "name": "PUT", "value": "PUT" },
          { "name": "DELETE", "value": "DELETE" }
        ],
        "binding": { "type": "zeebe:input", "name": "method" }
      },
      {
        "id": "url",
        "label": "Endpoint URL",
        "type": "String",
        "group": "endpoint",
        "feel": "optional",
        "value": "=\"https://api.example.com/v1/orders\"",
        "constraints": { "notEmpty": true },
        "binding": { "type": "zeebe:input", "name": "url" }
      },
      {
        "id": "body",
        "label": "JSON Payload",
        "type": "Text",
        "group": "payload",
        "feel": "optional",
        "condition": {
          "property": "method",
          "oneOf": ["POST", "PUT"]
        },
        "value": "={ orderTotal: orderTotal, region: region }",
        "binding": { "type": "zeebe:input", "name": "body" }
      },
      {
        "id": "retries",
        "label": "Retries",
        "type": "String",
        "group": "payload",
        "value": "3",
        "binding": { "type": "zeebe:taskDefinition", "property": "retries" }
      }
    ]
  },
  {
    "id": "com.example.templates.SendEmail",
    "name": "Send Email Notification",
    "description": "Sends a transactional customer or operator notification.",
    "version": 1,
    "appliesTo": ["bpmn:Task", "bpmn:SendTask"],
    "elementType": { "value": "bpmn:SendTask" },
    "properties": [
      {
        "type": "Hidden",
        "value": "send-email",
        "binding": { "type": "zeebe:taskDefinition:type" }
      },
      {
        "id": "to",
        "label": "Recipient",
        "type": "String",
        "feel": "optional",
        "value": "=\"ops@example.com\"",
        "constraints": { "notEmpty": true },
        "binding": { "type": "zeebe:input", "name": "to" }
      },
      {
        "id": "subject",
        "label": "Subject",
        "type": "String",
        "feel": "optional",
        "value": "\"Order Notification\"",
        "binding": { "type": "zeebe:input", "name": "subject" }
      }
    ]
  },
  {
    "id": "com.example.templates.ManagerApproval",
    "name": "Manager Approval Task",
    "description": "Human review task with assignee, FEEL due date, and escalation flag.",
    "version": 1,
    "appliesTo": ["bpmn:UserTask"],
    "properties": [
      {
        "id": "assignee",
        "label": "Approver",
        "type": "String",
        "feel": "optional",
        "value": "=\"finance-lead\"",
        "binding": { "type": "zeebe:assignmentDefinition", "property": "assignee" }
      },
      {
        "id": "escalate",
        "label": "Enable Escalation",
        "type": "Boolean",
        "value": false,
        "binding": { "type": "property", "name": "zeebe:escalationEnabled" }
      },
      {
        "id": "escalationGroup",
        "label": "Escalation Group",
        "type": "String",
        "value": "vp-finance",
        "condition": { "property": "escalate", "equals": true },
        "binding": { "type": "property", "name": "zeebe:escalationGroup" }
      }
    ]
  }
]
''';

const String _orderFulfillmentXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:color="http://www.omg.org/spec/BPMN/non-normative/color/1.0"
  id="Defs_Order" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_Order">
    <bpmn:participant id="Pool_Seller" name="Order Processing" processRef="Proc_Seller" />
    <bpmn:participant id="Pool_Customer" name="Customer Portal" />
    <bpmn:messageFlow id="Msg_Confirm" name="Confirmation" sourceRef="Task_Ship" targetRef="Pool_Customer" />
  </bpmn:collaboration>
  <bpmn:process id="Proc_Seller" isExecutable="true">
    <bpmn:laneSet id="LS_1">
      <bpmn:lane id="Lane_Sales" name="Sales">
        <bpmn:flowNodeRef>Start_Order</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>Task_Verify</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>GW_Stock</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>End_Rejected</bpmn:flowNodeRef>
      </bpmn:lane>
      <bpmn:lane id="Lane_Warehouse" name="Warehouse">
        <bpmn:flowNodeRef>Task_Ship</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>Boundary_SLA</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>End_Shipped</bpmn:flowNodeRef>
        <bpmn:flowNodeRef>End_SLA</bpmn:flowNodeRef>
      </bpmn:lane>
    </bpmn:laneSet>
    <bpmn:startEvent id="Start_Order" name="Order Placed">
      <bpmn:outgoing>Flow_1</bpmn:outgoing>
      <bpmn:messageEventDefinition id="MED_Order" />
    </bpmn:startEvent>
    <bpmn:userTask id="Task_Verify" name="Verify Order">
      <bpmn:incoming>Flow_1</bpmn:incoming>
      <bpmn:outgoing>Flow_2</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:exclusiveGateway id="GW_Stock" name="In Stock?" default="Flow_No">
      <bpmn:incoming>Flow_2</bpmn:incoming>
      <bpmn:outgoing>Flow_Yes</bpmn:outgoing>
      <bpmn:outgoing>Flow_No</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:serviceTask id="Task_Ship" name="Dispatch Shipment">
      <bpmn:incoming>Flow_Yes</bpmn:incoming>
      <bpmn:outgoing>Flow_3</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:boundaryEvent id="Boundary_SLA" cancelActivity="false" attachedToRef="Task_Ship">
      <bpmn:outgoing>Flow_SLA</bpmn:outgoing>
      <bpmn:timerEventDefinition id="TED_SLA" />
    </bpmn:boundaryEvent>
    <bpmn:endEvent id="End_Rejected" name="Cancelled">
      <bpmn:incoming>Flow_No</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:endEvent id="End_Shipped" name="Shipped">
      <bpmn:incoming>Flow_3</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:endEvent id="End_SLA" name="Escalate">
      <bpmn:incoming>Flow_SLA</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="Flow_1" sourceRef="Start_Order" targetRef="Task_Verify" />
    <bpmn:sequenceFlow id="Flow_2" sourceRef="Task_Verify" targetRef="GW_Stock" />
    <bpmn:sequenceFlow id="Flow_Yes" name="Yes" sourceRef="GW_Stock" targetRef="Task_Ship" />
    <bpmn:sequenceFlow id="Flow_No" name="No" sourceRef="GW_Stock" targetRef="End_Rejected" />
    <bpmn:sequenceFlow id="Flow_3" sourceRef="Task_Ship" targetRef="End_Shipped" />
    <bpmn:sequenceFlow id="Flow_SLA" sourceRef="Boundary_SLA" targetRef="End_SLA" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_Order">
    <bpmndi:BPMNPlane id="Plane_Order" bpmnElement="Collab_Order">
      <bpmndi:BPMNShape id="Pool_Seller_di" bpmnElement="Pool_Seller" isHorizontal="true">
        <dc:Bounds x="40" y="40" width="760" height="310" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Lane_Sales_di" bpmnElement="Lane_Sales" isHorizontal="true">
        <dc:Bounds x="70" y="40" width="730" height="150" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Lane_Warehouse_di" bpmnElement="Lane_Warehouse" isHorizontal="true">
        <dc:Bounds x="70" y="190" width="730" height="160" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Pool_Customer_di" bpmnElement="Pool_Customer" isHorizontal="true">
        <dc:Bounds x="40" y="385" width="760" height="60" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Start_Order_di" bpmnElement="Start_Order">
        <dc:Bounds x="120" y="96" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="106" y="138" width="64" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Verify_di" bpmnElement="Task_Verify" color:background-color="#dbeafe" color:border-color="#1d4ed8">
        <dc:Bounds x="210" y="74" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="GW_Stock_di" bpmnElement="GW_Stock" isMarkerVisible="true">
        <dc:Bounds x="365" y="89" width="50" height="50" />
        <bpmndi:BPMNLabel><dc:Bounds x="365" y="65" width="50" height="14" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Rejected_di" bpmnElement="End_Rejected">
        <dc:Bounds x="680" y="96" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="673" y="138" width="50" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Ship_di" bpmnElement="Task_Ship" color:background-color="#dcfce7" color:border-color="#15803d">
        <dc:Bounds x="340" y="220" width="100" height="80" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Boundary_SLA_di" bpmnElement="Boundary_SLA">
        <dc:Bounds x="402" y="282" width="36" height="36" />
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Shipped_di" bpmnElement="End_Shipped">
        <dc:Bounds x="680" y="242" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="675" y="284" width="46" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_SLA_di" bpmnElement="End_SLA">
        <dc:Bounds x="530" y="282" width="36" height="36" />
        <bpmndi:BPMNLabel><dc:Bounds x="524" y="322" width="48" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Flow_1_di" bpmnElement="Flow_1"><di:waypoint x="156" y="114" /><di:waypoint x="210" y="114" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_2_di" bpmnElement="Flow_2"><di:waypoint x="310" y="114" /><di:waypoint x="365" y="114" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_Yes_di" bpmnElement="Flow_Yes"><di:waypoint x="390" y="139" /><di:waypoint x="390" y="220" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_No_di" bpmnElement="Flow_No"><di:waypoint x="415" y="114" /><di:waypoint x="680" y="114" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_3_di" bpmnElement="Flow_3"><di:waypoint x="440" y="260" /><di:waypoint x="680" y="260" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Flow_SLA_di" bpmnElement="Flow_SLA"><di:waypoint x="438" y="300" /><di:waypoint x="530" y="300" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Msg_Confirm_di" bpmnElement="Msg_Confirm">
        <di:waypoint x="370" y="300" />
        <di:waypoint x="370" y="385" />
        <bpmndi:BPMNLabel><dc:Bounds x="268" y="316" width="84" height="16" /></bpmndi:BPMNLabel>
      </bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _zeebePaymentXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  id="Defs_Zeebe" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_Payment" isExecutable="true">
    <bpmn:startEvent id="Start_Pay" name="Checkout Started">
      <bpmn:outgoing>FP1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:serviceTask id="Svc_Fraud" name="Score Fraud Risk">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="fraud-scoring" retries="3" />
      </bpmn:extensionElements>
      <bpmn:incoming>FP1</bpmn:incoming>
      <bpmn:outgoing>FP2</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:userTask id="Usr_ManualReview" name="Manual Risk Review">
      <bpmn:extensionElements>
        <zeebe:assignmentDefinition assignee="risk-officer" candidateGroups="compliance" />
        <zeebe:formDefinition formId="form_risk_review" />
      </bpmn:extensionElements>
      <bpmn:incoming>FP2</bpmn:incoming>
      <bpmn:outgoing>FP3</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:endEvent id="End_Pay" name="Authorized">
      <bpmn:incoming>FP3</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="FP1" sourceRef="Start_Pay" targetRef="Svc_Fraud" />
    <bpmn:sequenceFlow id="FP2" sourceRef="Svc_Fraud" targetRef="Usr_ManualReview" />
    <bpmn:sequenceFlow id="FP3" sourceRef="Usr_ManualReview" targetRef="End_Pay" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_Zeebe">
    <bpmndi:BPMNPlane id="Plane_Zeebe" bpmnElement="Process_Payment">
      <bpmndi:BPMNShape id="Start_Pay_di" bpmnElement="Start_Pay"><dc:Bounds x="100" y="122" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Svc_Fraud_di" bpmnElement="Svc_Fraud"><dc:Bounds x="200" y="100" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Usr_ManualReview_di" bpmnElement="Usr_ManualReview"><dc:Bounds x="360" y="100" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Pay_di" bpmnElement="End_Pay"><dc:Bounds x="520" y="122" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="FP1_di" bpmnElement="FP1"><di:waypoint x="136" y="140" /><di:waypoint x="200" y="140" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FP2_di" bpmnElement="FP2"><di:waypoint x="300" y="140" /><di:waypoint x="360" y="140" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FP3_di" bpmnElement="FP3"><di:waypoint x="460" y="140" /><di:waypoint x="520" y="140" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _camunda7InvoiceXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:camunda="http://camunda.org/schema/1.0/bpmn"
  id="Defs_Camunda7" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Process_Invoice" isExecutable="true">
    <bpmn:startEvent id="Start_Inv" name="Invoice Arrived">
      <bpmn:outgoing>FI1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:userTask id="Task_ApproveInv" name="Approve Invoice" camunda:assignee="finance_lead" camunda:candidateGroups="accounting">
      <bpmn:incoming>FI1</bpmn:incoming>
      <bpmn:outgoing>FI2</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:serviceTask id="Task_PostErp" name="Post to ERP" camunda:type="external" camunda:topic="erp-posting" camunda:asyncBefore="true">
      <bpmn:incoming>FI2</bpmn:incoming>
      <bpmn:outgoing>FI3</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:endEvent id="End_Inv" name="Paid">
      <bpmn:incoming>FI3</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="FI1" sourceRef="Start_Inv" targetRef="Task_ApproveInv" />
    <bpmn:sequenceFlow id="FI2" sourceRef="Task_ApproveInv" targetRef="Task_PostErp" />
    <bpmn:sequenceFlow id="FI3" sourceRef="Task_PostErp" targetRef="End_Inv" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_C7">
    <bpmndi:BPMNPlane id="Plane_C7" bpmnElement="Process_Invoice">
      <bpmndi:BPMNShape id="Start_Inv_di" bpmnElement="Start_Inv"><dc:Bounds x="100" y="122" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_ApproveInv_di" bpmnElement="Task_ApproveInv"><dc:Bounds x="200" y="100" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_PostErp_di" bpmnElement="Task_PostErp"><dc:Bounds x="360" y="100" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Inv_di" bpmnElement="End_Inv"><dc:Bounds x="520" y="122" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="FI1_di" bpmnElement="FI1"><di:waypoint x="136" y="140" /><di:waypoint x="200" y="140" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FI2_di" bpmnElement="FI2"><di:waypoint x="300" y="140" /><di:waypoint x="360" y="140" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FI3_di" bpmnElement="FI3"><di:waypoint x="460" y="140" /><di:waypoint x="520" y="140" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _incidentEscalationXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_Inc" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Inc" isExecutable="true">
    <bpmn:startEvent id="Start_Inc" name="Alert"><bpmn:outgoing>I1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:subProcess id="Sub_Triage" name="Triage Stage">
      <bpmn:incoming>I1</bpmn:incoming>
      <bpmn:outgoing>I2</bpmn:outgoing>
      <bpmn:startEvent id="Sub_S"><bpmn:outgoing>SI1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:scriptTask id="Sub_Diag" name="Collect Logs"><bpmn:incoming>SI1</bpmn:incoming><bpmn:outgoing>SI2</bpmn:outgoing></bpmn:scriptTask>
      <bpmn:endEvent id="Sub_E"><bpmn:incoming>SI2</bpmn:incoming></bpmn:endEvent>
      <bpmn:sequenceFlow id="SI1" sourceRef="Sub_S" targetRef="Sub_Diag" />
      <bpmn:sequenceFlow id="SI2" sourceRef="Sub_Diag" targetRef="Sub_E" />
    </bpmn:subProcess>
    <bpmn:endEvent id="End_Inc" name="Resolved"><bpmn:incoming>I2</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="I1" sourceRef="Start_Inc" targetRef="Sub_Triage" />
    <bpmn:sequenceFlow id="I2" sourceRef="Sub_Triage" targetRef="End_Inc" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_Inc">
    <bpmndi:BPMNPlane id="Plane_Inc" bpmnElement="Proc_Inc">
      <bpmndi:BPMNShape id="Start_Inc_di" bpmnElement="Start_Inc"><dc:Bounds x="80" y="142" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Sub_Triage_di" bpmnElement="Sub_Triage" isExpanded="true"><dc:Bounds x="180" y="60" width="320" height="200" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Sub_S_di" bpmnElement="Sub_S"><dc:Bounds x="205" y="142" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Sub_Diag_di" bpmnElement="Sub_Diag"><dc:Bounds x="285" y="120" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Sub_E_di" bpmnElement="Sub_E"><dc:Bounds x="430" y="142" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Inc_di" bpmnElement="End_Inc"><dc:Bounds x="560" y="142" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="I1_di" bpmnElement="I1"><di:waypoint x="116" y="160" /><di:waypoint x="180" y="160" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="SI1_di" bpmnElement="SI1"><di:waypoint x="241" y="160" /><di:waypoint x="285" y="160" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="SI2_di" bpmnElement="SI2"><di:waypoint x="385" y="160" /><di:waypoint x="430" y="160" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="I2_di" bpmnElement="I2"><di:waypoint x="500" y="160" /><di:waypoint x="560" y="160" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _autoLayoutSemanticXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  id="Defs_Auto" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Auto" isExecutable="true">
    <bpmn:startEvent id="Start_Auto" name="Trigger"><bpmn:outgoing>FA1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:parallelGateway id="PG_Fork"><bpmn:incoming>FA1</bpmn:incoming><bpmn:outgoing>FA2</bpmn:outgoing><bpmn:outgoing>FA3</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:serviceTask id="Svc_A" name="Provision DB"><bpmn:incoming>FA2</bpmn:incoming><bpmn:outgoing>FA4</bpmn:outgoing></bpmn:serviceTask>
    <bpmn:userTask id="Usr_B" name="Configure DNS"><bpmn:incoming>FA3</bpmn:incoming><bpmn:outgoing>FA5</bpmn:outgoing></bpmn:userTask>
    <bpmn:parallelGateway id="PG_Join"><bpmn:incoming>FA4</bpmn:incoming><bpmn:incoming>FA5</bpmn:incoming><bpmn:outgoing>FA6</bpmn:outgoing></bpmn:parallelGateway>
    <bpmn:endEvent id="End_Auto" name="Live"><bpmn:incoming>FA6</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="FA1" sourceRef="Start_Auto" targetRef="PG_Fork" />
    <bpmn:sequenceFlow id="FA2" sourceRef="PG_Fork" targetRef="Svc_A" />
    <bpmn:sequenceFlow id="FA3" sourceRef="PG_Fork" targetRef="Usr_B" />
    <bpmn:sequenceFlow id="FA4" sourceRef="Svc_A" targetRef="PG_Join" />
    <bpmn:sequenceFlow id="FA5" sourceRef="Usr_B" targetRef="PG_Join" />
    <bpmn:sequenceFlow id="FA6" sourceRef="PG_Join" targetRef="End_Auto" />
  </bpmn:process>
</bpmn:definitions>
''';

const String _collapsedDrilldownXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_Drill" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_Root" name="Order Lifecycle" isExecutable="true">
    <bpmn:startEvent id="Start_Root" name="Order Placed"><bpmn:outgoing>FD1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:subProcess id="Sub_Verify" name="Verify Order">
      <bpmn:incoming>FD1</bpmn:incoming>
      <bpmn:outgoing>FD2</bpmn:outgoing>
      <bpmn:startEvent id="SubV_Start" name="Start Verify"><bpmn:outgoing>SV1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:serviceTask id="SubV_Fraud" name="Fraud Check"><bpmn:incoming>SV1</bpmn:incoming><bpmn:outgoing>SV2</bpmn:outgoing></bpmn:serviceTask>
      <bpmn:userTask id="SubV_Review" name="Manual Review"><bpmn:incoming>SV2</bpmn:incoming><bpmn:outgoing>SV3</bpmn:outgoing></bpmn:userTask>
      <bpmn:endEvent id="SubV_End" name="Verified"><bpmn:incoming>SV3</bpmn:incoming></bpmn:endEvent>
      <bpmn:sequenceFlow id="SV1" sourceRef="SubV_Start" targetRef="SubV_Fraud" />
      <bpmn:sequenceFlow id="SV2" sourceRef="SubV_Fraud" targetRef="SubV_Review" />
      <bpmn:sequenceFlow id="SV3" sourceRef="SubV_Review" targetRef="SubV_End" />
    </bpmn:subProcess>
    <bpmn:task id="Task_Ship" name="Ship Package"><bpmn:incoming>FD2</bpmn:incoming><bpmn:outgoing>FD3</bpmn:outgoing></bpmn:task>
    <bpmn:endEvent id="End_Root" name="Completed"><bpmn:incoming>FD3</bpmn:incoming></bpmn:endEvent>
    <bpmn:sequenceFlow id="FD1" sourceRef="Start_Root" targetRef="Sub_Verify" />
    <bpmn:sequenceFlow id="FD2" sourceRef="Sub_Verify" targetRef="Task_Ship" />
    <bpmn:sequenceFlow id="FD3" sourceRef="Task_Ship" targetRef="End_Root" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_Root">
    <bpmndi:BPMNPlane id="Plane_Root" bpmnElement="Proc_Root">
      <bpmndi:BPMNShape id="Start_Root_di" bpmnElement="Start_Root"><dc:Bounds x="90" y="132" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Sub_Verify_di" bpmnElement="Sub_Verify" isExpanded="false"><dc:Bounds x="190" y="110" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Ship_di" bpmnElement="Task_Ship"><dc:Bounds x="350" y="110" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_Root_di" bpmnElement="End_Root"><dc:Bounds x="510" y="132" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="FD1_di" bpmnElement="FD1"><di:waypoint x="126" y="150" /><di:waypoint x="190" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FD2_di" bpmnElement="FD2"><di:waypoint x="290" y="150" /><di:waypoint x="350" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FD3_di" bpmnElement="FD3"><di:waypoint x="450" y="150" /><di:waypoint x="510" y="150" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
  <bpmndi:BPMNDiagram id="Diag_Sub_Verify">
    <bpmndi:BPMNPlane id="Plane_Sub_Verify" bpmnElement="Sub_Verify">
      <bpmndi:BPMNShape id="SubV_Start_di" bpmnElement="SubV_Start"><dc:Bounds x="90" y="132" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubV_Fraud_di" bpmnElement="SubV_Fraud"><dc:Bounds x="190" y="110" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubV_Review_di" bpmnElement="SubV_Review"><dc:Bounds x="350" y="110" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubV_End_di" bpmnElement="SubV_End"><dc:Bounds x="510" y="132" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="SV1_di" bpmnElement="SV1"><di:waypoint x="126" y="150" /><di:waypoint x="190" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="SV2_di" bpmnElement="SV2"><di:waypoint x="290" y="150" /><di:waypoint x="350" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="SV3_di" bpmnElement="SV3"><di:waypoint x="450" y="150" /><di:waypoint x="510" y="150" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _transactionCompensationXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_Tx" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:dataStore id="DS_Booking" name="Booking Ledger" />
  <bpmn:category id="Cat_Tx">
    <bpmn:categoryValue id="CatVal_Tx" value="Saga Boundary" />
  </bpmn:category>
  <bpmn:process id="Proc_Tx" isExecutable="true">
    <bpmn:startEvent id="Start_Tx" name="Request Booking"><bpmn:outgoing>FT1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:transaction id="Tx_Booking" name="Reserve Trip">
      <bpmn:incoming>FT1</bpmn:incoming>
      <bpmn:outgoing>FT2</bpmn:outgoing>
      <bpmn:startEvent id="Tx_Start"><bpmn:outgoing>TX1</bpmn:outgoing></bpmn:startEvent>
      <bpmn:serviceTask id="Tx_Flight" name="Book Flight">
        <bpmn:incoming>TX1</bpmn:incoming>
        <bpmn:outgoing>TX2</bpmn:outgoing>
        <bpmn:dataOutputAssociation id="DOA_Flight"><bpmn:targetRef>Ref_Ledger</bpmn:targetRef></bpmn:dataOutputAssociation>
      </bpmn:serviceTask>
      <bpmn:task id="Tx_CompFlight" name="Cancel Flight" isForCompensation="true" />
      <bpmn:boundaryEvent id="Bnd_Comp" attachedToRef="Tx_Flight">
        <bpmn:compensateEventDefinition id="CompDef_1" />
      </bpmn:boundaryEvent>
      <bpmn:endEvent id="Tx_End"><bpmn:incoming>TX2</bpmn:incoming></bpmn:endEvent>
      <bpmn:subProcess id="EvtSub_Audit" name="Audit Handler" triggeredByEvent="true">
        <bpmn:startEvent id="EvtSub_S" isInterrupting="false"><bpmn:outgoing>ES1</bpmn:outgoing><bpmn:signalEventDefinition id="SigDef_1" /></bpmn:startEvent>
        <bpmn:task id="EvtSub_T" name="Log Audit"><bpmn:incoming>ES1</bpmn:incoming><bpmn:outgoing>ES2</bpmn:outgoing></bpmn:task>
        <bpmn:endEvent id="EvtSub_E"><bpmn:incoming>ES2</bpmn:incoming></bpmn:endEvent>
        <bpmn:sequenceFlow id="ES1" sourceRef="EvtSub_S" targetRef="EvtSub_T" />
        <bpmn:sequenceFlow id="ES2" sourceRef="EvtSub_T" targetRef="EvtSub_E" />
      </bpmn:subProcess>
      <bpmn:association id="Assoc_Comp" associationDirection="One" sourceRef="Bnd_Comp" targetRef="Tx_CompFlight" />
      <bpmn:sequenceFlow id="TX1" sourceRef="Tx_Start" targetRef="Tx_Flight" />
      <bpmn:sequenceFlow id="TX2" sourceRef="Tx_Flight" targetRef="Tx_End" />
    </bpmn:transaction>
    <bpmn:boundaryEvent id="Bnd_Cancel" name="Cancelled" attachedToRef="Tx_Booking">
      <bpmn:outgoing>FT3</bpmn:outgoing>
      <bpmn:cancelEventDefinition id="CancelDef_1" />
    </bpmn:boundaryEvent>
    <bpmn:dataStoreReference id="Ref_Ledger" name="Ledger" dataStoreRef="DS_Booking" />
    <bpmn:endEvent id="End_TxOk" name="Confirmed"><bpmn:incoming>FT2</bpmn:incoming></bpmn:endEvent>
    <bpmn:endEvent id="End_TxCancel" name="Aborted"><bpmn:incoming>FT3</bpmn:incoming></bpmn:endEvent>
    <bpmn:group id="Group_Tx" categoryValueRef="CatVal_Tx" />
    <bpmn:sequenceFlow id="FT1" sourceRef="Start_Tx" targetRef="Tx_Booking" />
    <bpmn:sequenceFlow id="FT2" sourceRef="Tx_Booking" targetRef="End_TxOk" />
    <bpmn:sequenceFlow id="FT3" sourceRef="Bnd_Cancel" targetRef="End_TxCancel" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_Tx">
    <bpmndi:BPMNPlane id="Plane_Tx" bpmnElement="Proc_Tx">
      <bpmndi:BPMNShape id="Group_Tx_di" bpmnElement="Group_Tx"><dc:Bounds x="130" y="30" width="470" height="390" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Start_Tx_di" bpmnElement="Start_Tx"><dc:Bounds x="60" y="132" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Tx_Booking_di" bpmnElement="Tx_Booking" isExpanded="true"><dc:Bounds x="150" y="55" width="420" height="335" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Tx_Start_di" bpmnElement="Tx_Start"><dc:Bounds x="175" y="112" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Tx_Flight_di" bpmnElement="Tx_Flight"><dc:Bounds x="255" y="90" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Bnd_Comp_di" bpmnElement="Bnd_Comp"><dc:Bounds x="287" y="152" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Tx_CompFlight_di" bpmnElement="Tx_CompFlight"><dc:Bounds x="395" y="190" width="100" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Tx_End_di" bpmnElement="Tx_End"><dc:Bounds x="495" y="112" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EvtSub_Audit_di" bpmnElement="EvtSub_Audit" isExpanded="true"><dc:Bounds x="175" y="255" width="320" height="115" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EvtSub_S_di" bpmnElement="EvtSub_S"><dc:Bounds x="195" y="295" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EvtSub_T_di" bpmnElement="EvtSub_T"><dc:Bounds x="265" y="275" width="100" height="75" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="EvtSub_E_di" bpmnElement="EvtSub_E"><dc:Bounds x="405" y="295" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Bnd_Cancel_di" bpmnElement="Bnd_Cancel"><dc:Bounds x="452" y="372" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Ref_Ledger_di" bpmnElement="Ref_Ledger"><dc:Bounds x="635" y="40" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_TxOk_di" bpmnElement="End_TxOk"><dc:Bounds x="642" y="132" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_TxCancel_di" bpmnElement="End_TxCancel"><dc:Bounds x="642" y="372" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="FT1_di" bpmnElement="FT1"><di:waypoint x="96" y="150" /><di:waypoint x="150" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FT2_di" bpmnElement="FT2"><di:waypoint x="570" y="150" /><di:waypoint x="642" y="150" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="FT3_di" bpmnElement="FT3"><di:waypoint x="488" y="390" /><di:waypoint x="642" y="390" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="TX1_di" bpmnElement="TX1"><di:waypoint x="211" y="130" /><di:waypoint x="255" y="130" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="TX2_di" bpmnElement="TX2"><di:waypoint x="355" y="130" /><di:waypoint x="495" y="130" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Assoc_Comp_di" bpmnElement="Assoc_Comp"><di:waypoint x="305" y="188" /><di:waypoint x="305" y="230" /><di:waypoint x="395" y="230" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ES1_di" bpmnElement="ES1"><di:waypoint x="231" y="313" /><di:waypoint x="265" y="313" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ES2_di" bpmnElement="ES2"><di:waypoint x="365" y="313" /><di:waypoint x="405" y="313" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="DOA_Flight_di" bpmnElement="DOA_Flight"><di:waypoint x="355" y="110" /><di:waypoint x="635" y="65" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _zeebeFeelTemplateXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  xmlns:zeebe="http://camunda.org/schema/zeebe/1.0"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  id="Defs_ZeebeFeel" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:process id="Proc_ZeebeFeel" name="Order Evaluation" isExecutable="true">
    <bpmn:startEvent id="Start_ZF" name="Order Submitted">
      <bpmn:outgoing>ZF_1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:serviceTask id="Task_Connector" name="Score Order API" zeebe:modelerTemplate="io.camunda.connectors.HttpJson.v2" zeebe:modelerTemplateVersion="2">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="io.camunda:http-json:1" retries="3" />
        <zeebe:ioMapping>
          <zeebe:input source="POST" target="method" />
          <zeebe:input source="=&quot;https://api.example.com/v1/orders&quot;" target="url" />
          <zeebe:input source="={ orderTotal: orderTotal, region: region }" target="body" />
        </zeebe:ioMapping>
      </bpmn:extensionElements>
      <bpmn:incoming>ZF_1</bpmn:incoming>
      <bpmn:outgoing>ZF_2</bpmn:outgoing>
    </bpmn:serviceTask>
    <bpmn:exclusiveGateway id="GW_Amount" name="High Value?" default="ZF_Low">
      <bpmn:incoming>ZF_2</bpmn:incoming>
      <bpmn:outgoing>ZF_High</bpmn:outgoing>
      <bpmn:outgoing>ZF_Low</bpmn:outgoing>
    </bpmn:exclusiveGateway>
    <bpmn:userTask id="Task_Manager" name="Manager Approval">
      <bpmn:extensionElements>
        <zeebe:assignmentDefinition assignee="=&quot;finance-lead&quot;" />
      </bpmn:extensionElements>
      <bpmn:incoming>ZF_High</bpmn:incoming>
      <bpmn:outgoing>ZF_3</bpmn:outgoing>
    </bpmn:userTask>
    <bpmn:sendTask id="Task_Notify" name="Auto-Approve Notice">
      <bpmn:extensionElements>
        <zeebe:taskDefinition type="send-email" />
      </bpmn:extensionElements>
      <bpmn:incoming>ZF_Low</bpmn:incoming>
      <bpmn:outgoing>ZF_4</bpmn:outgoing>
    </bpmn:sendTask>
    <bpmn:endEvent id="End_ZF" name="Completed">
      <bpmn:incoming>ZF_3</bpmn:incoming>
      <bpmn:incoming>ZF_4</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="ZF_1" sourceRef="Start_ZF" targetRef="Task_Connector" />
    <bpmn:sequenceFlow id="ZF_2" sourceRef="Task_Connector" targetRef="GW_Amount" />
    <bpmn:sequenceFlow id="ZF_High" name="Total > 500" sourceRef="GW_Amount" targetRef="Task_Manager">
      <bpmn:conditionExpression xsi:type="bpmn:tFormalExpression">= orderTotal &gt; 500 and region = "APAC"</bpmn:conditionExpression>
    </bpmn:sequenceFlow>
    <bpmn:sequenceFlow id="ZF_Low" name="Standard" sourceRef="GW_Amount" targetRef="Task_Notify" />
    <bpmn:sequenceFlow id="ZF_3" sourceRef="Task_Manager" targetRef="End_ZF" />
    <bpmn:sequenceFlow id="ZF_4" sourceRef="Task_Notify" targetRef="End_ZF" />
  </bpmn:process>
  <bpmndi:BPMNDiagram id="Diag_ZF">
    <bpmndi:BPMNPlane id="Plane_ZF" bpmnElement="Proc_ZeebeFeel">
      <bpmndi:BPMNShape id="Start_ZF_di" bpmnElement="Start_ZF"><dc:Bounds x="80" y="162" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Connector_di" bpmnElement="Task_Connector"><dc:Bounds x="170" y="140" width="110" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="GW_Amount_di" bpmnElement="GW_Amount"><dc:Bounds x="335" y="155" width="50" height="50" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Manager_di" bpmnElement="Task_Manager"><dc:Bounds x="450" y="70" width="110" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Task_Notify_di" bpmnElement="Task_Notify"><dc:Bounds x="450" y="220" width="110" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="End_ZF_di" bpmnElement="End_ZF"><dc:Bounds x="620" y="162" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="ZF_1_di" bpmnElement="ZF_1"><di:waypoint x="116" y="180" /><di:waypoint x="170" y="180" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ZF_2_di" bpmnElement="ZF_2"><di:waypoint x="280" y="180" /><di:waypoint x="335" y="180" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ZF_High_di" bpmnElement="ZF_High"><di:waypoint x="360" y="155" /><di:waypoint x="360" y="110" /><di:waypoint x="450" y="110" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ZF_Low_di" bpmnElement="ZF_Low"><di:waypoint x="360" y="205" /><di:waypoint x="360" y="260" /><di:waypoint x="450" y="260" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ZF_3_di" bpmnElement="ZF_3"><di:waypoint x="560" y="110" /><di:waypoint x="638" y="110" /><di:waypoint x="638" y="162" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="ZF_4_di" bpmnElement="ZF_4"><di:waypoint x="560" y="260" /><di:waypoint x="638" y="260" /><di:waypoint x="638" y="198" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _choreographyOrderXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_ChorDemo" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:choreography id="Chor_Demo">
    <bpmn:participant id="P_Buyer" name="Buyer" />
    <bpmn:participant id="P_Seller" name="Seller" />
    <bpmn:participant id="P_Carrier" name="Carrier" />
    <bpmn:startEvent id="Chor_Start" name="Request Quote">
      <bpmn:outgoing>CF_1</bpmn:outgoing>
    </bpmn:startEvent>
    <bpmn:choreographyTask id="Chor_Quote" name="Negotiate Terms" initiatingParticipantRef="P_Buyer">
      <bpmn:incoming>CF_1</bpmn:incoming>
      <bpmn:outgoing>CF_2</bpmn:outgoing>
      <bpmn:participantRef>P_Buyer</bpmn:participantRef>
      <bpmn:participantRef>P_Seller</bpmn:participantRef>
    </bpmn:choreographyTask>
    <bpmn:subChoreography id="Chor_Ship" name="Arrange Delivery" initiatingParticipantRef="P_Seller">
      <bpmn:incoming>CF_2</bpmn:incoming>
      <bpmn:outgoing>CF_3</bpmn:outgoing>
      <bpmn:participantRef>P_Seller</bpmn:participantRef>
      <bpmn:participantRef>P_Carrier</bpmn:participantRef>
    </bpmn:subChoreography>
    <bpmn:endEvent id="Chor_End" name="Delivered">
      <bpmn:incoming>CF_3</bpmn:incoming>
    </bpmn:endEvent>
    <bpmn:sequenceFlow id="CF_1" sourceRef="Chor_Start" targetRef="Chor_Quote" />
    <bpmn:sequenceFlow id="CF_2" sourceRef="Chor_Quote" targetRef="Chor_Ship" />
    <bpmn:sequenceFlow id="CF_3" sourceRef="Chor_Ship" targetRef="Chor_End" />
  </bpmn:choreography>
  <bpmndi:BPMNDiagram id="Diag_ChorDemo">
    <bpmndi:BPMNPlane id="Plane_ChorDemo" bpmnElement="Chor_Demo">
      <bpmndi:BPMNShape id="Chor_Start_di" bpmnElement="Chor_Start"><dc:Bounds x="80" y="182" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_Quote_di" bpmnElement="Chor_Quote"><dc:Bounds x="170" y="130" width="160" height="140" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_Quote_B1" bpmnElement="P_Buyer" isMessageVisible="true" participantBandKind="top_initiating" choreographyActivityShape="Chor_Quote_di"><dc:Bounds x="170" y="130" width="160" height="20" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_Quote_B2" bpmnElement="P_Seller" isMessageVisible="false" participantBandKind="bottom_non_initiating" choreographyActivityShape="Chor_Quote_di"><dc:Bounds x="170" y="250" width="160" height="20" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_Ship_di" bpmnElement="Chor_Ship" isExpanded="false"><dc:Bounds x="390" y="130" width="160" height="140" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_Ship_B1" bpmnElement="P_Seller" isMessageVisible="true" participantBandKind="top_initiating" choreographyActivityShape="Chor_Ship_di"><dc:Bounds x="390" y="130" width="160" height="20" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_Ship_B2" bpmnElement="P_Carrier" isMessageVisible="false" participantBandKind="bottom_non_initiating" choreographyActivityShape="Chor_Ship_di"><dc:Bounds x="390" y="250" width="160" height="20" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Chor_End_di" bpmnElement="Chor_End"><dc:Bounds x="610" y="182" width="36" height="36" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="CF_1_di" bpmnElement="CF_1"><di:waypoint x="116" y="200" /><di:waypoint x="170" y="200" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="CF_2_di" bpmnElement="CF_2"><di:waypoint x="330" y="200" /><di:waypoint x="390" y="200" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="CF_3_di" bpmnElement="CF_3"><di:waypoint x="550" y="200" /><di:waypoint x="610" y="200" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';

const String _conversationArchXml = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL"
  xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI"
  xmlns:dc="http://www.omg.org/spec/DD/20100524/DC"
  xmlns:di="http://www.omg.org/spec/DD/20100524/DI"
  id="Defs_ConvDemo" targetNamespace="http://bpmn.io/schema/bpmn">
  <bpmn:collaboration id="Collab_ConvDemo">
    <bpmn:participant id="Part_Portal" name="Customer Portal" />
    <bpmn:participant id="Part_Erp" name="ERP Backend" />
    <bpmn:participant id="Part_Pay" name="Payment Gateway" />
    <bpmn:conversation id="Conv_Order" name="Order Placement" />
    <bpmn:subConversation id="SubConv_Settle" name="Settlement Flow" />
    <bpmn:conversationLink id="Link_1" sourceRef="Part_Portal" targetRef="Conv_Order" />
    <bpmn:conversationLink id="Link_2" sourceRef="Conv_Order" targetRef="Part_Erp" />
    <bpmn:conversationLink id="Link_3" sourceRef="Part_Erp" targetRef="SubConv_Settle" />
    <bpmn:conversationLink id="Link_4" sourceRef="SubConv_Settle" targetRef="Part_Pay" />
  </bpmn:collaboration>
  <bpmndi:BPMNDiagram id="Diag_ConvDemo">
    <bpmndi:BPMNPlane id="Plane_ConvDemo" bpmnElement="Collab_ConvDemo">
      <bpmndi:BPMNShape id="Part_Portal_di" bpmnElement="Part_Portal" isHorizontal="true"><dc:Bounds x="80" y="60" width="460" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Part_Erp_di" bpmnElement="Part_Erp" isHorizontal="true"><dc:Bounds x="80" y="340" width="220" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Part_Pay_di" bpmnElement="Part_Pay" isHorizontal="true"><dc:Bounds x="340" y="340" width="220" height="80" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="Conv_Order_di" bpmnElement="Conv_Order"><dc:Bounds x="160" y="210" width="48" height="42" /></bpmndi:BPMNShape>
      <bpmndi:BPMNShape id="SubConv_Settle_di" bpmnElement="SubConv_Settle"><dc:Bounds x="390" y="210" width="48" height="42" /></bpmndi:BPMNShape>
      <bpmndi:BPMNEdge id="Link_1_di" bpmnElement="Link_1"><di:waypoint x="184" y="140" /><di:waypoint x="184" y="210" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Link_2_di" bpmnElement="Link_2"><di:waypoint x="184" y="252" /><di:waypoint x="184" y="340" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Link_3_di" bpmnElement="Link_3"><di:waypoint x="280" y="340" /><di:waypoint x="402" y="252" /></bpmndi:BPMNEdge>
      <bpmndi:BPMNEdge id="Link_4_di" bpmnElement="Link_4"><di:waypoint x="426" y="252" /><di:waypoint x="426" y="340" /></bpmndi:BPMNEdge>
    </bpmndi:BPMNPlane>
  </bpmndi:BPMNDiagram>
</bpmn:definitions>
''';
