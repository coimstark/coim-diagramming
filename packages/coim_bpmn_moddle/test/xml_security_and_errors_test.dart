import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:test/test.dart';

void main() {
  group('XML security guards and structured diagnostics', () {
    test('rejects DOCTYPE and ENTITY declarations (XXE prevention)', () {
      const xxeXml = '''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE foo [<!ENTITY xxe SYSTEM "file:///etc/passwd">]>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1" name="&xxe;" />
</bpmn:definitions>''';

      final moddle = BpmnModdle();
      expect(
        () => moddle.fromXmlSync(xxeXml),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'DTD_FORBIDDEN',
          ),
        ),
      );
    });

    test('enforces maxXmlBytes, maxDepth, maxElements, and maxAttributesPerElement', () {
      const validXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1">
    <bpmn:subProcess id="S1">
      <bpmn:task id="T1" name="Work" />
    </bpmn:subProcess>
  </bpmn:process>
</bpmn:definitions>''';

      final moddle = BpmnModdle();

      expect(
        () => moddle.fromXmlSync(
          validXml,
          security: const XmlSecurityOptions(maxXmlBytes: 50),
        ),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'XML_SIZE_LIMIT',
          ),
        ),
      );

      expect(
        () => moddle.fromXmlSync(
          validXml,
          security: const XmlSecurityOptions(maxDepth: 2),
        ),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'XML_DEPTH_LIMIT',
          ),
        ),
      );

      expect(
        () => moddle.fromXmlSync(
          validXml,
          security: const XmlSecurityOptions(maxElements: 2),
        ),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'XML_ELEMENT_LIMIT',
          ),
        ),
      );

      expect(
        () => moddle.fromXmlSync(
          validXml,
          security: const XmlSecurityOptions(maxAttributesPerElement: 1),
        ),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'XML_ATTRIBUTE_LIMIT',
          ),
        ),
      );
    });

    test('emits structured warnings in lax mode and throws in strict mode', () {
      const xmlWithIssues = '''<?xml version="1.0" encoding="ISO-8859-1"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1" bpmn:bogusAttr="1">
    <bpmn:unknownElement id="U1" />
    <bpmn:sequenceFlow id="F1" sourceRef="Missing_Start" targetRef="Missing_End" />
  </bpmn:process>
</bpmn:definitions>''';

      final moddle = BpmnModdle();
      final laxRes = moddle.fromXmlSync(xmlWithIssues, lax: true);
      final codes = laxRes.warnings.map((w) => w.code).toSet();
      expect(codes, contains('UNSUPPORTED_ENCODING'));
      expect(codes, contains('UNKNOWN_ATTRIBUTE'));
      expect(codes, contains('UNPARSABLE_CONTENT'));
      expect(codes, contains('UNRESOLVED_REFERENCE'));

      expect(
        () => moddle.fromXmlSync(xmlWithIssues, lax: false),
        throwsA(isA<BpmnXmlParseException>()),
      );
    });

    test('reports duplicate IDs and illegal IDs', () {
      const dupIdXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1">
    <bpmn:task id="Dup_1" />
    <bpmn:task id="Dup_1" />
  </bpmn:process>
</bpmn:definitions>''';

      final moddle = BpmnModdle();
      final res = moddle.fromXmlSync(dupIdXml, lax: true);
      expect(
        res.warnings.any((w) => w.message.contains('duplicate ID <Dup_1>')),
        isTrue,
      );

      expect(
        () => moddle.fromXmlSync(dupIdXml, lax: false),
        throwsA(isA<BpmnXmlParseException>()),
      );

      const illegalIdXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1">
    <bpmn:task id="123_invalid" />
  </bpmn:process>
</bpmn:definitions>''';
      final illegalRes = moddle.fromXmlSync(illegalIdXml, lax: true);
      expect(
        illegalRes.warnings.any(
          (w) => w.message.contains('illegal ID <123_invalid>'),
        ),
        isTrue,
      );
      expect(
        () => moddle.fromXmlSync(illegalIdXml, lax: false),
        throwsA(isA<BpmnXmlParseException>()),
      );
    });

    test('enforces UTF-8 byte cap, maxTextBytes, and safe PI scanning', () {
      final moddle = BpmnModdle();

      // 3-byte UTF-8 CJK characters: 20 chars -> 20 UTF-16 code units, 60 UTF-8 bytes
      final cjkName = List<String>.filled(20, '中').join();
      final cjkXml =
          '<?xml version="1.0" encoding="UTF-8"?>'
          '<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">'
          '<bpmn:process id="P1" name="$cjkName"/></bpmn:definitions>';
      final utf8Cap =
          cjkXml.length +
          10; // larger than code units, smaller than UTF-8 bytes!
      expect(
        () => moddle.fromXmlSync(
          cjkXml,
          security: XmlSecurityOptions(maxXmlBytes: utf8Cap),
        ),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'XML_SIZE_LIMIT',
          ),
        ),
      );

      // Processing instruction containing <!DOCTYPE text must NOT falsely fail
      const piXml = '''<?xml version="1.0" encoding="UTF-8"?>
<?custom <!DOCTYPE benign ?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1">
    <bpmn:documentation>Safe text</bpmn:documentation>
  </bpmn:process>
</bpmn:definitions>''';
      final piParsed = moddle.fromXmlSync(piXml, lax: false);
      expect(piParsed.rootElement.get('id'), 'D1');

      // maxTextBytes limit
      const longDocXml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1">
    <bpmn:documentation>0123456789abcdef</bpmn:documentation>
  </bpmn:process>
</bpmn:definitions>''';
      expect(
        () => moddle.fromXmlSync(
          longDocXml,
          security: const XmlSecurityOptions(maxTextBytes: 8),
        ),
        throwsA(
          isA<BpmnXmlSecurityException>().having(
            (e) => e.code,
            'code',
            'XML_TEXT_LIMIT',
          ),
        ),
      );
    });

    test('clears unresolved singular child references, emits duplicate attribute warnings, and splits whitespace IDREFS', () {
      final moddle = BpmnModdle();
      const xml = '''<?xml version="1.0" encoding="UTF-8"?>
<bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" id="D1">
  <bpmn:process id="P1">
    <bpmn:task id="T1" name="A" name="B">
      <bpmn:dataInputAssociation id="DIA_1">
        <bpmn:sourceRef>Prop_1</bpmn:sourceRef>
        <bpmn:targetRef>Missing_Prop</bpmn:targetRef>
      </bpmn:dataInputAssociation>
    </bpmn:task>
    <bpmn:laneSet id="LS_1">
      <bpmn:lane id="Lane_1" flowNodeRef="T1&#x09;  &#x0A;T2" />
    </bpmn:laneSet>
    <bpmn:task id="T2" />
  </bpmn:process>
</bpmn:definitions>''';

      final parsed = moddle.fromXmlSync(xml, lax: true);
      expect(
        parsed.warnings.any((w) => w.code == 'DUPLICATE_ATTRIBUTE'),
        isTrue,
      );
      expect(
        parsed.warnings.any(
          (w) => w.code == 'UNRESOLVED_REFERENCE' && w.value == 'Missing_Prop',
        ),
        isTrue,
      );

      final dia = parsed.elementsById['DIA_1']! as BpmnDataInputAssociation;
      expect(dia.targetRef, isNull);
      // Must re-serialize cleanly without TypeError on BpmnReference
      final serialized = moddle.toXmlSync(parsed.rootElement).xml;
      expect(serialized, isNotEmpty);

      final lane = parsed.elementsById['Lane_1']! as BpmnLane;
      expect(lane.flowNodeRef.map((e) => e.id).toList(), <String>['T1', 'T2']);

      // Verify ModdleAnyElement filters $-prefixed internal keys
      final any = moddle.createAny('ext:Custom', 'http://example.com/ext', {
        r'$internal': 'skipMe',
        'keep': 'yes',
      });
      final defs = parsed.rootElement as BpmnDefinitions;
      final task = parsed.elementsById['T2']! as BpmnTask;
      task.extensionElements = moddle.create<BpmnExtensionElements>(
        'bpmn:ExtensionElements',
      )..values.add(any);
      final customXml = moddle.toXmlSync(defs).xml;
      expect(customXml, contains('keep="yes"'));
      expect(customXml, isNot(contains(r'$internal')));
    });

    test('validateSemantics detects duplicate IDs, illegal IDs, and dangling references', () {
      final moddle = BpmnModdle();
      final defs = moddle.create<BpmnDefinitions>('bpmn:Definitions', {
        'id': 'D_1',
      });
      final proc = moddle.create<BpmnProcess>('bpmn:Process', {'id': 'P_1'});
      final t1 = moddle.create<BpmnTask>('bpmn:Task', {'id': 'Dup'});
      final t2 = moddle.create<BpmnTask>('bpmn:Task', {'id': 'Dup'});
      final badIdTask = moddle.create<BpmnTask>('bpmn:Task', {'id': '9_bad'});
      final externalTask = moddle.create<BpmnTask>('bpmn:Task', {'id': 'Ext'});
      final flow = moddle.create<BpmnSequenceFlow>('bpmn:SequenceFlow', {
        'id': 'F_1',
        'sourceRef': t1,
        'targetRef': externalTask,
      });

      proc.flowElements.addAll([t1, t2, badIdTask, flow]);
      defs.rootElements.add(proc);

      final validation = moddle.validateSemantics(defs);
      expect(validation.isValid, isFalse);
      expect(
        validation.diagnostics.any((d) => d.code == 'DUPLICATE_ID'),
        isTrue,
      );
      expect(validation.diagnostics.any((d) => d.code == 'INVALID_ID'), isTrue);
      expect(
        validation.diagnostics.any((d) => d.code == 'DANGLING_REFERENCE'),
        isTrue,
      );
    });
  });
}
