#!/usr/bin/env python3
"""Measures real macOS arm64 --release footprint and dependency isolation across
7 minimal Flutter consumer apps outside the workspace using staged release
archives (zero dependency_overrides, zero path dependencies).

Each temporary build directory is deleted immediately after measuring its metrics
so host disk headroom stays clean.
"""

from __future__ import annotations

import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "release"))
import verify_release_consumers as vrc  # noqa: E402

OUT_JSON = ROOT / "benchmarks" / "footprint_results.json"

APPS = [
    {
        "name": "app_01_empty_baseline",
        "deps": {},
        "forbidden": ["coim_diagram_scene", "coim_bpmn_moddle", "coim_erd_core", "coim_collab_core"],
        "main": """
import 'package:flutter/material.dart';
void main() => runApp(const MaterialApp(home: Scaffold(body: Center(child: Text('Baseline')))));
""",
    },
    {
        "name": "app_02_bpmn_viewer_only",
        "deps": {"coim_flutter_bpmnviewer": "^0.1.0"},
        "forbidden": [
            "coim_bpmn_modeler",
            "coim_diagram_core",
            "coim_diagram_flutter",
            "coim_feel",
            "coim_erd_core",
            "coim_erd_modeler",
            "coim_flutter_erdviewer",
            "coim_flutter_erd",
            "coim_collab_core",
            "coim_collab_server",
            "coim_bpmn_collab",
            "coim_erd_collab",
            "coim_flutter_collab",
        ],
        "main": """
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:flutter/material.dart';
const _xml = '<?xml version="1.0"?><bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D1"><bpmn:process id="P1"><bpmn:startEvent id="S1"/></bpmn:process><bpmndi:BPMNDiagram id="BD1"><bpmndi:BPMNPlane id="BP1" bpmnElement="P1"><bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36"/></bpmndi:BPMNShape></bpmndi:BPMNPlane></bpmndi:BPMNDiagram></bpmn:definitions>';
void main() => runApp(const MaterialApp(home: Scaffold(body: CoimBpmnViewer.xml(_xml))));
""",
    },
    {
        "name": "app_03_bpmn_full_sdk",
        "deps": {"coim_flutter_bpmn": "^0.1.0"},
        "forbidden": [
            "coim_erd_core",
            "coim_erd_modeler",
            "coim_flutter_erdviewer",
            "coim_flutter_erd",
            "coim_collab_core",
            "coim_collab_server",
            "coim_bpmn_collab",
            "coim_erd_collab",
            "coim_flutter_collab",
        ],
        "main": """
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:flutter/material.dart';
void main() => runApp(const MaterialApp(home: Scaffold(body: CoimBpmnEditor.blank())));
""",
    },
    {
        "name": "app_04_erd_viewer_only",
        "deps": {"coim_flutter_erdviewer": "^0.1.0"},
        "forbidden": [
            "coim_erd_modeler",
            "coim_diagram_core",
            "coim_diagram_flutter",
            "coim_bpmn_moddle",
            "coim_bpmn_viewer_core",
            "coim_bpmn_modeler",
            "coim_flutter_bpmnviewer",
            "coim_flutter_bpmn",
            "coim_feel",
            "coim_collab_core",
            "coim_collab_server",
            "coim_bpmn_collab",
            "coim_erd_collab",
            "coim_flutter_collab",
        ],
        "main": """
import 'package:coim_flutter_erdviewer/erdviewer.dart';
import 'package:flutter/material.dart';
const _sql = 'CREATE TABLE users (id BIGSERIAL PRIMARY KEY, email VARCHAR(255) NOT NULL);';
void main() => runApp(const MaterialApp(home: Scaffold(body: CoimErdViewer.sql(_sql))));
""",
    },
    {
        "name": "app_05_erd_full_sdk",
        "deps": {"coim_flutter_erd": "^0.1.0"},
        "forbidden": [
            "coim_bpmn_moddle",
            "coim_bpmn_viewer_core",
            "coim_bpmn_modeler",
            "coim_flutter_bpmnviewer",
            "coim_flutter_bpmn",
            "coim_feel",
            "coim_collab_core",
            "coim_collab_server",
            "coim_bpmn_collab",
            "coim_erd_collab",
            "coim_flutter_collab",
        ],
        "main": """
import 'package:coim_flutter_erd/erd.dart';
import 'package:flutter/material.dart';
void main() => runApp(const MaterialApp(home: Scaffold(body: CoimErdEditor.blank())));
""",
    },
    {
        "name": "app_06_collab_bpmn",
        "deps": {
            "coim_flutter_bpmn": "^0.1.0",
            "coim_flutter_collab": "^0.1.0",
            "coim_bpmn_collab": "^0.1.0",
        },
        "forbidden": [
            "coim_erd_core",
            "coim_erd_modeler",
            "coim_flutter_erdviewer",
            "coim_flutter_erd",
            "coim_erd_collab",
        ],
        "main": """
import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter/material.dart';

class _CollabBpmnApp extends StatefulWidget {
  const _CollabBpmnApp();
  @override
  State<_CollabBpmnApp> createState() => _CollabBpmnAppState();
}

class _CollabBpmnAppState extends State<_CollabBpmnApp> {
  late final CoimBpmnController _ctrl;
  late final BpmnCollabAdapter _adapter;
  late final WebSocketCollabTransport _tx;
  late final CollabSessionController _session;
  late final CoimCollabCanvasBridge _bridge;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimBpmnController()..createDiagram();
    _adapter = BpmnCollabAdapter(
      modeler: _ctrl.modeler,
      documentId: 'doc_1',
      clientId: 'client_1',
      userId: 'user_1',
    );
    _tx = WebSocketCollabTransport(
      uri: Uri.parse('wss://example.invalid/ws'),
      authToken: 'probe-token',
    );
    _session = CollabSessionController(
      documentId: 'doc_1',
      domain: 'bpmn',
      clientId: 'client_1',
      userId: 'user_1',
      displayName: 'Probe User',
      transport: _tx,
      adapter: _adapter,
    );
    _bridge = CoimCollabCanvasBridge(
      session: _session,
      viewport: _ctrl.viewport,
      selection: _ctrl.modeler.selection,
      scene: _ctrl.scene,
    );
  }

  @override
  void dispose() {
    _bridge.dispose();
    _session.dispose();
    _adapter.dispose();
    _tx.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        endDrawer: Drawer(child: CoimCollabHistoryDrawer(bridge: _bridge)),
        body: Column(
          children: <Widget>[
            CoimCollabParticipantBar(bridge: _bridge),
            CoimCollabConflictBanner(bridge: _bridge),
            Expanded(
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: CoimBpmnEditor(
                      controller: _ctrl,
                      canvasForegroundPainter: CoimCollabPresencePainter(
                        bridge: _bridge,
                        viewport: _ctrl.viewport,
                        scene: _ctrl.scene,
                      ),
                      canvasOverlayBuilder: (ctx, vp, sc) => CoimCollabCommentBadges(
                        bridge: _bridge,
                        viewport: vp,
                        scene: sc,
                      ),
                    ),
                  ),
                  SizedBox(width: 260, child: CoimCollabCommentsPanel(bridge: _bridge)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() => runApp(const _CollabBpmnApp());
""",
    },
    {
        "name": "app_07_live_readonly_bpmn_viewer",
        "deps": {
            "coim_flutter_bpmnviewer": "^0.1.0",
            "coim_collab_core": "^0.1.0",
            "coim_flutter_collab": "^0.1.0",
        },
        "forbidden": [
            "coim_bpmn_modeler",
            "coim_diagram_core",
            "coim_diagram_flutter",
            "coim_feel",
            "coim_erd_core",
            "coim_erd_modeler",
            "coim_flutter_erdviewer",
            "coim_flutter_erd",
            "coim_bpmn_collab",
            "coim_erd_collab",
        ],
        "main": """
import 'package:coim_collab_core/coim_collab_core.dart';
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter/material.dart';

const _xml = '<?xml version="1.0"?><bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D1"><bpmn:process id="P1"><bpmn:startEvent id="S1"/></bpmn:process><bpmndi:BPMNDiagram id="BD1"><bpmndi:BPMNPlane id="BP1" bpmnElement="P1"><bpmndi:BPMNShape id="S1_di" bpmnElement="S1"><dc:Bounds x="100" y="100" width="36" height="36"/></bpmndi:BPMNShape></bpmndi:BPMNPlane></bpmndi:BPMNDiagram></bpmn:definitions>';

class _LiveMonitorApp extends StatefulWidget {
  const _LiveMonitorApp();
  @override
  State<_LiveMonitorApp> createState() => _LiveMonitorAppState();
}

class _LiveMonitorAppState extends State<_LiveMonitorApp> {
  late final CoimBpmnViewerController _ctrl;
  late final WebSocketCollabTransport _tx;
  late final CollabSessionController _session;
  late final CollabReadOnlyBridge _roBridge;
  late final CoimCollabCanvasBridge _bridge;

  @override
  void initState() {
    super.initState();
    _ctrl = CoimBpmnViewerController()..importXmlSync(_xml);
    _tx = WebSocketCollabTransport(
      uri: Uri.parse('wss://example.invalid/ws'),
      authToken: 'probe-viewer',
    );
    _session = CollabSessionController(
      documentId: 'doc_1',
      domain: 'bpmn',
      clientId: 'monitor_1',
      userId: 'monitor',
      displayName: 'Ops Monitor',
      role: CollabRole.viewer,
      transport: _tx,
    );
    _roBridge = CollabReadOnlyBridge(
      session: _session,
      onSnapshot: (snap) => _ctrl.importXmlSync(snap.serializedDocument),
    );
    _bridge = CoimCollabCanvasBridge(
      session: _session,
      viewport: _ctrl.viewport,
      selection: _ctrl.selection,
      scene: _ctrl.scene,
    );
  }

  @override
  void dispose() {
    _bridge.dispose();
    _roBridge.dispose();
    _session.dispose();
    _tx.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Column(
          children: <Widget>[
            CoimCollabParticipantBar(bridge: _bridge),
            Expanded(
              child: CoimBpmnViewer.controller(
                controller: _ctrl,
                foregroundPainter: CoimCollabPresencePainter(
                  bridge: _bridge,
                  viewport: _ctrl.viewport,
                  scene: _ctrl.scene,
                ),
                overlayBuilder: (ctx, vp, sc) => CoimCollabCommentBadges(
                  bridge: _bridge,
                  viewport: vp,
                  scene: sc,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() => runApp(const _LiveMonitorApp());
""",
    },
]


def dir_size_bytes(path: Path) -> int:
    total = 0
    for root, _, files in os.walk(path):
        for f in files:
            fp = Path(root) / f
            if not fp.is_symlink():
                total += fp.stat().st_size
    return total


def parse_lock_packages(lock_path: Path) -> list[str]:
    text = lock_path.read_text(encoding="utf-8")
    pkgs = []
    in_packages = False
    for line in text.splitlines():
        if line == "packages:":
            in_packages = True
            continue
        if in_packages:
            if line and not line.startswith(" "):
                break
            m = re.match(r"^  ([a-zA-Z0-9_]+):$", line)
            if m:
                pkgs.append(m.group(1))
    return sorted(pkgs)


def run_cmd(cmd: list[str], cwd: Path, env: dict[str, str]) -> None:
    res = subprocess.run(cmd, cwd=cwd, env=env, text=True, capture_output=True)
    if res.returncode != 0:
        sys.stderr.write(f"Command failed ({cmd}):\n{res.stdout}\n{res.stderr}\n")
        raise RuntimeError(f"Failed: {' '.join(cmd)}")


def main() -> int:
    manifest = vrc.load_manifest()
    results = []
    baseline_app_fw = None

    with tempfile.TemporaryDirectory(prefix="coim_footprint_") as tmp:
        tmp_root = Path(tmp)
        staging_root = tmp_root / "staged"
        staging_root.mkdir(parents=True, exist_ok=True)
        archives = vrc.stage_packages(manifest, staging_root)
        srv = vrc.start_pub_server(archives)
        port = srv.server_address[1]
        env = os.environ.copy()
        env["PUB_HOSTED_URL"] = f"http://127.0.0.1:{port}"
        env["PUB_CACHE"] = str(tmp_root / "pub_cache")

        try:
            for spec in APPS:
                name = spec["name"]
                app_dir = tmp_root / name
                print(f"=== Measuring {name} ===", flush=True)
                run_cmd(
                    ["flutter", "create", "--platforms=macos", "--org", "dev.coim", name],
                    cwd=tmp_root,
                    env=env,
                )

                dep_lines = [f"  {k}: {json.dumps(v)}" for k, v in spec["deps"].items()]
                pubspec = f"""name: {name}
description: Minimal release footprint probe for {name}.
publish_to: none
version: 1.0.0+1

environment:
  sdk: ^3.14.0
  flutter: ">=3.50.0"

dependencies:
  flutter:
    sdk: flutter
{chr(10).join(dep_lines)}

flutter:
  uses-material-design: true
"""
                (app_dir / "pubspec.yaml").write_text(pubspec, encoding="utf-8")
                (app_dir / "lib" / "main.dart").write_text(spec["main"].strip() + "\n", encoding="utf-8")

                t0 = time.monotonic()
                run_cmd(["flutter", "pub", "get"], cwd=app_dir, env=env)
                pkgs = parse_lock_packages(app_dir / "pubspec.lock")
                coim_pkgs = [p for p in pkgs if p.startswith("coim_")]
                leaked = [f for f in spec["forbidden"] if f in pkgs]
                if leaked:
                    raise RuntimeError(f"ISOLATION VIOLATION in {name}: leaked {leaked}")

                run_cmd(["flutter", "build", "macos", "--release"], cwd=app_dir, env=env)
                build_sec = round(time.monotonic() - t0, 2)

                products = app_dir / "build" / "macos" / "Build" / "Products" / "Release"
                app_bundle = next(products.glob("*.app"))
                app_fw_bin = app_bundle / "Contents" / "Frameworks" / "App.framework" / "App"
                app_fw_bytes = app_fw_bin.stat().st_size if app_fw_bin.exists() else 0
                bundle_bytes = dir_size_bytes(app_bundle)

                if baseline_app_fw is None:
                    baseline_app_fw = app_fw_bytes

                entry = {
                    "name": name,
                    "totalPackages": len(pkgs),
                    "coimPackages": coim_pkgs,
                    "coimPackageCount": len(coim_pkgs),
                    "forbiddenVerifiedAbsent": len(spec["forbidden"]),
                    "appFrameworkBytes": app_fw_bytes,
                    "appFrameworkDeltaBytes": app_fw_bytes - baseline_app_fw,
                    "appFrameworkDeltaKb": round((app_fw_bytes - baseline_app_fw) / 1024, 1),
                    "appBundleBytes": bundle_bytes,
                    "buildSeconds": build_sec,
                }
                results.append(entry)
                print(
                    f"  pkgs={len(pkgs)} coim={len(coim_pkgs)} "
                    f"App.fw={app_fw_bytes/1024:.1f} KiB "
                    f"(delta={entry['appFrameworkDeltaKb']:+.1f} KiB) "
                    f"bundle={bundle_bytes/1048576:.2f} MiB",
                    flush=True,
                )
                shutil.rmtree(app_dir, ignore_errors=True)
        finally:
            srv.shutdown()

    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    OUT_JSON.write_text(
        json.dumps(
            {
                "platform": "macos-arm64",
                "mode": "release",
                "resolution": "staged-local-hosted-pub (zero dependency_overrides, zero path deps)",
                "results": results,
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    print(f"Saved {OUT_JSON}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
