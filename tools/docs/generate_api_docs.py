#!/usr/bin/env python3
"""Generates real `dart doc` HTML API reference for all 19 Coim packages into
`website/public/api/<pkg>/` and writes `website/public/api/index.json`.

Usage:
  python3 tools/docs/generate_api_docs.py
  python3 tools/docs/generate_api_docs.py --packages coim_diagram_scene coim_bpmn_moddle
  python3 tools/docs/generate_api_docs.py --catalog-only
"""

from __future__ import annotations

import argparse
import json
import pathlib
import shutil
import subprocess
import sys

try:
    import yaml
except ImportError:
    yaml = None  # type: ignore[assignment]

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "release_manifest.json"
OUT_ROOT = REPO_ROOT / "website" / "public" / "api"
CATALOG_PATH = REPO_ROOT / "website" / "src" / "api_data.json"


def export_catalog() -> int:
    """Export a compact, deterministic catalog from website/public/api/ into website/src/api_data.json."""
    index_path = OUT_ROOT / "index.json"
    if not index_path.is_file():
        sys.stderr.write(f"Missing {index_path}; run without --catalog-only first.\n")
        return 1

    manifest = json.loads(index_path.read_text(encoding="utf-8"))
    packages_out: list[dict[str, object]] = []
    for p in manifest["packages"]:
        name = str(p["name"])
        pkg_index_path = OUT_ROOT / name / "index.json"
        if not pkg_index_path.is_file():
            sys.stderr.write(f"Missing dartdoc index for {name}: {pkg_index_path}\n")
            return 1
        entries = json.loads(pkg_index_path.read_text(encoding="utf-8"))
        libs = [
            {"name": str(e["name"]), "desc": str(e.get("desc") or "").strip()}
            for e in entries
            if isinstance(e, dict) and e.get("kind") == 9
        ]
        libs.sort(key=lambda item: item["name"])

        members_by_owner: dict[str, list[str]] = {}
        for e in entries:
            if not isinstance(e, dict):
                continue
            enc = e.get("enclosedBy") or {}
            if isinstance(enc, dict) and enc.get("kind") != 9 and enc.get("name"):
                members_by_owner.setdefault(str(enc["name"]), []).append(str(e["name"]))

        top_symbols: list[dict[str, object]] = []
        for e in entries:
            if not isinstance(e, dict):
                continue
            enc = e.get("enclosedBy") or {}
            if isinstance(enc, dict) and enc.get("kind") == 9:
                sym_name = str(e["name"])
                all_members = sorted(set(members_by_owner.get(sym_name, [])))
                top_symbols.append(
                    {
                        "name": sym_name,
                        "kind": int(e.get("kind", 0)),
                        "lib": str(enc.get("name", "")),
                        "href": str(e.get("href", "")),
                        "desc": str(e.get("desc") or "").strip(),
                        "members": all_members[:24],
                        "memberCount": len(all_members),
                    }
                )
        top_symbols.sort(key=lambda s: (int(s["kind"]), str(s["name"])))

        packages_out.append(
            {
                "name": name,
                "version": str(p["version"]),
                "tier": int(p["tier"]),
                "kind": str(p["kind"]),
                "description": str(p["description"]),
                "libraryCount": int(p["libraryCount"]),
                "symbolCount": int(p["symbolCount"]),
                "libraries": libs,
                "types": top_symbols,
            }
        )

    packages_out.sort(key=lambda e: (int(e["tier"]), str(e["name"])))
    catalog = {
        "brand": manifest.get("brand", "Coim"),
        "version": manifest["version"],
        "packageCount": len(packages_out),
        "packages": packages_out,
    }
    CATALOG_PATH.parent.mkdir(parents=True, exist_ok=True)
    blob = json.dumps(catalog, separators=(",", ":")) + "\n"
    CATALOG_PATH.write_text(blob, encoding="utf-8")
    print(f"API_CATALOG_PASS ({len(packages_out)} packages, {len(blob)} bytes) -> {CATALOG_PATH}")
    return 0


def _read_description(pkg_dir: pathlib.Path) -> str:
    pubspec = pkg_dir / "pubspec.yaml"
    if yaml is not None:
        data = yaml.safe_load(pubspec.read_text(encoding="utf-8"))
        return str(data.get("description", "")).strip()
    for line in pubspec.read_text(encoding="utf-8").splitlines():
        if line.startswith("description:"):
            return line.split(":", 1)[1].strip().strip('"').strip("'")
    return ""


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--packages", nargs="*", help="Subset of package names to generate.")
    parser.add_argument(
        "--catalog-only",
        action="store_true",
        help="Export website/src/api_data.json from existing website/public/api/ indices without rerunning dart doc.",
    )
    args = parser.parse_args()

    if args.catalog_only:
        return export_catalog()

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    tier_by_pkg: dict[str, int] = {}
    ordered_pkgs: list[str] = []
    for tier in manifest["publicationTiers"]:
        t_num = int(tier["tier"])
        for pkg in tier["packages"]:
            tier_by_pkg[pkg] = t_num
            ordered_pkgs.append(pkg)

    targets = args.packages if args.packages else ordered_pkgs
    OUT_ROOT.mkdir(parents=True, exist_ok=True)
    index_entries: list[dict[str, object]] = []

    failures: list[str] = []
    for pkg in targets:
        meta = manifest["packages"][pkg]
        pkg_dir = REPO_ROOT / meta["path"]
        out_dir = OUT_ROOT / pkg
        if out_dir.exists():
            shutil.rmtree(out_dir)

        print(f"=== dart doc: {pkg} (tier {tier_by_pkg[pkg]}) ===", flush=True)
        cmd = [
            "dart",
            "doc",
            "--output",
            str(out_dir),
            "--validate-links",
        ]
        res = subprocess.run(cmd, cwd=str(pkg_dir), text=True, capture_output=True)
        if res.returncode != 0:
            # Retry without --validate-links if cross-package doc comment refs triggered warnings
            if "--validate-links" in cmd and out_dir.exists():
                shutil.rmtree(out_dir)
            print(f"  Retrying {pkg} without --validate-links...", flush=True)
            res = subprocess.run(
                ["dart", "doc", "--output", str(out_dir)],
                cwd=str(pkg_dir),
                text=True,
                capture_output=True,
            )

        index_html = out_dir / "index.html"
        if res.returncode != 0 or not index_html.is_file():
            failures.append(pkg)
            sys.stderr.write(f"FAILED {pkg}:\n{res.stdout[-600:]}\n{res.stderr[-600:]}\n")
            continue

        # Count libraries (kind == 9) and total documented entries from Dart 3.14 index.json
        idx_json_path = out_dir / "index.json"
        lib_count = 0
        sym_count = 0
        if idx_json_path.is_file():
            try:
                idx_data = json.loads(idx_json_path.read_text(encoding="utf-8"))
                if isinstance(idx_data, list):
                    sym_count = len(idx_data)
                    lib_count = sum(1 for item in idx_data if isinstance(item, dict) and item.get("kind") == 9)
            except Exception:
                pass
        index_entries.append(
            {
                "name": pkg,
                "version": meta["version"],
                "tier": tier_by_pkg[pkg],
                "kind": meta["kind"],
                "description": _read_description(pkg_dir),
                "libraryCount": lib_count,
                "symbolCount": sym_count,
                "url": f"/api/{pkg}/index.html",
            }
        )
        print(f"  OK {pkg}: {lib_count} libraries, {sym_count} symbols -> {out_dir}", flush=True)

    # Sort deterministically by tier then name
    index_entries.sort(key=lambda e: (int(e["tier"]), str(e["name"])))
    manifest_out = {
        "brand": manifest["brand"],
        "version": manifest["releaseVersion"],
        "packageCount": len(index_entries),
        "packages": index_entries,
    }
    (OUT_ROOT / "index.json").write_text(json.dumps(manifest_out, indent=2) + "\n", encoding="utf-8")

    if failures:
        sys.stderr.write(f"\nAPI doc generation FAILED for: {failures}\n")
        return 1
    if not args.packages:
        rc = export_catalog()
        if rc != 0:
            return rc
    print(f"\nAPI_DOCS_PASS ({len(index_entries)} packages)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
