import 'dart:io';

import 'package:coim_diagram_core/bpmn.dart';
import 'package:test/test.dart';

void main() {
  group('Codegen descriptor completeness & determinism', () {
    test('loads all 6 default packages and 8 built-in packages', () {
      expect(defaultBpmnPackages, hasLength(6));
      expect(allBuiltInBpmnPackages, hasLength(8));

      final camundaModdle = BpmnModdle.withCamunda();
      expect(camundaModdle.getPackages(), hasLength(7));
      final zeebeModdle = BpmnModdle.withZeebe();
      expect(zeebeModdle.getPackages(), hasLength(7));
      expect(bpmnPackageDescriptor.types, hasLength(137));
      expect(bpmnPackageDescriptor.enumerations, hasLength(9));
      expect(bpmndiPackageDescriptor.types, hasLength(6));
      expect(dcPackageDescriptor.types, hasLength(7));
      expect(diPackageDescriptor.types, hasLength(11));
      expect(biocPackageDescriptor.types, hasLength(2));
      expect(colorPackageDescriptor.types, hasLength(3));
      expect(camundaPackageDescriptor.types, hasLength(48));
      expect(zeebePackageDescriptor.types, hasLength(38));
    });

    test(
      'generate_moddle.dart produces byte-identical deterministic output',
      () {
        var repoRoot = Directory.current;
        while (!File('${repoRoot.path}/tools/codegen/bin/generate_moddle.dart')
            .existsSync()) {
          final parent = repoRoot.parent;
          if (parent.path == repoRoot.path) {
            fail(
              'Could not locate workspace root from ${Directory.current.path}',
            );
          }
          repoRoot = parent;
        }

        final genDir = Directory(
          '${repoRoot.path}/packages/coim_diagram_core/lib/src/bpmn/metamodel/generated',
        );
        final before = <String, String>{
          for (final entity in genDir.listSync().whereType<File>())
            entity.uri.pathSegments.last: entity.readAsStringSync(),
        };
        expect(before.keys, isNotEmpty);

        final result = Process.runSync(
          Platform.resolvedExecutable,
          const <String>['run', 'tools/codegen/bin/generate_moddle.dart'],
          workingDirectory: repoRoot.path,
        );
        expect(
          result.exitCode,
          0,
          reason: '${result.stdout}\n${result.stderr}',
        );

        final after = <String, String>{
          for (final entity in genDir.listSync().whereType<File>())
            entity.uri.pathSegments.last: entity.readAsStringSync(),
        };
        expect(after.keys.toSet(), before.keys.toSet());
        for (final key in before.keys) {
          expect(
            after[key],
            before[key],
            reason: 'Generated file $key changed',
          );
        }
      },
    );

    test(
      'verify_codegen.dart confirms SHA-256 parity across clean snapshot',
      () {
        var repoRoot = Directory.current;
        while (!File('${repoRoot.path}/tools/codegen/bin/verify_codegen.dart')
            .existsSync()) {
          final parent = repoRoot.parent;
          if (parent.path == repoRoot.path) {
            fail(
              'Could not locate workspace root from ${Directory.current.path}',
            );
          }
          repoRoot = parent;
        }

        final result = Process.runSync(
          Platform.resolvedExecutable,
          const <String>['run', 'tools/codegen/bin/verify_codegen.dart'],
          workingDirectory: repoRoot.path,
        );
        expect(
          result.exitCode,
          0,
          reason: '${result.stdout}\n${result.stderr}',
        );
        expect(
          result.stdout.toString(),
          contains('10 generated files verified bit-for-bit identical'),
        );
      },
    );
  });
}
