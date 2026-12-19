#!/usr/bin/env python3
"""Verifies 10 fresh external consumer projects against LIVE https://pub.dev.

ZERO path dependencies, ZERO dependency_overrides, ZERO local staged registry.
Uses an isolated temporary PUB_CACHE so resolution proves genuine public
pub.dev availability and strict pay-for-what-you-use dependency isolation.
"""

from __future__ import annotations

import argparse
import json
import os
import pathlib
import shutil
import subprocess
import tempfile
import yaml

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST = json.loads((REPO_ROOT / "tools" / "release" / "release_manifest.json").read_text(encoding="utf-8"))
VER = MANIFEST["releaseVersion"]
DART_SDK = MANIFEST["sdkConstraints"]["dart"]
FLUTTER_SDK = MANIFEST["sdkConstraints"]["flutter"]

CONSUMERS = [
    {
        "name": "live_01_bpmn_viewer_only",
        "kind": "flutter",
        "deps": {"coim_flutter_bpmnviewer": f"^{VER}"},
        "forbidden": [
            "coim_bpmn_modeler", "coim_diagram_core", "coim_diagram_flutter", "coim_feel",
            "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd",
            "coim_collab_core", "coim_collab_server", "coim_flutter_collab", "coim_bpmn_collab", "coim_erd_collab",
        ],
        "test": """import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('live pub.dev CoimBpmnViewer', (t) async {
    const xml = '<?xml version="1.0"?><bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D"><bpmn:process id="P"><bpmn:startEvent id="S"/></bpmn:process><bpmndi:BPMNDiagram id="BD"><bpmndi:BPMNPlane id="BP" bpmnElement="P"><bpmndi:BPMNShape id="S_di" bpmnElement="S"><dc:Bounds x="10" y="10" width="36" height="36"/></bpmndi:BPMNShape></bpmndi:BPMNPlane></bpmndi:BPMNDiagram></bpmn:definitions>';
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CoimBpmnViewer.xml(xml))));
    await t.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);
  });
}""",
    },
    {
        "name": "live_02_bpmn_full_sdk",
        "kind": "flutter",
        "deps": {"coim_flutter_bpmn": f"^{VER}"},
        "forbidden": [
            "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd",
            "coim_collab_core", "coim_collab_server", "coim_flutter_collab", "coim_bpmn_collab", "coim_erd_collab",
        ],
        "test": """import 'package:coim_flutter_bpmn/bpmn.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('live pub.dev CoimBpmnEditor', (t) async {
    final c = CoimBpmnController()..createDiagram();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: 900, height: 600, child: CoimBpmnEditor(controller: c)))));
    await t.pumpAndSettle();
    expect(find.byType(CoimBpmnEditor), findsOneWidget);
    c.dispose();
  });
}""",
    },
    {
        "name": "live_03_erd_viewer_only",
        "kind": "flutter",
        "deps": {"coim_flutter_erdviewer": f"^{VER}"},
        "forbidden": [
            "coim_erd_modeler", "coim_diagram_core", "coim_diagram_flutter",
            "coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler",
            "coim_flutter_bpmnviewer", "coim_flutter_bpmn", "coim_feel",
            "coim_collab_core", "coim_collab_server", "coim_flutter_collab", "coim_bpmn_collab", "coim_erd_collab",
        ],
        "test": """import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('live pub.dev CoimErdViewer', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CoimErdViewer.sql('CREATE TABLE users (id BIGSERIAL PRIMARY KEY);'))));
    await t.pumpAndSettle();
    expect(find.byType(CoimErdViewer), findsOneWidget);
  });
}""",
    },
    {
        "name": "live_04_erd_full_sdk",
        "kind": "flutter",
        "deps": {"coim_flutter_erd": f"^{VER}"},
        "forbidden": [
            "coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler",
            "coim_flutter_bpmnviewer", "coim_flutter_bpmn", "coim_feel",
            "coim_collab_core", "coim_collab_server", "coim_flutter_collab", "coim_bpmn_collab", "coim_erd_collab",
        ],
        "test": """import 'package:coim_flutter_erd/erd.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('live pub.dev CoimErdEditor', (t) async {
    final c = CoimErdController()..createBlankSchema();
    c.addTable(name: 'orders');
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: 900, height: 600, child: CoimErdEditor(controller: c)))));
    await t.pumpAndSettle();
    expect(find.byType(CoimErdEditor), findsOneWidget);
    c.dispose();
  });
}""",
    },
    {
        "name": "live_05_pure_dart_bpmn",
        "kind": "dart",
        "deps": {"coim_bpmn_moddle": f"^{VER}", "coim_bpmn_modeler": f"^{VER}"},
        "forbidden": ["flutter", "coim_erd_core", "coim_erd_modeler", "coim_collab_core", "coim_collab_server"],
        "test": """import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:test/test.dart';
void main() {
  test('live pub.dev pure-Dart BPMN', () {
    expect(BpmnModdle.withZeebe().getPackages(), hasLength(7));
    final m = HeadlessBpmnModeler(profile: BpmnModdleProfile.zeebe)..createDiagram();
    expect(m.saveXmlSync().xml, contains('bpmn:process'));
    m.dispose();
  });
}""",
    },
    {
        "name": "live_06_generic_foundation",
        "kind": "dart",
        "deps": {"coim_diagram_scene": f"^{VER}", "coim_diagram_core": f"^{VER}"},
        "forbidden": [
            "flutter", "coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler",
            "coim_erd_core", "coim_erd_modeler", "coim_feel", "coim_collab_core",
        ],
        "test": """import 'package:coim_diagram_core/coim_diagram_core.dart';
import 'package:test/test.dart';
void main() {
  test('live pub.dev generic Diagram foundation', () {
    final d = Diagram();
    final root = d.elementFactory.createRoot(id: 'r');
    d.canvas.addRootElement(root, activate: true);
    expect(d.elementRegistry.length, 1);
    d.dispose();
  });
}""",
    },
    {
        "name": "live_07_collab_bpmn",
        "kind": "flutter",
        "deps": {"coim_flutter_bpmn": f"^{VER}", "coim_flutter_collab": f"^{VER}", "coim_bpmn_collab": f"^{VER}"},
        "forbidden": ["coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd", "coim_erd_collab"],
        "test": """import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('live pub.dev BPMN collab resolves', () {
    expect(BpmnCollabAdapter, isNotNull);
    expect(CoimBpmnEditor, isNotNull);
    expect(CoimCollabPresencePainter, isNotNull);
  });
}""",
    },
    {
        "name": "live_08_collab_erd",
        "kind": "flutter",
        "deps": {"coim_flutter_erd": f"^{VER}", "coim_flutter_collab": f"^{VER}", "coim_erd_collab": f"^{VER}"},
        "forbidden": ["coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler", "coim_flutter_bpmnviewer", "coim_flutter_bpmn", "coim_feel", "coim_bpmn_collab"],
        "test": """import 'package:coim_erd_collab/coim_erd_collab.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:coim_flutter_erd/erd.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('live pub.dev ERD collab resolves', () {
    expect(ErdCollabAdapter, isNotNull);
    expect(CoimErdEditor, isNotNull);
    expect(CoimCollabPresencePainter, isNotNull);
  });
}""",
    },
    {
        "name": "live_09_readonly_collab_monitor",
        "kind": "flutter",
        "deps": {"coim_flutter_bpmnviewer": f"^{VER}", "coim_flutter_collab": f"^{VER}"},
        "forbidden": [
            "coim_bpmn_modeler", "coim_diagram_core", "coim_diagram_flutter", "coim_feel",
            "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd",
            "coim_bpmn_collab", "coim_erd_collab",
        ],
        "test": """import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('live pub.dev read-only collab monitor has zero editor deps', () {
    expect(CoimBpmnViewer, isNotNull);
    expect(CoimCollabPresencePainter, isNotNull);
  });
}""",
    },
    {
        "name": "live_10_collab_server",
        "kind": "dart",
        "deps": {"coim_collab_server": f"^{VER}"},
        "forbidden": [
            "flutter", "coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler",
            "coim_erd_core", "coim_erd_modeler", "coim_feel",
        ],
        "test": """import 'package:coim_collab_server/coim_collab_server.dart';
import 'package:test/test.dart';
void main() {
  test('live pub.dev collab server instantiates', () async {
    final s = CollabServer(authProvider: StaticTokenAuthProvider(tokens: const {}));
    await s.start(port: 0);
    expect(s.wsUri.port, greaterThan(0));
    await s.stop();
  });
}""",
    },
]


def main() -> int:
    parser = argparse.ArgumentParser(description="Verify isolated external consumer projects against live https://pub.dev.")
    parser.add_argument("--only", nargs="+", help="Subset of consumer names to run.")
    args = parser.parse_args()
    specs = CONSUMERS
    if args.only:
        wanted = set(args.only)
        specs = [s for s in CONSUMERS if s["name"] in wanted]
        unknown = wanted - {s["name"] for s in specs}
        if unknown:
            raise SystemExit(f"Unknown consumer name(s): {sorted(unknown)}")
    work = pathlib.Path(tempfile.mkdtemp(prefix="coim_live_pubdev_"))
    env = os.environ.copy()
    env.pop("PUB_HOSTED_URL", None)
    env["PUB_CACHE"] = str(work / "pub_cache")
    try:
        for spec in specs:
            cdir = work / spec["name"]
            (cdir / "test").mkdir(parents=True, exist_ok=True)
            is_fl = spec["kind"] == "flutter"
            dep_yaml = "\n".join(f"  {k}: {json.dumps(v)}" for k, v in spec["deps"].items())
            env_block = f'  sdk: "{DART_SDK}"\n  flutter: "{FLUTTER_SDK}"' if is_fl else f'  sdk: "{DART_SDK}"'
            fl_dep = "  flutter:\n    sdk: flutter\n" if is_fl else ""
            dev_dep = "  flutter_test:\n    sdk: flutter" if is_fl else "  test: ^1.25.0"
            (cdir / "pubspec.yaml").write_text(
                f"name: {spec['name']}\npublish_to: none\nenvironment:\n{env_block}\ndependencies:\n{fl_dep}{dep_yaml}\ndev_dependencies:\n{dev_dep}\n",
                encoding="utf-8",
            )
            (cdir / "test" / "live_test.dart").write_text(spec["test"] + "\n", encoding="utf-8")
            tool = "flutter" if is_fl else "dart"
            print(f"\n=== [{spec['name']}] LIVE https://pub.dev ===", flush=True)
            subprocess.run([tool, "pub", "get"], cwd=cdir, env=env, check=True)
            lock = yaml.safe_load((cdir / "pubspec.lock").read_text(encoding="utf-8"))
            resolved = lock.get("packages") or {}
            # Assert every coim_* came from hosted https://pub.dev
            for p, info in resolved.items():
                if p.startswith("coim_"):
                    src = info.get("source")
                    url = (info.get("description") or {}).get("url")
                    if src != "hosted" or url != "https://pub.dev":
                        raise RuntimeError(f"Non-pub.dev source for {p}: {info}")
            leaked = [f for f in spec["forbidden"] if f in resolved]
            if leaked:
                raise RuntimeError(f"ISOLATION VIOLATION in {spec['name']}: leaked {leaked}")
            coim_count = sum(1 for p in resolved if p.startswith("coim_"))
            print(f"  PASS isolation: {coim_count} coim_* pkgs from https://pub.dev, 0 forbidden leaked.")
            subprocess.run([tool, "analyze"], cwd=cdir, env=env, check=True)
            subprocess.run([tool, "test", "-r", "compact"], cwd=cdir, env=env, check=True)
        print(f"\nLIVE_PUBDEV_{len(specs)}_CONSUMERS_PASS")
        return 0
    finally:
        shutil.rmtree(work, ignore_errors=True)


if __name__ == "__main__":
    raise SystemExit(main())
