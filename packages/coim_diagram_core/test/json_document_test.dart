import 'package:coim_diagram_core/cmmn.dart';
import 'package:coim_diagram_core/dmn.dart';
import 'package:coim_diagram_core/erd.dart';
import 'package:coim_diagram_core/flowchart.dart';
import 'package:coim_diagram_core/mindmap.dart';
import 'package:coim_diagram_core/uml.dart';
import 'package:coim_diagram_core/workflow.dart';
import 'package:test/test.dart';

void main() {
  // One document per domain: format, encoded text, and the domain's decoder.
  final cases = <(String, String, Object Function(String))>[
    (
      'coim-cmmn/1.0',
      const CmmnJsonCodec().encode(CmmnDefinitions(id: 'c', name: 'C')),
      const CmmnJsonCodec().decode,
    ),
    (
      'coim-dmn/1.0',
      const DmnJsonCodec().encode(DmnDefinitions(id: 'd', name: 'D')),
      const DmnJsonCodec().decode,
    ),
    (
      'coim-erd/1.0',
      const ErdJsonCodec().encode(ErdSchemaDocument(id: 'e', name: 'E')),
      const ErdJsonCodec().decode,
    ),
    (
      'coim-flowchart/1.0',
      const FlowchartJsonCodec().encode(FlowchartDocument(id: 'f', name: 'F')),
      const FlowchartJsonCodec().decode,
    ),
    (
      'coim-mindmap/1.0',
      const MindMapJsonCodec().encode(
        MindMapDocument(id: 'm', root: MindMapTopic(id: 'root', title: 'M')),
      ),
      const MindMapJsonCodec().decode,
    ),
    (
      'coim-uml/1.0',
      const UmlJsonCodec().encode(UmlModel(id: 'u', name: 'U')),
      const UmlJsonCodec().decode,
    ),
    (
      'coim-workflow/1.0',
      const WorkflowJsonCodec().encode(WorkflowDocument(id: 'w', name: 'W')),
      const WorkflowJsonCodec().decode,
    ),
  ];

  for (final (format, encoded, decode) in cases) {
    test('$format documents carry and require their format', () {
      expect(encoded, startsWith('{\n  "format": "$format",'));
      decode(encoded);
      for (final other in <String>['', 'coim-other/1.0', '${format}0']) {
        expect(
          () => decode(encoded.replaceFirst(format, other)),
          throwsFormatException,
        );
      }
      expect(() => decode('{}'), throwsFormatException);
      expect(() => decode('[]'), throwsFormatException);
    });
  }
}
