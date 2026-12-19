#!/usr/bin/env python3
"""Idempotent 4-tier live pub.dev publisher and durable ledger writer.

Reads `tools/release/release_manifest.json` (19 packages, 4 acyclic tiers).
Requires an authenticated `dart pub` session (via `dart pub login`).
Maintains `tools/release/publication_ledger.json` after each package so runs
are safely resumable and never overwrite immutable published versions.

Usage:
  python3 tools/release/publish_all.py --dry-run-plan
  python3 tools/release/publish_all.py --execute
  python3 tools/release/publish_all.py --verify-publishers-only
"""

from __future__ import annotations

import argparse
import datetime
import json
import pathlib
import subprocess
import sys
import time
import urllib.error
import urllib.request

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "release_manifest.json"
LEDGER_PATH = REPO_ROOT / "tools" / "release" / "publication_ledger.json"


def load_manifest() -> dict:
    return json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))


def load_ledger() -> dict:
    if LEDGER_PATH.is_file():
        return json.loads(LEDGER_PATH.read_text(encoding="utf-8"))
    return {"schemaVersion": 1, "publisherTarget": "coim.uk", "packages": {}}


def save_ledger(ledger: dict) -> None:
    ledger["updatedAtUtc"] = datetime.datetime.now(datetime.timezone.utc).isoformat()
    LEDGER_PATH.write_text(json.dumps(ledger, indent=2) + "\n", encoding="utf-8")


def git_head_sha() -> str:
    return subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=REPO_ROOT, text=True).strip()


def http_json(url: str) -> tuple[int, dict | None]:
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.pub.v2+json", "User-Agent": "coim-release/0.1.0"})
    try:
        with urllib.request.urlopen(req, timeout=15) as resp:
            return resp.status, json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as e:
        return e.code, None
    except Exception:
        return 0, None


def get_publisher(pkg: str) -> str | None:
    status, data = http_json(f"https://pub.dev/api/packages/{pkg}/publisher")
    if status == 200 and isinstance(data, dict):
        return data.get("publisherId")
    return None


def wait_for_indexed(pkg: str, version: str, timeout_s: int = 300) -> dict:
    deadline = time.monotonic() + timeout_s
    delay = 3.0
    while time.monotonic() < deadline:
        status, data = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{version}")
        if status == 200 and isinstance(data, dict) and data.get("archive_url"):
            # Verify archive URL returns 200 HEAD/GET
            try:
                req = urllib.request.Request(data["archive_url"], method="HEAD")
                with urllib.request.urlopen(req, timeout=10) as r:
                    if r.status == 200:
                        return data
            except Exception:
                pass
        print(f"  Waiting for pub.dev indexing: {pkg} {version} (status={status})...", flush=True)
        time.sleep(delay)
        delay = min(delay * 1.5, 20.0)
    raise RuntimeError(f"Timed out waiting for {pkg} {version} to index on pub.dev")


def main() -> int:
    parser = argparse.ArgumentParser(description="Publish Coim packages to live pub.dev in topological order.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--dry-run-plan", action="store_true", help="Inspect manifest order and live pub.dev status without publishing.")
    group.add_argument("--execute", action="store_true", help="Run dry-run + live publish across all 4 tiers.")
    group.add_argument("--verify-publishers-only", action="store_true", help="Refresh publisher ownership status in the ledger.")
    parser.add_argument("--max-new", type=int, default=0, help="Stop cleanly after publishing N new packages (0 = unlimited).")
    args = parser.parse_args()

    manifest = load_manifest()
    ledger = load_ledger()
    sha = git_head_sha()

    if args.dry_run_plan:
        total = 0
        for tier in manifest["publicationTiers"]:
            print(f"\n=== Tier {tier['tier']}: {tier['description']} ===")
            for pkg in tier["packages"]:
                meta = manifest["packages"][pkg]
                ver = meta["version"]
                tool = meta["publishTool"]
                status, _ = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{ver}")
                pub = get_publisher(pkg) if status == 200 else None
                state = f"LIVE (publisher={pub})" if status == 200 else f"READY ({tool} pub publish)"
                print(f"  {pkg} {ver} [{meta['kind']}]: {state}")
                total += 1
        print(f"\nPlan verified: {total} packages across {len(manifest['publicationTiers'])} tiers (source {sha[:12]}).")
        return 0

    if args.verify_publishers_only:
        missing = []
        for tier in manifest["publicationTiers"]:
            for pkg in tier["packages"]:
                ver = manifest["packages"][pkg]["version"]
                status, data = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{ver}")
                pub = get_publisher(pkg) if status == 200 else None
                rec = ledger["packages"].setdefault(pkg, {"name": pkg, "version": ver})
                rec["publisher"] = pub
                rec["url"] = f"https://pub.dev/packages/{pkg}"
                rec["status"] = "published_verified_publisher" if (status == 200 and pub == "coim.uk") else (
                    "published_pending_transfer" if status == 200 else "unpublished"
                )
                if status == 200 and isinstance(data, dict):
                    rec["archiveSha256"] = data.get("archive_sha256")
                print(f"  {pkg}: status={rec['status']} publisher={pub}")
                if rec["status"] != "published_verified_publisher":
                    missing.append(pkg)
        save_ledger(ledger)
        if missing:
            print(f"\nPending publisher transfer or publication: {missing}")
            return 1
        print("\nALL_19_VERIFIED_UNDER_COIM_UK")
        return 0

    # --execute
    published_this_run = 0
    for tier in manifest["publicationTiers"]:
        print(f"\n================ TIER {tier['tier']}: {tier['description']} ================", flush=True)
        for pkg in tier["packages"]:
            if args.max_new > 0 and published_this_run >= args.max_new:
                print(f"\nReached --max-new={args.max_new} batch limit; stopping cleanly.", flush=True)
                return 0
            meta = manifest["packages"][pkg]
            ver = meta["version"]
            pkg_dir = REPO_ROOT / meta["path"]
            tool = meta["publishTool"]

            status, existing_data = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{ver}")
            if status == 200 and isinstance(existing_data, dict):
                pub = get_publisher(pkg)
                print(f"  SKIP {pkg} {ver}: already live on pub.dev (publisher={pub})", flush=True)
                ledger["packages"][pkg] = {
                    "name": pkg,
                    "version": ver,
                    "url": f"https://pub.dev/packages/{pkg}",
                    "publisher": pub,
                    "sourceCommit": sha,
                    "archiveSha256": existing_data.get("archive_sha256"),
                    "status": "published_verified_publisher" if pub == "coim.uk" else "published_pending_transfer",
                    "checkedAtUtc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                }
                save_ledger(ledger)
                continue

            print(f"\n>>> Dry-run: {pkg} {ver} ({tool})", flush=True)
            subprocess.run([tool, "pub", "publish", "--dry-run"], cwd=pkg_dir, check=True)

            print(f">>> Publishing LIVE: {pkg} {ver}", flush=True)
            subprocess.run([tool, "pub", "publish", "--force"], cwd=pkg_dir, check=True)

            indexed = wait_for_indexed(pkg, ver)
            pub = get_publisher(pkg)
            ledger["packages"][pkg] = {
                "name": pkg,
                "version": ver,
                "url": f"https://pub.dev/packages/{pkg}",
                "publisher": pub,
                "sourceCommit": sha,
                "archiveSha256": indexed.get("archive_sha256"),
                "archiveUrl": indexed.get("archive_url"),
                "status": "published_verified_publisher" if pub == "coim.uk" else "published_pending_transfer",
                "publishedAtUtc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
            }
            save_ledger(ledger)
            published_this_run += 1
            print(f"  LIVE & INDEXED: https://pub.dev/packages/{pkg} (publisher={pub})", flush=True)

    print("\nALL_19_PUBLISHED_AND_INDEXED — transfer any pending packages to verified publisher 'coim.uk' via pub.dev admin UI, then run --verify-publishers-only.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
