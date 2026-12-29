#!/usr/bin/env python3
"""Measure how much compiled code the SDK adds to a macOS arm64 release app.

Builds an empty app, an app with the BPMN viewer, and an app with the BPMN
editor from the same archives that are published. Each build is deleted after
it is measured.
"""

from __future__ import annotations

import json
import pathlib
import shutil
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "release"))
from verify_consumer import CORE, FLUTTER, run, unpack_archive, write_project  # noqa: E402

XML = (
    '<?xml version="1.0"?><bpmn:definitions xmlns:bpmn="http://www.omg.org/spec/BPMN/20100524/MODEL" '
    'xmlns:bpmndi="http://www.omg.org/spec/BPMN/20100524/DI" xmlns:dc="http://www.omg.org/spec/DD/20100524/DC" '
    'id="D1"><bpmn:process id="P1"><bpmn:startEvent id="S1"/></bpmn:process><bpmndi:BPMNDiagram id="BD1">'
    '<bpmndi:BPMNPlane id="BP1" bpmnElement="P1"><bpmndi:BPMNShape id="S1_di" bpmnElement="S1">'
    '<dc:Bounds x="100" y="100" width="36" height="36"/></bpmndi:BPMNShape></bpmndi:BPMNPlane>'
    "</bpmndi:BPMNDiagram></bpmn:definitions>"
)
APPS = {
    "empty": ("", "Center(child: Text('Baseline'))"),
    "bpmn_viewer": ("bpmn_viewer", f"CoimBpmnViewer.xml('{XML}')"),
    "bpmn_editor": ("bpmn_editor", "CoimBpmnEditor.blank()"),
}


def main() -> None:
    sizes: dict[str, int] = {}
    with tempfile.TemporaryDirectory(prefix="coim_footprint_") as name:
        temp = pathlib.Path(name).resolve()
        archives = temp / "archives"
        archives.mkdir()
        for package in (CORE, FLUTTER):
            unpack_archive(package, archives / package)
        for label, (library, widget) in APPS.items():
            app = temp / f"coim_{label}"
            run("flutter", "create", "--platforms=macos", "--no-pub", app.name, cwd=temp)
            write_project(app, FLUTTER, "0.2.0", archives)
            shutil.rmtree(app / "test")
            source = f"import 'package:{FLUTTER}/{library}.dart';\n" if library else ""
            source += "import 'package:flutter/material.dart';\n"
            source += f"void main() => runApp(const MaterialApp(home: Scaffold(body: {widget})));\n"
            (app / "lib" / "main.dart").write_text(source)
            run("flutter", "build", "macos", "--release", cwd=app)
            products = app / "build/macos/Build/Products/Release"
            binary = next(products.glob("*.app")) / "Contents/Frameworks/App.framework/App"
            sizes[label] = binary.stat().st_size
            added = (sizes[label] - sizes["empty"]) / 1048576
            print(f"{label}: {sizes[label] / 1048576:.2f} MiB ({added:+.2f})", flush=True)
            shutil.rmtree(app)
    result = {"platform": "macos-arm64", "mode": "release", "compiledCodeBytes": sizes}
    (ROOT / "website" / "src" / "footprint.json").write_text(json.dumps(result, indent=2) + "\n")


if __name__ == "__main__":
    main()
