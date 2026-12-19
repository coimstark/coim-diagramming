#!/usr/bin/env python3
"""Generates a compact, deterministic `api_data.json` catalog across all 49 Coim
packages from real `dart doc` output and syncs per-package publication status
into `website/src/release_status.json`.

Raw multi-page HTML is generated into a temporary directory and cleaned up
automatically so the repository stays lean (zero oversized HTML output).

Usage:
  python3 tools/docs/generate_api_docs.py
  python3 tools/docs/generate_api_docs.py --packages coim_flutter_dmn coim_dmn_core
  python3 tools/docs/generate_api_docs.py --status-only
"""

from __future__ import annotations

import argparse
import concurrent.futures
import json
import pathlib
import shutil
import subprocess
import sys
import tempfile

try:
    import yaml
except ImportError:
    yaml = None  # type: ignore[assignment]

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
ECOSYSTEM_MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "ecosystem_manifest.json"
LEDGER_PATH = REPO_ROOT / "tools" / "release" / "publication_ledger.json"
CATALOG_PATH = REPO_ROOT / "website" / "src" / "api_data.json"
RELEASE_STATUS_PATH = REPO_ROOT / "website" / "src" / "release_status.json"
LEGACY_OUT_ROOT = REPO_ROOT / "website" / "public" / "api"


def _read_description(pkg_dir: pathlib.Path, fallback: str) -> str:
    pubspec = pkg_dir / "pubspec.yaml"
    if pubspec.is_file():
        if yaml is not None:
            data = yaml.safe_load(pubspec.read_text(encoding="utf-8"))
            if isinstance(data, dict) and data.get("description"):
                return str(data["description"]).strip()
        for line in pubspec.read_text(encoding="utf-8").splitlines():
            if line.startswith("description:"):
                return line.split(":", 1)[1].strip().strip('"').strip("'")
    return fallback


def _build_package_status_map(manifest: dict, ledger: dict) -> dict[str, dict[str, object]]:
    ledger_pkgs = ledger.get("packages", {})
    status_map: dict[str, dict[str, object]] = {}
    for name, meta in sorted(manifest["packages"].items()):
        led = ledger_pkgs.get(name) or {}
        led_status = str(led.get("status") or "")
        is_live = led_status.startswith("published_")
        live_ver = str(led["version"]) if is_live and led.get("version") else None
        raw_status = str(meta.get("pubDevStatus") or "workspace_unpublished")
        if is_live:
            bucket = "live"
        elif raw_status.startswith("queued_"):
            bucket = "queued"
        else:
            bucket = "preview"
        status_map[name] = {
            "workspaceVersion": str(meta["version"]),
            "liveVersion": live_ver,
            "availability": bucket,
            "pubDevStatus": raw_status,
            "publisher": led.get("publisher"),
            "tier": _tier_for(manifest, name),
            "domain": str(meta.get("domain") or "foundation"),
            "kind": str(meta.get("kind") or "dart"),
            "pendingTransfer": led_status == "published_pending_transfer",
        }
    return status_map


def _tier_for(manifest: dict, pkg_name: str) -> int:
    for tier in manifest["publicationTiers"]:
        if pkg_name in tier["packages"]:
            return int(tier["tier"])
    return 4


def sync_release_status(manifest: dict, ledger: dict) -> dict[str, dict[str, object]]:
    existing: dict[str, object] = {}
    if RELEASE_STATUS_PATH.is_file():
        existing = json.loads(RELEASE_STATUS_PATH.read_text(encoding="utf-8"))
    pkg_status = _build_package_status_map(manifest, ledger)
    live_count = sum(1 for v in pkg_status.values() if v["availability"] == "live")
    queued_count = sum(1 for v in pkg_status.values() if v["availability"] == "queued")
    preview_count = sum(1 for v in pkg_status.values() if v["availability"] == "preview")
    updated = {
        "publishedToPubDev": live_count == len(pkg_status),
        "liveCount": live_count,
        "queuedCount": queued_count,
        "previewCount": preview_count,
        "packageCount": len(pkg_status),
        "snapshotRefForPending010": manifest.get("snapshotRefForPending010", "22d1d50"),
        "releasePublished": bool(existing.get("releasePublished", True)),
        "checksumsUrl": existing.get(
            "checksumsUrl",
            "https://github.com/coimstark/coim-diagramming/releases/download/coim-ecosystem-v0.1.0/SHA256SUMS.txt",
        ),
        "artifacts": existing.get("artifacts", []),
        "packages": pkg_status,
    }
    RELEASE_STATUS_PATH.write_text(json.dumps(updated, indent=2) + "\n", encoding="utf-8")
    print(
        f"RELEASE_STATUS_SYNCED (total={len(pkg_status)}, live={live_count}, "
        f"queued={queued_count}, preview={preview_count}) -> {RELEASE_STATUS_PATH}"
    )
    return pkg_status


def _extract_pkg_entry(
    pkg: str,
    meta: dict,
    tier: int,
    status_info: dict[str, object],
    doc_dir: pathlib.Path,
) -> dict[str, object]:
    idx_path = doc_dir / "index.json"
    entries = json.loads(idx_path.read_text(encoding="utf-8"))
    libs = [
        {"name": str(e["name"]), "desc": str(e.get("desc") or "").strip()[:200]}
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
            raw_desc = " ".join(str(e.get("desc") or "").split())
            if len(raw_desc) > 220:
                raw_desc = raw_desc[:217].rstrip() + "..."
            top_symbols.append(
                {
                    "name": sym_name,
                    "kind": int(e.get("kind", 0)),
                    "lib": str(enc.get("name", "")),
                    "href": str(e.get("href", "")),
                    "desc": raw_desc,
                    "members": all_members[:16],
                    "memberCount": len(all_members),
                }
            )
    top_symbols.sort(key=lambda s: (int(s["kind"]), str(s["name"])))

    pkg_dir = REPO_ROOT / meta["path"]
    return {
        "name": pkg,
        "version": str(meta["version"]),
        "liveVersion": status_info["liveVersion"],
        "availability": status_info["availability"],
        "pubDevStatus": status_info["pubDevStatus"],
        "tier": tier,
        "domain": str(meta.get("domain") or "foundation"),
        "kind": str(meta["kind"]),
        "description": _read_description(pkg_dir, str(meta.get("description") or "")),
        "libraryCount": len(libs),
        "symbolCount": len(entries),
        "libraries": libs,
        "types": top_symbols,
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=pathlib.Path, default=ECOSYSTEM_MANIFEST_PATH)
    parser.add_argument("--packages", nargs="*", help="Subset of package names to regenerate and merge.")
    parser.add_argument("--status-only", action="store_true", help="Only sync website/src/release_status.json.")
    args = parser.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    ledger = json.loads(LEDGER_PATH.read_text(encoding="utf-8")) if LEDGER_PATH.is_file() else {"packages": {}}
    pkg_status = sync_release_status(manifest, ledger)
    if args.status_only:
        return 0

    tier_by_pkg: dict[str, int] = {}
    ordered_pkgs: list[str] = []
    for tier in manifest["publicationTiers"]:
        t_num = int(tier["tier"])
        for pkg in tier["packages"]:
            tier_by_pkg[pkg] = t_num
            ordered_pkgs.append(pkg)

    targets = args.packages if args.packages else ordered_pkgs
    existing_by_name: dict[str, dict[str, object]] = {}
    if args.packages and CATALOG_PATH.is_file():
        old_cat = json.loads(CATALOG_PATH.read_text(encoding="utf-8"))
        for entry in old_cat.get("packages", []):
            if isinstance(entry, dict) and entry.get("name"):
                existing_by_name[str(entry["name"])] = entry

    failures: list[str] = []
    with tempfile.TemporaryDirectory(prefix="coim-dartdoc-") as tmp_root_str:
        tmp_root = pathlib.Path(tmp_root_str)

        def _run_one(pkg: str) -> tuple[str, dict[str, object] | None, str]:
            meta = manifest["packages"][pkg]
            pkg_dir = REPO_ROOT / meta["path"]
            out_dir = tmp_root / pkg
            res = subprocess.run(
                ["dart", "doc", "--output", str(out_dir)],
                cwd=str(pkg_dir),
                text=True,
                capture_output=True,
            )
            idx_json = out_dir / "index.json"
            if res.returncode != 0 or not idx_json.is_file():
                err = f"FAILED {pkg}:\n{res.stdout[-500:]}\n{res.stderr[-500:]}\n"
                shutil.rmtree(out_dir, ignore_errors=True)
                return pkg, None, err
            entry = _extract_pkg_entry(
                pkg=pkg,
                meta=meta,
                tier=tier_by_pkg[pkg],
                status_info=pkg_status[pkg],
                doc_dir=out_dir,
            )
            shutil.rmtree(out_dir, ignore_errors=True)
            return pkg, entry, ""

        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
            futs = [pool.submit(_run_one, pkg) for pkg in targets]
            done = 0
            for fut in concurrent.futures.as_completed(futs):
                done += 1
                pkg, entry, err = fut.result()
                if entry is None:
                    failures.append(pkg)
                    sys.stderr.write(err)
                else:
                    existing_by_name[pkg] = entry
                    print(
                        f"[{done}/{len(targets)}] OK {pkg}: "
                        f"{entry['libraryCount']} libs, {entry['symbolCount']} symbols",
                        flush=True,
                    )

    if failures:
        sys.stderr.write(f"\nAPI doc generation FAILED for: {failures}\n")
        return 1

    # Also refresh status metadata on any retained entries when using --packages.
    for name, entry in existing_by_name.items():
        if name in pkg_status:
            entry["liveVersion"] = pkg_status[name]["liveVersion"]
            entry["availability"] = pkg_status[name]["availability"]
            entry["pubDevStatus"] = pkg_status[name]["pubDevStatus"]
            entry["domain"] = pkg_status[name]["domain"]

    packages_out = sorted(
        existing_by_name.values(),
        key=lambda e: (str(e.get("domain", "")), int(e["tier"]), str(e["name"])),
    )
    catalog = {
        "brand": manifest.get("brand", "Coim"),
        "packageCount": len(packages_out),
        "packages": packages_out,
    }
    CATALOG_PATH.parent.mkdir(parents=True, exist_ok=True)
    blob = json.dumps(catalog, separators=(",", ":")) + "\n"
    CATALOG_PATH.write_text(blob, encoding="utf-8")

    # Ensure no leftover raw HTML stays under website/public/api/.
    if LEGACY_OUT_ROOT.exists():
        shutil.rmtree(LEGACY_OUT_ROOT, ignore_errors=True)

    print(f"API_CATALOG_PASS ({len(packages_out)} packages, {len(blob)} bytes) -> {CATALOG_PATH}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
