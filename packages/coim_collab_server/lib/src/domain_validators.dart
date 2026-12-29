import 'package:coim_diagram_core/bpmn_collab.dart';
import 'package:coim_diagram_core/cmmn_collab.dart';
import 'package:coim_diagram_core/dmn_collab.dart';
import 'package:coim_diagram_core/erd_collab.dart';
import 'package:coim_diagram_core/flowchart_collab.dart';
import 'package:coim_diagram_core/mindmap_collab.dart';
import 'package:coim_diagram_core/uml_collab.dart';
import 'package:coim_diagram_core/workflow_collab.dart';

/// Validators for every built-in diagram domain, keyed by domain name.
const Map<String, CollabDomainValidator> builtInDomainValidators =
    <String, CollabDomainValidator>{
      'bpmn': BpmnCollabValidator(),
      'cmmn': CmmnCollabValidator(),
      'dmn': DmnCollabValidator(),
      'erd': ErdCollabValidator(),
      'flowchart': FlowchartCollabValidator(),
      'mindmap': MindMapCollabValidator(),
      'uml': UmlCollabValidator(),
      'workflow': WorkflowCollabValidator(),
    };
