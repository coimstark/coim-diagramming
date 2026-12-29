#!/usr/bin/env python3
"""Check which code each public library can reach through imports and exports.

Keeps the core free of Flutter, viewers free of editing code, collaboration
optional, and the eight diagram domains independent of each other.
"""

from __future__ import annotations

import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
PACKAGES = ROOT / "packages"
CORE = PACKAGES / "coim_diagram_core" / "lib"
FLUTTER = PACKAGES / "coim_diagram_flutter" / "lib"
SERVER = PACKAGES / "coim_collab_server" / "lib"
DOMAINS = ("bpmn", "erd", "dmn", "cmmn", "uml", "flowchart", "mindmap", "workflow")
BANNED = re.compile(r"dart:(html|js|js_util|js_interop|ffi)$|package:.*webview")
UI = re.compile(r"dart:ui$|package:flutter/")
DIRECTIVE = re.compile(r"^\s*(?:import|export|part)\s+(?!of\b)([^;]+);", re.M)


def uris(path: pathlib.Path) -> list[str]:
    source = path.read_text(encoding="utf-8")
    return [u for d in DIRECTIVE.findall(source) for u in re.findall(r"'([^']+)'", d)]


def reach(entry: pathlib.Path) -> tuple[set[str], set[str]]:
    """Returns the internal features and external URIs reachable from [entry]."""
    seen: set[pathlib.Path] = set()
    external: set[str] = set()
    queue = [entry]
    while queue:
        path = queue.pop()
        if path in seen:
            continue
        seen.add(path)
        for uri in uris(path):
            match = re.match(r"package:(coim_\w+)/(.+)", uri)
            if match:
                queue.append(PACKAGES / match[1] / "lib" / match[2])
            elif re.match(r"\w+:", uri):
                external.add(uri)
            else:
                queue.append((path.parent / uri).resolve())
    features: set[str] = set()
    for path in seen:
        parts = path.relative_to(PACKAGES).with_suffix("").parts
        if len(parts) < 4 or parts[2] != "src":
            continue
        area = parts[3:5] if parts[3] in DOMAINS else parts[3:4]
        features.update(area)
    return features, external


def allowed(entry: str) -> set[str]:
    shared = {"scene", "json_document", "viewer", "model"}
    if entry == "feel":
        return {"feel"}
    if entry in ("scene", "diagram_viewer"):
        return {"scene", "viewer"}
    if entry in ("coim_diagram_core", "coim_diagram_flutter"):
        return {"scene", "viewer", "editing", "editor"}
    if entry == "collab":
        return {"scene", "viewer", "collab"}
    domain, _, kind = entry.partition("_")
    result = shared | {domain} | ({"metamodel"} if domain == "bpmn" else set())
    if kind in ("editing", "editor", "collab"):
        result |= {"editing", "editor"}
        if domain in ("bpmn", "dmn"):
            result.add("feel")
    if kind == "collab":
        result.add("collab")
    return result


def main() -> int:
    problems: list[str] = []
    entries = sorted(CORE.glob("*.dart")) + sorted(FLUTTER.glob("*.dart"))
    for entry in entries:
        name = str(entry.relative_to(PACKAGES))
        features, external = reach(entry)
        for extra in sorted(features - allowed(entry.stem)):
            problems.append(f"{name} must not reach '{extra}'")
        banned = {u for u in external if BANNED.search(u)}
        if entry.parent == CORE:
            banned |= {u for u in external if UI.search(u)}
        problems += [f"{name} must not import {u}" for u in sorted(banned)]
    for entry in sorted(SERVER.glob("*.dart")) + sorted((SERVER.parent / "bin").glob("*.dart")):
        _, external = reach(entry)
        problems += [
            f"{entry.relative_to(PACKAGES)} must not import {u}"
            for u in sorted(external)
            if UI.search(u) or BANNED.search(u)
        ]
    if len(entries) != 56:
        problems.append(f"expected 56 public libraries, found {len(entries)}")
    print("\n".join(problems) or f"Import isolation holds for {len(entries)} public libraries.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
