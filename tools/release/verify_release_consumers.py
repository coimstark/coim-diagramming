#!/usr/bin/env python3
"""Release-form package archive & standalone external consumer verifier.

Stages all publishable packages declared in ``tools/release/release_manifest.json``
into an isolated temporary directory (removing ``resolution: workspace`` while
keeping real semantic version constraints), packs release ``.tar.gz`` archives,
verifies required files and zero ``path:`` dependencies, serves them over a
local loopback hosted-pub HTTP server (redirecting third-party dependencies to
https://pub.dev), and verifies clean standalone Pure-Dart and Flutter consumer
projects outside the monorepo.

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
    overrides = pubspec_data.get("dependency_overrides")
    if overrides:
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

        for gen_rel in meta.get("requiredGeneratedFiles", []):
            if not (dst_dir / gen_rel).is_file():
                raise RuntimeError(f"Missing required generated file {gen_rel} in {pkg}")

        tgz_path = staging_root / f"{pkg}-{expected_ver}.tar.gz"
        with tarfile.open(tgz_path, "w:gz") as tar:
            for root, _, files in sorted(os.walk(dst_dir)):
                for fn in sorted(files):
                    full = Path(root) / fn
                    rel = full.relative_to(dst_dir)
                    tar.add(full, arcname=str(rel))

        data = tgz_path.read_bytes()
        sha256 = hashlib.sha256(data).hexdigest()
        archives[pkg] = {
            "version": expected_ver,
            "pubspec": pubspec_data,
            "bytes": data,
            "sha256": sha256,
        }
        print(f"Staged {pkg}@{expected_ver}: {len(data):>7} B  sha256={sha256[:16]}")
    return archives


def start_pub_server(archives: dict[str, dict]):
    class Handler(http.server.BaseHTTPRequestHandler):
        protocol_version = "HTTP/1.1"

        def log_message(self, format, *args):
            pass

        def _redirect_pubdev(self):
            self.close_connection = True
            self.send_response(302)
            self.send_header("Connection", "close")
            self.send_header("Content-Length", "0")
            self.send_header("Location", f"https://pub.dev{self.path}")
            self.end_headers()

        def do_GET(self):
            self.close_connection = True
            if self.path.startswith("/api/packages/"):
                rest = self.path[len("/api/packages/"):].strip("/")
                if rest in archives and "/" not in rest:
                    info = archives[rest]
                    port = self.server.server_address[1]
                    ver_entry = {
                        "version": info["version"],
                        "archive_url": f"http://127.0.0.1:{port}/packages/{rest}/versions/{info['version']}.tar.gz",
                        "archive_sha256": info["sha256"],
                        "pubspec": info["pubspec"],
                    }
                    payload = json.dumps({
                        "name": rest,
                        "latest": ver_entry,
                        "versions": [ver_entry],
                    }).encode("utf-8")
                    self.send_response(200)
                    self.send_header("Connection", "close")
                    self.send_header("Content-Type", "application/vnd.pub.v2+json")
                    self.send_header("Content-Length", str(len(payload)))
                    self.end_headers()
                    self.wfile.write(payload)
                    return
                self._redirect_pubdev()
                return

            if self.path.startswith("/packages/"):
                parts = self.path.strip("/").split("/")
                if len(parts) == 4 and parts[1] in archives and parts[3].endswith(".tar.gz"):
                    data = archives[parts[1]]["bytes"]
                    self.send_response(200)
                    self.send_header("Connection", "close")
                    self.send_header("Content-Type", "application/octet-stream")
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return

            self._redirect_pubdev()

    class ReusableServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
        daemon_threads = True
        request_queue_size = 128

    srv = ReusableServer(("127.0.0.1", 0), Handler)
    t = threading.Thread(target=srv.serve_forever, daemon=True)
    t.start()
    return srv


def run_cmd(cmd: list[str], cwd: Path, env: dict[str, str]) -> None:
    print(f"\n>>> [{cwd.name}] {' '.join(cmd)}")
    res = subprocess.run(cmd, cwd=str(cwd), env=env, text=True, capture_output=True)
    if res.stdout:
        print(res.stdout.rstrip())
    if res.stderr:
        print(res.stderr.rstrip())
    if res.returncode != 0:
        raise RuntimeError(f"Command failed ({res.returncode}): {' '.join(cmd)}")


def run_verification(manifest: dict, work_dir: Path) -> None:
    staging_root = work_dir / "staged"
    staging_root.mkdir(parents=True, exist_ok=True)
    archives = stage_packages(manifest, staging_root)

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

    try:
        # 1. Pure-Dart external consumer
        dart_consumer = work_dir / "pure_dart_consumer"
        (dart_consumer / "test").mkdir(parents=True, exist_ok=True)
        (dart_consumer / "pubspec.yaml").write_text(
            f"""name: external_pure_dart_consumer
publish_to: none
environment:
  sdk: "{dart_sdk}"
dependencies:
  bpmn_moddle: ^{ver}
  bpmn_modeler: ^{ver}
dev_dependencies:
  test: ^1.25.0
""",
            encoding="utf-8",
        )
        (dart_consumer / "test" / "consumer_test.dart").write_text(
            """import 'package:bpmn_moddle/bpmn_moddle.dart';
import 'package:bpmn_modeler/bpmn_modeler.dart';
import 'package:test/test.dart';

void main() {
  test('external pure-Dart consumer exercises public APIs without workspace', () async {
    final moddle = BpmnModdle.withZeebe();
    expect(moddle.getPackages(), hasLength(7));

    final modeler = HeadlessBpmnModeler(profile: BpmnModdleProfile.zeebe);
    modeler.createDiagram();
    final exported = await modeler.saveXml();
    expect(exported.xml, contains('bpmn:process'));

    modeler.createChoreographyDiagram();
    final svg = const BpmnSvgExporter().export(modeler);
    expect(svg, contains('<svg'));

    final feel = FeelParser.parse('= orderTotal > 100 and region = "APAC"');
    expect(feel.isValid, isTrue);

    final sim = BpmnTokenSimulator(modeler);
    expect(sim.snapshot.activeElementIds, isEmpty);

    final templates = ElementTemplateRegistry();
    templates.registerJson('''[{"id":"t1","name":"T1","appliesTo":["bpmn:Task"],"properties":[]}]''');
    expect(templates.latestTemplates, hasLength(1));

    modeler.dispose();
  });
}
""",
            encoding="utf-8",
        )
        run_cmd(["dart", "pub", "get"], dart_consumer, env)
        run_cmd(["dart", "analyze"], dart_consumer, env)
        run_cmd(["dart", "test", "-r", "expanded"], dart_consumer, env)

        # 2. Flutter external consumer
        fl_consumer = work_dir / "flutter_consumer"
        (fl_consumer / "test").mkdir(parents=True, exist_ok=True)
        (fl_consumer / "pubspec.yaml").write_text(
            f"""name: external_flutter_consumer
publish_to: none
environment:
  sdk: "{dart_sdk}"
  flutter: "{flutter_sdk}"
dependencies:
  flutter:
    sdk: flutter
  bpmn_flutter: ^{ver}
dev_dependencies:
  flutter_test:
    sdk: flutter
""",
            encoding="utf-8",
        )
        (fl_consumer / "test" / "consumer_widget_test.dart").write_text(
            """import 'package:bpmn_flutter/bpmn_flutter.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('external Flutter consumer mounts BpmnModeler via release package', (tester) async {
    final controller = BpmnModelerController();
    controller.createDiagram();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 900,
            height: 600,
            child: BpmnModeler(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BpmnModeler), findsOneWidget);
    final xml = controller.saveXmlSync().xml;
    expect(xml, contains('StartEvent_1'));
    controller.dispose();
  });
}
""",
            encoding="utf-8",
        )
        run_cmd(["flutter", "pub", "get"], fl_consumer, env)
        run_cmd(["flutter", "analyze"], fl_consumer, env)
        run_cmd(["flutter", "test", "-r", "expanded"], fl_consumer, env)

        print("\nRELEASE_CONSUMER_VERIFICATION_PASS")
    finally:
        srv.shutdown()


def main() -> None:
    parser = argparse.ArgumentParser(description="Verify release-form archives and external consumers.")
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
        tmp = Path(tempfile.mkdtemp(prefix="bpmn_dart_release_verify_"))
        try:
            run_verification(manifest, tmp)
        finally:
            if not args.keep_artifacts and tmp.exists():
                shutil.rmtree(tmp)
            else:
                print(f"Kept artifacts at: {tmp}")


if __name__ == "__main__":
    main()
