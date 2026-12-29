import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

/// Computes the FIPS 180-4 SHA-256 hex digest of [bytes] without requiring
/// external cryptographic package dependencies.
String sha256Hex(List<int> bytes) {
  const k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];
  final h = Uint32List.fromList(<int>[
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ]);

  final bitLen = bytes.length * 8;
  final paddedLen = ((bytes.length + 9 + 63) ~/ 64) * 64;
  final padded = Uint8List(paddedLen);
  padded.setAll(0, bytes);
  padded[bytes.length] = 0x80;
  final bd = ByteData.sublistView(padded);
  bd.setUint64(paddedLen - 8, bitLen, Endian.big);

  int rotr(int x, int n) => ((x & 0xffffffff) >>> n) | ((x << (32 - n)) & 0xffffffff);

  final w = Uint32List(64);
  for (var offset = 0; offset < paddedLen; offset += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = bd.getUint32(offset + i * 4, Endian.big);
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }

    var a = h[0], b = h[1], c = h[2], d = h[3];
    var e = h[4], f = h[5], g = h[6], hh = h[7];

    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ ((~e) & g);
      final temp1 = (hh + s1 + ch + k[i] + w[i]) & 0xffffffff;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xffffffff;

      hh = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xffffffff;
    }

    h[0] = (h[0] + a) & 0xffffffff;
    h[1] = (h[1] + b) & 0xffffffff;
    h[2] = (h[2] + c) & 0xffffffff;
    h[3] = (h[3] + d) & 0xffffffff;
    h[4] = (h[4] + e) & 0xffffffff;
    h[5] = (h[5] + f) & 0xffffffff;
    h[6] = (h[6] + g) & 0xffffffff;
    h[7] = (h[7] + hh) & 0xffffffff;
  }

  final out = StringBuffer();
  for (final word in h) {
    out.write(word.toRadixString(16).padLeft(8, '0'));
  }
  return out.toString();
}

final class FileDigest {
  const FileDigest({required this.size, required this.sha256});
  final int size;
  final String sha256;

  @override
  bool operator ==(Object other) =>
      other is FileDigest && size == other.size && sha256 == other.sha256;

  @override
  int get hashCode => Object.hash(size, sha256);
}

Map<String, FileDigest> inventoryDirectory(Directory dir) {
  if (!dir.existsSync()) return <String, FileDigest>{};
  final result = <String, FileDigest>{};
  final files = dir
      .listSync(recursive: true, followLinks: false)
      .whereType<File>()
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final rel = p.posix.joinAll(p.split(p.relative(file.path, from: dir.path)));
    final bytes = file.readAsBytesSync();
    result[rel] = FileDigest(size: bytes.length, sha256: sha256Hex(bytes));
  }
  return result;
}

List<String> diffInventories(
  String leftLabel,
  Map<String, FileDigest> left,
  String rightLabel,
  Map<String, FileDigest> right,
) {
  final issues = <String>[];
  final allKeys = <String>{...left.keys, ...right.keys}.toList()..sort();
  for (final key in allKeys) {
    final l = left[key];
    final r = right[key];
    if (l == null) {
      issues.add('Unexpected/new file in $rightLabel: $key (${r!.size}B, ${r.sha256})');
    } else if (r == null) {
      issues.add('Deleted/missing file from $rightLabel: $key');
    } else if (l != r) {
      issues.add(
        'Modified file $key: $leftLabel=(${l.size}B, ${l.sha256}) vs $rightLabel=(${r.size}B, ${r.sha256})',
      );
    }
  }
  return issues;
}

Directory _findRepoRoot() {
  var cur = Directory.current.absolute;
  while (!File(p.join(cur.path, 'tools/codegen/bin/generate_moddle.dart'))
      .existsSync()) {
    final next = cur.parent;
    if (next.path == cur.path) {
      throw StateError(
        'Could not locate repository root from ${Directory.current.path}',
      );
    }
    cur = next;
  }
  return cur;
}

void main(List<String> args) {
  final jsonOutput = args.contains('--json');
  final repoRoot = _findRepoRoot();
  final descriptorsDir = Directory(
    p.join(repoRoot.path, 'tools/codegen/descriptors'),
  );
  final generatedDir = Directory(
    p.join(repoRoot.path, 'packages/coim_diagram_core/lib/src/bpmn/metamodel/generated'),
  );

  const expectedGeneratedFiles = <String>{
    'descriptors.g.dart',
    'dc_types.g.dart',
    'di_types.g.dart',
    'bpmn_types.g.dart',
    'bpmndi_types.g.dart',
    'bioc_types.g.dart',
    'color_types.g.dart',
    'camunda_types.g.dart',
    'zeebe_types.g.dart',
    'factory_registry.g.dart',
  };

  // 1) Pre-generation SHA-256 inventory (independent of Git tracking).
  final before = inventoryDirectory(generatedDir);
  final missingExpected =
      expectedGeneratedFiles.difference(before.keys.toSet()).toList()..sort();
  final unexpectedBefore =
      before.keys.toSet().difference(expectedGeneratedFiles).toList()..sort();
  if (missingExpected.isNotEmpty || unexpectedBefore.isNotEmpty) {
    stderr.writeln('Generated file inventory mismatch before generation:');
    for (final f in missingExpected) {
      stderr.writeln('  MISSING: $f');
    }
    for (final f in unexpectedBefore) {
      stderr.writeln('  UNEXPECTED: $f');
    }
    exitCode = 1;
    return;
  }

  // 2) Run generate_moddle.dart in-place and re-hash.
  final inPlaceRun = Process.runSync(
    Platform.resolvedExecutable,
    const <String>['run', 'tools/codegen/bin/generate_moddle.dart'],
    workingDirectory: repoRoot.path,
  );
  if (inPlaceRun.exitCode != 0) {
    stderr.writeln('generate_moddle.dart failed: ${inPlaceRun.stderr}');
    exitCode = inPlaceRun.exitCode;
    return;
  }
  final after = inventoryDirectory(generatedDir);
  final inPlaceDiff = diffInventories('before', before, 'after', after);
  if (inPlaceDiff.isNotEmpty) {
    stderr.writeln('Non-deterministic codegen detected during in-place run:');
    for (final issue in inPlaceDiff) {
      stderr.writeln('  - $issue');
    }
    exitCode = 1;
    return;
  }

  // 3) Clean snapshot reproduction test (outside .git and repo build caches).
  final snapshotDir = Directory.systemTemp.createTempSync(
    'bpmn_codegen_clean_snapshot_',
  );
  try {
    final snapDescDir = Directory(p.join(snapshotDir.path, 'descriptors'))
      ..createSync(recursive: true);
    final snapGenDir = Directory(p.join(snapshotDir.path, 'generated'))
      ..createSync(recursive: true);
    final snapScript = File(p.join(snapshotDir.path, 'generate_moddle.dart'));

    for (final entity in descriptorsDir.listSync().whereType<File>()) {
      if (entity.path.endsWith('.json')) {
        entity.copySync(p.join(snapDescDir.path, p.basename(entity.path)));
      }
    }
    File(p.join(repoRoot.path, 'tools/codegen/bin/generate_moddle.dart'))
        .copySync(snapScript.path);

    final snapRun = Process.runSync(
      Platform.resolvedExecutable,
      <String>[
        'run',
        p.join(repoRoot.path, 'tools/codegen/bin/generate_moddle.dart'),
        '--descriptors-dir',
        snapDescDir.path,
        '--output-dir',
        snapGenDir.path,
      ],
      workingDirectory: repoRoot.path,
    );
    if (snapRun.exitCode != 0) {
      stderr.writeln('Clean snapshot codegen failed: ${snapRun.stderr}');
      exitCode = snapRun.exitCode;
      return;
    }

    final snapshotInv = inventoryDirectory(snapGenDir);
    final snapDiff = diffInventories(
      'committed_generated',
      after,
      'clean_snapshot_generated',
      snapshotInv,
    );
    if (snapDiff.isNotEmpty) {
      stderr.writeln('Clean snapshot output diverged from committed generated/:');
      for (final issue in snapDiff) {
        stderr.writeln('  - $issue');
      }
      exitCode = 1;
      return;
    }

    if (jsonOutput) {
      stdout.writeln(
        const JsonEncoder.withIndent('  ').convert(<String, Object?>{
          'status': 'pass',
          'fileCount': after.length,
          'files': <String, Object?>{
            for (final entry in after.entries)
              entry.key: <String, Object?>{
                'size': entry.value.size,
                'sha256': entry.value.sha256,
              },
          },
        }),
      );
    } else {
      stdout.writeln(
        'PASS: ${after.length} generated files verified bit-for-bit identical '
        'before, after, and from clean isolated snapshot (SHA-256).',
      );
      for (final entry in after.entries) {
        stdout.writeln(
          '  ${entry.key.padRight(28)} ${entry.value.size.toString().padLeft(8)} B  ${entry.value.sha256}',
        );
      }
    }
  } finally {
    if (snapshotDir.existsSync()) {
      snapshotDir.deleteSync(recursive: true);
    }
  }
}
