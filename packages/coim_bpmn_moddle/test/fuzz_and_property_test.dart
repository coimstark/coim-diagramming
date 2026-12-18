import 'dart:math';

import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:test/test.dart';

void main() {
  group('XML Fuzzing & Security Guards', () {
    test('handles 120 mutated/malformed XML inputs gracefully via structured exceptions', () {
      final moddle = BpmnModdle();
      final rng = Random(42);
      const validSeed = '''
<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1" isExecutable="true">
    <bpmn:startEvent id="S1"><bpmn:outgoing>F1</bpmn:outgoing></bpmn:startEvent>
    <bpmn:task id="T1" name="Task &amp; Work" custom="ok"><bpmn:incoming>F1</bpmn:incoming></bpmn:task>
    <bpmn:sequenceFlow id="F1" sourceRef="S1" targetRef="T1" />
  </bpmn:process>
</bpmn:definitions>
''';

      final weirdSamples = <String>[
        '',
        '   ',
        '<',
        '<bpmn:definitions>',
        '<!DOCTYPE foo [<!ENTITY lol "lol">]><bpmn:definitions id="x"/>',
        '<notBpmn/>',
        '<bpmn:definitions xmlns:bpmn="http://example.com"><bpmn:unknownEl a="1"/></bpmn:definitions>',
      ];

      for (final sample in weirdSamples) {
        expect(
          () => moddle.fromXmlSync(sample, lax: false),
          throwsA(
            anyOf(
              isA<BpmnXmlParseException>(),
              isA<BpmnXmlSecurityException>(),
            ),
          ),
        );
      }

      var rejectedCount = 0;
      var parsedWithSafety = 0;
      for (var i = 0; i < 120; i++) {
        final buf = StringBuffer(validSeed);
        final mode = i % 4;
        String mutated;
        if (mode == 0) {
          // Truncate at random point
          final cut = 1 + rng.nextInt(validSeed.length - 1);
          mutated = validSeed.substring(0, cut);
        } else if (mode == 1) {
          // Corrupt random characters / tag brackets / quotes
          final chars = buf.toString().split('');
          final mutations = 1 + rng.nextInt(8);
          const fuzzTokens = <String>[
            '<',
            '>',
            '"',
            '&',
            '/',
            '=',
            '\x00',
            ':',
          ];
          for (var m = 0; m < mutations; m++) {
            final idx = rng.nextInt(chars.length);
            chars[idx] = fuzzTokens[rng.nextInt(fuzzTokens.length)];
          }
          mutated = chars.join();
        } else if (mode == 2) {
          // Inject deeply nested unknown elements (must remain valid & round-trip)
          final depth = 5 + rng.nextInt(25);
          final nested = StringBuffer();
          for (var d = 0; d < depth; d++) {
            nested.write('<ext:node$d xmlns:ext="http://fuzz.test/ext" k="v">');
          }
          for (var d = depth - 1; d >= 0; d--) {
            nested.write('</ext:node$d>');
          }
          mutated = validSeed.replaceFirst(
            '</bpmn:process>',
            '<bpmn:task id="T_Fuzz_$i"><bpmn:extensionElements>${nested.toString()}</bpmn:extensionElements></bpmn:task></bpmn:process>',
          );
        } else {
          // Broken IDREF must parse in lax mode with UNRESOLVED_REFERENCE warning
          mutated = validSeed.replaceFirst(
            'sourceRef="S1"',
            'sourceRef="NON_EXISTENT_${rng.nextInt(999)}"',
          );
        }

        if (mode == 0) {
          expect(
            () => moddle.fromXmlSync(mutated),
            throwsA(
              anyOf(
                isA<BpmnXmlParseException>(),
                isA<BpmnXmlSecurityException>(),
              ),
            ),
          );
          rejectedCount++;
        } else if (mode == 2) {
          final res = moddle.fromXmlSync(mutated, lax: false);
          expect(res.elementsById.containsKey('T_Fuzz_$i'), isTrue);
          final roundTripped = moddle.toXmlSync(res.rootElement).xml;
          expect(
            moddle
                .fromXmlSync(roundTripped, lax: false)
                .elementsById
                .containsKey('T_Fuzz_$i'),
            isTrue,
          );
          parsedWithSafety++;
        } else if (mode == 3) {
          final res = moddle.fromXmlSync(mutated, lax: true);
          expect(
            res.warnings.any((w) => w.code == 'UNRESOLVED_REFERENCE'),
            isTrue,
          );
          final roundTripped = moddle.toXmlSync(res.rootElement).xml;
          expect(roundTripped, isNotEmpty);
          parsedWithSafety++;
        } else {
          try {
            final res = moddle.fromXmlSync(mutated);
            expect(res.rootElement, isA<BpmnDefinitions>());
            parsedWithSafety++;
          } on BpmnXmlParseException catch (_) {
            rejectedCount++;
          } on BpmnXmlSecurityException catch (_) {
            rejectedCount++;
          }
        }
      }
      expect(rejectedCount + parsedWithSafety, 120);
      expect(rejectedCount, greaterThan(0));
      expect(parsedWithSafety, greaterThan(0));
    });

    test(
      'property-based random BPMN models round-trip cleanly through XML',
      () {
        final moddle = BpmnModdle.withZeebe();
        final rng = Random(2026);
        const nodeTypes = <String>[
          'bpmn:Task',
          'bpmn:UserTask',
          'bpmn:ServiceTask',
          'bpmn:ExclusiveGateway',
          'bpmn:ParallelGateway',
        ];

        for (var trial = 0; trial < 20; trial++) {
          final nodeCount = 5 + rng.nextInt(20);
          final defs = moddle.create<BpmnDefinitions>(
            'bpmn:Definitions',
            <String, Object?>{
              'id': 'Defs_$trial',
              'targetNamespace': 'http://bpmn.io/schema/bpmn',
            },
          );
          defs.extensionAttrs['xmlns:custom'] = 'http://example.com/custom';
          final proc = moddle.create<BpmnProcess>(
            'bpmn:Process',
            <String, Object?>{'id': 'Proc_$trial', 'isExecutable': true},
          )..moddleParent = defs;
          defs.rootElements.add(proc);

          final diagram = moddle.create<BpmndiBpmnDiagram>(
            'bpmndi:BPMNDiagram',
            <String, Object?>{'id': 'Diag_$trial'},
          )..moddleParent = defs;
          final plane = moddle.create<BpmndiBpmnPlane>(
            'bpmndi:BPMNPlane',
            <String, Object?>{'id': 'Plane_$trial', 'bpmnElement': proc},
          )..moddleParent = diagram;
          diagram.plane = plane;
          defs.diagrams.add(diagram);

          final nodes = <BpmnFlowNode>[];
          for (var i = 0; i < nodeCount; i++) {
            final type = i == 0
                ? 'bpmn:StartEvent'
                : (i == nodeCount - 1
                      ? 'bpmn:EndEvent'
                      : nodeTypes[rng.nextInt(nodeTypes.length)]);
            final node = moddle.create<BpmnFlowNode>(type, <String, Object?>{
              'id': 'Node_${trial}_$i',
              'name': 'Step $i',
            })..moddleParent = proc;
            node.set('custom:order', '$i');
            proc.flowElements.add(node);
            nodes.add(node);

            final shape = moddle.create<BpmndiBpmnShape>(
              'bpmndi:BPMNShape',
              <String, Object?>{'id': 'Shape_${trial}_$i', 'bpmnElement': node},
            )..moddleParent = plane;
            final bounds = moddle.create<DcBounds>(
              'dc:Bounds',
              <String, Object?>{
                'x': 100.0 + i * 140.0,
                'y': 100.0,
                'width': 100.0,
                'height': 80.0,
              },
            )..moddleParent = shape;
            shape.bounds = bounds;
            plane.planeElement.add(shape);
          }

          for (var i = 0; i < nodeCount - 1; i++) {
            final flow = moddle.create<BpmnSequenceFlow>(
              'bpmn:SequenceFlow',
              <String, Object?>{
                'id': 'Flow_${trial}_$i',
                'sourceRef': nodes[i],
                'targetRef': nodes[i + 1],
              },
            )..moddleParent = proc;
            nodes[i].outgoing.add(flow);
            nodes[i + 1].incoming.add(flow);
            proc.flowElements.add(flow);
          }

          final xml = moddle.toXmlSync(defs, format: true).xml;
          final parsed = moddle.fromXmlSync(xml);
          final parsedDefs = parsed.rootElement as BpmnDefinitions;
          final parsedProc = parsedDefs.rootElements.first as BpmnProcess;

          expect(parsedProc.flowElements.length, nodeCount * 2 - 1);
          final restoredFirst = parsed.elementsById['Node_${trial}_0']!;
          expect(restoredFirst.get('custom:order'), '0');
          expect(
            parsedDefs.diagrams.first.plane!.planeElement.length,
            nodeCount,
          );
        }
      },
    );
  });
}
