#!/usr/bin/env python3
"""Install the SDK in clean projects outside this repository and use it.

By default the projects use the archives that would be uploaded to pub.dev.
With --from-pub VERSION they use the published packages.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import pathlib
import shutil
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
CORE, FLUTTER = "coim_diagram_core", "coim_diagram_flutter"
DOMAINS = ("bpmn", "erd", "dmn", "cmmn", "uml", "flowchart", "mindmap", "workflow")
CLASSES = {"mindmap": "MindMap"}


def run(*command: str, cwd: pathlib.Path) -> str:
    result = subprocess.run(command, cwd=cwd, text=True, capture_output=True)
    if result.returncode != 0:
        raise SystemExit(f"$ {' '.join(command)}\n{result.stdout}{result.stderr}")
    return result.stdout


def unpack_archive(package: str, target: pathlib.Path) -> None:
    archive = target.with_suffix(".tar.gz")
    run("dart", "pub", "publish", f"--to-archive={archive}", cwd=ROOT / "packages" / package)
    target.mkdir()
    run("tar", "-xzf", str(archive), "-C", str(target), cwd=target)


def write_project(path: pathlib.Path, package: str, version: str, archives: pathlib.Path | None) -> None:
    """Writes a pubspec whose only Coim dependency is [package]."""
    flutter = package == FLUTTER
    pubspec = f"name: {path.name}\npublish_to: none\nenvironment:\n  sdk: ^3.14.0\ndependencies:\n"
    pubspec += f"  {package}: ^{version}\n"
    if flutter:
        pubspec += "  flutter:\n    sdk: flutter\ndev_dependencies:\n  flutter_test:\n    sdk: flutter\n"
        pubspec += "flutter:\n  uses-material-design: true\n"
    if archives:
        names = (CORE, FLUTTER) if flutter else (CORE,)
        pubspec += "dependency_overrides:\n"
        pubspec += "".join(f"  {name}:\n    path: {archives / name}\n" for name in names)
    path.mkdir(parents=True, exist_ok=True)
    (path / "pubspec.yaml").write_text(pubspec)


def widget_test() -> str:
    """A test that shows a blank editor and a viewer for every domain."""
    imports = "".join(f"import 'package:{FLUTTER}/{d}_editor.dart';\n" for d in DOMAINS)
    imports += "".join(f"import 'package:{FLUTTER}/{d}_collab.dart';\n" for d in DOMAINS)
    names = [CLASSES.get(d, d.capitalize()) for d in DOMAINS]
    editors = "".join(f"    '{n}': const Coim{n}Editor.blank(),\n" for n in names)
    validators = "".join(f"    const {n}CollabValidator(),\n" for n in names)
    return f"""{imports}
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {{
  final editors = <String, Widget>{{
{editors}  }};
  for (final MapEntry(key: name, value: editor) in editors.entries) {{
    testWidgets('$name editor opens', (tester) async {{
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: editor)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byWidget(editor), findsOneWidget);
    }});
  }}
  test('every domain has a collaboration validator', () {{
    expect(<CollabDomainValidator>[
{validators}    ], hasLength(8));
  }});
}}
"""


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--from-pub", metavar="VERSION")
    options = parser.parse_args()

    with tempfile.TemporaryDirectory(prefix="coim_consumer_") as name:
        temp = pathlib.Path(name).resolve()
        archives = None
        version = options.from_pub
        if not version:
            archives = temp / "archives"
            archives.mkdir()
            for package in (CORE, FLUTTER):
                unpack_archive(package, archives / package)
            pubspec = (archives / FLUTTER / "pubspec.yaml").read_text()
            version = next(l.split()[1] for l in pubspec.splitlines() if l.startswith("version:"))

        tool = temp / "coim_consumer_tool"
        write_project(tool, CORE, version, archives)
        shutil.copytree(ROOT / "packages" / CORE / "example", tool / "bin")
        run("dart", "pub", "get", cwd=tool)
        run("dart", "analyze", "--fatal-infos", cwd=tool)
        with concurrent.futures.ThreadPoolExecutor(4) as pool:
            examples = sorted((tool / "bin").glob("*.dart"))
            list(pool.map(lambda e: run("dart", str(e), cwd=tool), examples))
        print(f"Pure Dart project: analyzed and ran every example of {CORE}.")

        app = temp / "coim_consumer_app"
        write_project(app, FLUTTER, version, archives)
        shutil.copytree(ROOT / "packages" / FLUTTER / "example", app / "lib")
        (app / "test").mkdir()
        (app / "test" / "domains_test.dart").write_text(widget_test())
        run("flutter", "pub", "get", cwd=app)
        lock = (app / "pubspec.lock").read_text()
        coim = sorted({l.strip(" :") for l in lock.splitlines() if l.startswith("  coim_")})
        if coim != [CORE, FLUTTER]:
            raise SystemExit(f"Unexpected Coim packages: {coim}")
        run("flutter", "analyze", "--no-pub", cwd=app)
        run("flutter", "test", "--no-pub", cwd=app)
        print(f"Flutter app: analyzed every example and opened all eight editors with {coim}.")


if __name__ == "__main__":
    main()
