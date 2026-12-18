#!/usr/bin/env python3
"""Release-form package archive & 7-profile external consumer verifier.

Stages all 19 publishable Coim packages declared in
``tools/release/release_manifest.json`` into an isolated temporary directory
(removing ``resolution: workspace`` while preserving semantic constraints),
packs release ``.tar.gz`` archives, serves them over a local loopback
hosted-pub HTTP server (redirecting third-party dependencies to https://pub.dev),
and verifies 7 clean standalone Pure-Dart and Flutter consumer projects outside
the monorepo — including strict ``pubspec.lock`` forbidden-package assertions.

NOTE: This verifies release-form package archives against a staged local
hosted-pub endpoint; it is distinct from live ``pub.dev`` publication and
resolution. No external publishing is performed.
"""

from __future__ import annotations

import argparse
import hashlib
import http.server
import json
import os
from pathlib import Path
import re
import shutil
import socketserver
import subprocess
import tarfile
import tempfile
import threading
import yaml

REPO_ROOT = Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "release_manifest.json"
EXCLUDED_TOP_ENTRIES = {".dart_tool", "build", ".packages", "pubspec.lock", ".gitignore", ".DS_Store"}


def load_manifest() -> dict:
    with MANIFEST_PATH.open("r", encoding="utf-8") as f:
        return json.load(f)


def ordered_packages(manifest: dict) -> list[str]:
    result: list[str] = []
    seen: set[str] = set()
    for tier in manifest["publicationTiers"]:
        for pkg in tier["packages"]:
            if pkg not in seen:
                result.append(pkg)
                seen.add(pkg)
    declared = set(manifest["packages"].keys())
    if seen != declared:
        raise RuntimeError(f"Manifest tier mismatch: tiered={sorted(seen)} vs declared={sorted(declared)}")
    return result


def assert_no_path_deps(pkg: str, pubspec_data: dict) -> None:
    for section in ("dependencies", "dev_dependencies"):
        deps = pubspec_data.get(section) or {}
        if not isinstance(deps, dict):
            continue
        for dep_name, spec in deps.items():
            if isinstance(spec, dict) and "path" in spec:
                raise RuntimeError(f"Package {pkg} contains disallowed path dependency {dep_name!r} in {section}")
    if pubspec_data.get("dependency_overrides"):
        raise RuntimeError(f"Package {pkg} must not contain dependency_overrides in release manifest")


def stage_packages(manifest: dict, staging_root: Path) -> dict[str, dict]:
    common_files = manifest["requiredCommonFiles"]
    archives: dict[str, dict] = {}
    for pkg in ordered_packages(manifest):
        meta = manifest["packages"][pkg]
        src_dir = REPO_ROOT / meta["path"]
        dst_dir = staging_root / "packages" / pkg
        if dst_dir.exists():
            shutil.rmtree(dst_dir)
        dst_dir.mkdir(parents=True, exist_ok=True)

        for entry in sorted(os.listdir(src_dir)):
            if entry in EXCLUDED_TOP_ENTRIES:
                continue
            s = src_dir / entry
            d = dst_dir / entry
            if s.is_dir():
                shutil.copytree(
                    s,
                    d,
                    ignore=shutil.ignore_patterns(".dart_tool", "build", "*.DS_Store"),
                )
            else:
                shutil.copy2(s, d)

        pubspec_path = dst_dir / "pubspec.yaml"
        with pubspec_path.open("r", encoding="utf-8") as f:
            pubspec_data = yaml.safe_load(f)

        pubspec_data.pop("resolution", None)
        assert_no_path_deps(pkg, pubspec_data)

        expected_ver = str(meta["version"])
        actual_ver = str(pubspec_data["version"])
        if actual_ver != expected_ver:
            raise RuntimeError(f"Version mismatch for {pkg}: manifest={expected_ver} vs pubspec={actual_ver}")

        deps = pubspec_data.get("dependencies") or {}
        for dep_name, constraint in meta.get("internalDependencies", {}).items():
            if deps.get(dep_name) != constraint:
                raise RuntimeError(
                    f"Internal dependency mismatch for {pkg}.{dep_name}: "
                    f"manifest={constraint!r} vs pubspec={deps.get(dep_name)!r}"
                )

        with pubspec_path.open("w", encoding="utf-8") as f:
            yaml.safe_dump(pubspec_data, f, sort_keys=False)

        for req in common_files:
            if not (dst_dir / req).is_file():
                raise RuntimeError(f"Missing required release file {req} in {pkg}")
        for gen in meta.get("requiredGeneratedFiles", []):
            if not (dst_dir / gen).is_file():
                raise RuntimeError(f"Missing required generated file {gen} in {pkg}")

        archive_path = staging_root / f"{pkg}-{expected_ver}.tar.gz"
        with tarfile.open(archive_path, "w:gz") as tar:
            for root, dirs, files in os.walk(dst_dir):
                dirs.sort()
                for fname in sorted(files):
                    full = Path(root) / fname
                    rel = full.relative_to(dst_dir)
                    tar.add(full, arcname=rel.as_posix())

        raw_bytes = archive_path.read_bytes()
        sha256 = hashlib.sha256(raw_bytes).hexdigest()
        archives[pkg] = {
            "version": expected_ver,
            "pubspec": pubspec_data,
            "archive_path": archive_path,
            "archive_bytes": raw_bytes,
            "sha256": sha256,
        }
    return archives


def start_pub_server(archives: dict[str, dict]) -> http.server.HTTPServer:
    class Handler(http.server.BaseHTTPRequestHandler):
        def log_message(self, format: str, *args) -> None:
            return

        def _send_json(self, payload: dict) -> None:
            body = json.dumps(payload).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/vnd.pub.v2+json")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def _redirect_pubdev(self) -> None:
            self.send_response(302)
            self.send_header("Location", f"https://pub.dev{self.path}")
            self.end_headers()

        def do_GET(self) -> None:
            m_meta = re.fullmatch(r"/api/packages/([a-zA-Z0-9_]+)", self.path)
            if m_meta:
                pkg = m_meta.group(1)
                if pkg in archives:
                    info = archives[pkg]
                    ver = info["version"]
                    host = self.headers.get("Host", "127.0.0.1")
                    payload = {
                        "name": pkg,
                        "latest": {
                            "version": ver,
                            "pubspec": info["pubspec"],
                            "archive_url": f"http://{host}/packages/{pkg}/versions/{ver}.tar.gz",
                            "archive_sha256": info["sha256"],
                        },
                        "versions": [
                            {
                                "version": ver,
                                "pubspec": info["pubspec"],
                                "archive_url": f"http://{host}/packages/{pkg}/versions/{ver}.tar.gz",
                                "archive_sha256": info["sha256"],
                            }
                        ],
                    }
                    self._send_json(payload)
                    return
                self._redirect_pubdev()
                return

            m_dl = re.fullmatch(r"/packages/([a-zA-Z0-9_]+)/versions/([^/]+)\.tar\.gz", self.path)
            if m_dl:
                pkg, ver = m_dl.group(1), m_dl.group(2)
                if pkg in archives and archives[pkg]["version"] == ver:
                    body = archives[pkg]["archive_bytes"]
                    self.send_response(200)
                    self.send_header("Content-Type", "application/octet-stream")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                    return
            self._redirect_pubdev()

    class ReusableServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
        daemon_threads = True
        request_queue_size = 128

    srv = ReusableServer(("127.0.0.1", 0), Handler)
    threading.Thread(target=srv.serve_forever, daemon=True).start()
    return srv


def run_cmd(cmd: list[str], cwd: Path, env: dict[str, str]) -> None:
    print(f"\n>>> [{cwd.name}] {' '.join(cmd)}", flush=True)
    res = subprocess.run(cmd, cwd=str(cwd), env=env, text=True, capture_output=True)
    if res.stdout:
        print(res.stdout.rstrip())
    if res.stderr:
        print(res.stderr.rstrip())
    if res.returncode != 0:
        raise RuntimeError(f"Command failed ({res.returncode}): {' '.join(cmd)}")


def assert_lock_excludes(consumer_dir: Path, forbidden: list[str]) -> list[str]:
    lock_text = (consumer_dir / "pubspec.lock").read_text(encoding="utf-8")
    data = yaml.safe_load(lock_text)
    resolved = sorted((data.get("packages") or {}).keys())
    leaked = [p for p in forbidden if p in resolved]
    if leaked:
        raise RuntimeError(f"ISOLATION VIOLATION in {consumer_dir.name}: leaked {leaked}")
    return resolved


def run_verification(manifest: dict, work_dir: Path) -> None:
    staging_root = work_dir / "staged"
    staging_root.mkdir(parents=True, exist_ok=True)
    archives = stage_packages(manifest, staging_root)
    print(f"Staged {len(archives)} release archives successfully.")

    srv = start_pub_server(archives)
    port = srv.server_address[1]
    pub_cache = work_dir / "pub_cache"
    pub_cache.mkdir(parents=True, exist_ok=True)
    env = os.environ.copy()
    env["PUB_HOSTED_URL"] = f"http://127.0.0.1:{port}"
    env["PUB_CACHE"] = str(pub_cache)

    dart_sdk = manifest["sdkConstraints"]["dart"]
    flutter_sdk = manifest["sdkConstraints"]["flutter"]
    ver = manifest["releaseVersion"]

    consumers = [
        {
            "name": "consumer_01_pure_dart_bpmn_modeler",
            "kind": "dart",
            "deps": {"coim_bpmn_moddle": f"^{ver}", "coim_bpmn_modeler": f"^{ver}"},
            "forbidden": [
                "coim_erd_core", "coim_erd_modeler", "coim_collab_core", "coim_collab_server",
                "coim_bpmn_collab", "coim_erd_collab", "flutter",
            ],
            "test": """import 'package:coim_bpmn_moddle/coim_bpmn_moddle.dart';
import 'package:coim_bpmn_modeler/coim_bpmn_modeler.dart';
import 'package:test/test.dart';
void main() {
  test('pure-Dart BPMN modeler works standalone', () {
    expect(BpmnModdle.withZeebe().getPackages(), hasLength(7));
    final m = HeadlessBpmnModeler(profile: BpmnModdleProfile.zeebe)..createDiagram();
    expect(m.saveXmlSync().xml, contains('bpmn:process'));
    m.dispose();
  });
}""",
        },
        {
            "name": "consumer_02_bpmn_viewer_only",
            "kind": "flutter",
            "deps": {"coim_flutter_bpmnviewer": f"^{ver}"},
            "forbidden": [
                "coim_bpmn_modeler", "coim_diagram_core", "coim_diagram_flutter", "coim_feel",
                "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd",
                "coim_collab_core", "coim_collab_server", "coim_flutter_collab",
            ],
            "test": """import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('CoimBpmnViewer resolves cleanly', (t) async {
    const xml = '<?xml version="1.0"?><bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" id="D"><bpmn:process id="P"><bpmn:startEvent id="S"/></bpmn:process><bpmndi:BPMNDiagram id="BD"><bpmndi:BPMNPlane id="BP" bpmnElement="P"><bpmndi:BPMNShape id="S_di" bpmnElement="S"><dc:Bounds x="10" y="10" width="36" height="36"/></bpmndi:BPMNShape></bpmndi:BPMNPlane></bpmndi:BPMNDiagram></bpmn:definitions>';
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CoimBpmnViewer.xml(xml))));
    await t.pumpAndSettle();
    expect(find.byType(CoimBpmnViewer), findsOneWidget);
  });
}""",
        },
        {
            "name": "consumer_03_bpmn_full_sdk",
            "kind": "flutter",
            "deps": {"coim_flutter_bpmn": f"^{ver}"},
            "forbidden": [
                "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd",
                "coim_collab_core", "coim_collab_server", "coim_flutter_collab",
            ],
            "test": """import 'package:coim_flutter_bpmn/bpmn.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('CoimBpmnEditor resolves cleanly', (t) async {
    final c = CoimBpmnController()..createDiagram();
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: 900, height: 600, child: CoimBpmnEditor(controller: c)))));
    await t.pumpAndSettle();
    expect(find.byType(CoimBpmnEditor), findsOneWidget);
    c.dispose();
  });
}""",
        },
        {
            "name": "consumer_04_erd_viewer_only",
            "kind": "flutter",
            "deps": {"coim_flutter_erdviewer": f"^{ver}"},
            "forbidden": [
                "coim_erd_modeler", "coim_diagram_core", "coim_diagram_flutter",
                "coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler",
                "coim_flutter_bpmnviewer", "coim_flutter_bpmn", "coim_feel",
                "coim_collab_core", "coim_collab_server", "coim_flutter_collab",
            ],
            "test": """import 'package:coim_flutter_erdviewer/erdviewer.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('CoimErdViewer resolves cleanly', (t) async {
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: CoimErdViewer.sql('CREATE TABLE users (id BIGSERIAL PRIMARY KEY);'))));
    await t.pumpAndSettle();
    expect(find.byType(CoimErdViewer), findsOneWidget);
  });
}""",
        },
        {
            "name": "consumer_05_erd_full_sdk",
            "kind": "flutter",
            "deps": {"coim_flutter_erd": f"^{ver}"},
            "forbidden": [
                "coim_bpmn_moddle", "coim_bpmn_viewer_core", "coim_bpmn_modeler",
                "coim_flutter_bpmnviewer", "coim_flutter_bpmn", "coim_feel",
                "coim_collab_core", "coim_collab_server", "coim_flutter_collab",
            ],
            "test": """import 'package:coim_flutter_erd/erd.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  testWidgets('CoimErdEditor resolves cleanly', (t) async {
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
            "name": "consumer_06_collab_bpmn_sdk",
            "kind": "flutter",
            "deps": {
                "coim_flutter_bpmn": f"^{ver}",
                "coim_flutter_collab": f"^{ver}",
                "coim_bpmn_collab": f"^{ver}",
            },
            "forbidden": [
                "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd", "coim_erd_collab",
            ],
            "test": """import 'package:coim_bpmn_collab/coim_bpmn_collab.dart';
import 'package:coim_flutter_bpmn/bpmn.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('BPMN collab symbols resolve cleanly', () {
    expect(BpmnCollabAdapter, isNotNull);
    expect(CoimBpmnEditor, isNotNull);
    expect(CoimCollabPresencePainter, isNotNull);
  });
}""",
        },
        {
            "name": "consumer_07_live_readonly_bpmn_viewer",
            "kind": "flutter",
            "deps": {
                "coim_flutter_bpmnviewer": f"^{ver}",
                "coim_flutter_collab": f"^{ver}",
            },
            "forbidden": [
                "coim_bpmn_modeler", "coim_diagram_core", "coim_diagram_flutter", "coim_feel",
                "coim_erd_core", "coim_erd_modeler", "coim_flutter_erdviewer", "coim_flutter_erd",
                "coim_bpmn_collab", "coim_erd_collab",
            ],
            "test": """import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';
import 'package:coim_flutter_collab/coim_flutter_collab.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
  test('live read-only monitor has zero editor deps', () {
    expect(CoimBpmnViewer, isNotNull);
    expect(CoimCollabPresencePainter, isNotNull);
  });
}""",
        },
    ]

    try:
        for spec in consumers:
            cdir = work_dir / spec["name"]
            (cdir / "test").mkdir(parents=True, exist_ok=True)
            is_flutter = spec["kind"] == "flutter"
            dep_yaml = "\n".join(f"  {k}: {json.dumps(v)}" for k, v in spec["deps"].items())
            env_block = (
                f'  sdk: "{dart_sdk}"\n  flutter: "{flutter_sdk}"'
                if is_flutter
                else f'  sdk: "{dart_sdk}"'
            )
            fl_dep = "  flutter:\n    sdk: flutter\n" if is_flutter else ""
            dev_dep = "  flutter_test:\n    sdk: flutter" if is_flutter else "  test: ^1.25.0"
            (cdir / "pubspec.yaml").write_text(
                f"""name: {spec['name']}
publish_to: none
environment:
{env_block}
dependencies:
{fl_dep}{dep_yaml}
dev_dependencies:
{dev_dep}
""",
                encoding="utf-8",
            )
            (cdir / "test" / "consumer_test.dart").write_text(spec["test"] + "\n", encoding="utf-8")
            tool = "flutter" if is_flutter else "dart"
            run_cmd([tool, "pub", "get"], cdir, env)
            resolved = assert_lock_excludes(cdir, spec["forbidden"])
            print(f"PASS isolation for {spec['name']}: {len([p for p in resolved if p.startswith('coim_')])} coim_* pkgs, 0 forbidden leaked.")
            run_cmd([tool, "analyze"], cdir, env)
            run_cmd([tool, "test", "-r", "compact"], cdir, env)

        print("\nRELEASE_CONSUMER_VERIFICATION_PASS (7/7 isolated consumers)")
    finally:
        srv.shutdown()


def main() -> None:
    parser = argparse.ArgumentParser(description="Verify release-form archives and 7 isolated external consumers.")
    parser.add_argument("--work-dir", type=Path, help="Optional explicit staging directory.")
    parser.add_argument("--keep-artifacts", action="store_true", help="Preserve staging directory after run.")
    args = parser.parse_args()

    manifest = load_manifest()
    if args.work_dir is not None:
        args.work_dir.mkdir(parents=True, exist_ok=True)
        try:
            run_verification(manifest, args.work_dir.resolve())
        finally:
            if not args.keep_artifacts and args.work_dir.exists():
                shutil.rmtree(args.work_dir)
    else:
        tmp = Path(tempfile.mkdtemp(prefix="coim_release_verify_"))
        try:
            run_verification(manifest, tmp)
        finally:
            if not args.keep_artifacts and tmp.exists():
                shutil.rmtree(tmp)
            else:
                print(f"Kept artifacts at: {tmp}")


if __name__ == "__main__":
    main()
