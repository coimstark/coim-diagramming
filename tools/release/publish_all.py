#!/usr/bin/env python3
"""Idempotent 4-tier live pub.dev publisher and durable ledger writer.

Supports both the immutable initial 19-package `release_manifest.json` (e.g.
publishing the remaining 7 queued `0.1.0` packages from snapshot `22d1d50`)
and the 49-package `ecosystem_manifest.json` (including resumable `--wave`
batches respecting pub.dev's 12 new-packages/day limit).

Usage:
  python3 tools/release/publish_all.py --dry-run-plan --snapshot-ref 22d1d50
  python3 tools/release/publish_all.py --manifest tools/release/ecosystem_manifest.json --dry-run-plan
  python3 tools/release/publish_all.py --manifest tools/release/ecosystem_manifest.json --wave 2 --dry-run-plan
  python3 tools/release/publish_all.py --execute --snapshot-ref 22d1d50
  python3 tools/release/publish_all.py --verify-publishers-only
"""

from __future__ import annotations

import argparse
import contextlib
import datetime
import json
import pathlib
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
DEFAULT_MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "release_manifest.json"
LEDGER_PATH = REPO_ROOT / "tools" / "release" / "publication_ledger.json"


def load_manifest(path: pathlib.Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def load_ledger() -> dict:
    if LEDGER_PATH.is_file():
        return json.loads(LEDGER_PATH.read_text(encoding="utf-8"))
    return {"schemaVersion": 1, "publisherTarget": "coim.uk", "packages": {}}


def save_ledger(ledger: dict) -> None:
    ledger["updatedAtUtc"] = datetime.datetime.now(datetime.timezone.utc).isoformat()
    LEDGER_PATH.write_text(json.dumps(ledger, indent=2) + "\n", encoding="utf-8")


def git_sha(ref: str | None) -> str:
    target = ref or "HEAD"
    return subprocess.check_output(["git", "rev-parse", target], cwd=REPO_ROOT, text=True).strip()


def read_pubspec_version(pkg_dir: pathlib.Path) -> str:
    text = (pkg_dir / "pubspec.yaml").read_text(encoding="utf-8")
    for line in text.splitlines():
        m = re.match(r"^version:\s*['\"]?([^'\"\s]+)['\"]?\s*$", line)
        if m:
            return m.group(1)
    raise RuntimeError(f"Could not read version from {pkg_dir / 'pubspec.yaml'}")


@contextlib.contextmanager
def source_root_for(snapshot_ref: str | None):
    if not snapshot_ref:
        yield REPO_ROOT
        return
    tmp_dir = pathlib.Path(tempfile.mkdtemp(prefix="coim-publish-wt-"))
    try:
        subprocess.run(
            ["git", "worktree", "add", "--detach", str(tmp_dir), snapshot_ref],
            cwd=REPO_ROOT,
            check=True,
            stdout=subprocess.DEVNULL,
        )
        yield tmp_dir
    finally:
        subprocess.run(
            ["git", "worktree", "remove", "--force", str(tmp_dir)],
            cwd=REPO_ROOT,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )


def http_json(url: str) -> tuple[int, dict | None]:
    req = urllib.request.Request(
        url,
        headers={"Accept": "application/vnd.pub.v2+json", "User-Agent": "coim-release/0.1.0"},
    )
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


def record_ledger(ledger: dict, pkg: str, ver: str, record: dict) -> None:
    """Preserve immutable historical version records while recording new versions."""
    existing = ledger["packages"].get(pkg)
    if existing and existing.get("version") != ver and existing.get("status", "").startswith("published_"):
        versions = existing.setdefault("versions", {})
        if existing["version"] not in versions:
            versions[existing["version"]] = {
                k: v for k, v in existing.items() if k != "versions"
            }
        versions[ver] = record
        ledger["packages"][pkg] = existing
    else:
        if existing and "versions" in existing:
            record["versions"] = existing["versions"]
            record["versions"][ver] = {k: v for k, v in record.items() if k != "versions"}
        ledger["packages"][pkg] = record
    save_ledger(ledger)


def build_ordered_items(manifest: dict, wave_num: int | None) -> list[tuple[str, str]]:
    pkgs_meta = manifest["packages"]
    if wave_num is not None:
        waves = manifest.get("publicationWaves") or []
        match = next((w for w in waves if int(w["wave"]) == wave_num), None)
        if not match:
            raise ValueError(f"Wave {wave_num} not found in manifest.")
        items: list[tuple[str, str]] = []
        for upd in match.get("versionUpdates", []):
            items.append((upd["name"], upd["version"]))
        for name in match.get("packages", []):
            items.append((name, pkgs_meta[name]["version"]))
        return items

    items = []
    for tier in manifest["publicationTiers"]:
        for name in tier["packages"]:
            items.append((name, pkgs_meta[name]["version"]))
    return items


def main() -> int:
    parser = argparse.ArgumentParser(description="Publish Coim packages to live pub.dev in topological order.")
    parser.add_argument("--manifest", type=pathlib.Path, default=DEFAULT_MANIFEST_PATH, help="Manifest JSON path.")
    parser.add_argument("--snapshot-ref", help="Git ref to publish from via temporary detached worktree (e.g. 22d1d50).")
    parser.add_argument("--wave", type=int, help="Select a single publicationWave from ecosystem_manifest.json.")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--dry-run-plan", action="store_true", help="Inspect manifest order and live pub.dev status without publishing.")
    group.add_argument("--execute", action="store_true", help="Run dry-run + live publish in topological order.")
    group.add_argument("--verify-publishers-only", action="store_true", help="Refresh publisher ownership status in the ledger.")
    parser.add_argument("--max-new", type=int, default=0, help="Stop cleanly after publishing N new packages (0 = unlimited).")
    args = parser.parse_args()

    manifest = load_manifest(args.manifest)
    ledger = load_ledger()
    sha = git_sha(args.snapshot_ref)
    items = build_ordered_items(manifest, args.wave)
    pkgs_meta = manifest["packages"]

    with source_root_for(args.snapshot_ref) as src_root:
        if args.dry_run_plan:
            mismatches: list[str] = []
            live_count = 0
            ready_count = 0
            for pkg, ver in items:
                meta = pkgs_meta[pkg]
                pkg_dir = src_root / meta["path"]
                tool = meta.get("publishTool") or ("flutter" if meta.get("kind") == "flutter" else "dart")
                actual_ver = read_pubspec_version(pkg_dir)
                ver_flag = "" if actual_ver == ver else f" [MISMATCH pubspec={actual_ver}]"
                if actual_ver != ver:
                    mismatches.append(f"{pkg}: manifest={ver} pubspec={actual_ver}")
                status, _ = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{ver}")
                pub = get_publisher(pkg) if status == 200 else None
                if status == 200:
                    state = f"LIVE (publisher={pub})"
                    live_count += 1
                else:
                    state = f"READY ({tool} pub publish)"
                    ready_count += 1
                print(f"  {pkg} {ver} [{meta['kind']}]: {state}{ver_flag}")
            print(
                f"\nPlan summary: {len(items)} entries (live={live_count}, ready={ready_count}, "
                f"mismatches={len(mismatches)}, source={sha[:12]})."
            )
            if mismatches:
                sys.stderr.write("Version mismatches:\n" + "\n".join(f"  - {m}" for m in mismatches) + "\n")
                return 1
            return 0

        if args.verify_publishers_only:
            missing = []
            for pkg, ver in items:
                status, data = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{ver}")
                pub = get_publisher(pkg) if status == 200 else None
                rec = {
                    "name": pkg,
                    "version": ver,
                    "url": f"https://pub.dev/packages/{pkg}",
                    "publisher": pub,
                    "status": "published_verified_publisher"
                    if (status == 200 and pub == "coim.uk")
                    else ("published_pending_transfer" if status == 200 else "unpublished"),
                    "checkedAtUtc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                }
                if status == 200 and isinstance(data, dict):
                    rec["archiveSha256"] = data.get("archive_sha256")
                record_ledger(ledger, pkg, ver, rec)
                print(f"  {pkg} {ver}: status={rec['status']} publisher={pub}")
                if rec["status"] != "published_verified_publisher":
                    missing.append(f"{pkg} {ver}")
            if missing:
                print(f"\nPending publisher transfer or publication: {missing}")
                return 1
            print("\nALL_VERIFIED_UNDER_COIM_UK")
            return 0

        # --execute
        published_this_run = 0
        for pkg, ver in items:
            if args.max_new > 0 and published_this_run >= args.max_new:
                print(f"\nReached --max-new={args.max_new} batch limit; stopping cleanly.", flush=True)
                return 0
            meta = pkgs_meta[pkg]
            pkg_dir = src_root / meta["path"]
            tool = meta.get("publishTool") or ("flutter" if meta.get("kind") == "flutter" else "dart")
            actual_ver = read_pubspec_version(pkg_dir)
            if actual_ver != ver:
                raise RuntimeError(
                    f"Version mismatch for {pkg}: manifest expects {ver} but {pkg_dir / 'pubspec.yaml'} has {actual_ver}."
                )

            status, existing_data = http_json(f"https://pub.dev/api/packages/{pkg}/versions/{ver}")
            if status == 200 and isinstance(existing_data, dict):
                pub = get_publisher(pkg)
                print(f"  SKIP {pkg} {ver}: already live on pub.dev (publisher={pub})", flush=True)
                record_ledger(
                    ledger,
                    pkg,
                    ver,
                    {
                        "name": pkg,
                        "version": ver,
                        "url": f"https://pub.dev/packages/{pkg}",
                        "publisher": pub,
                        "sourceCommit": sha,
                        "archiveSha256": existing_data.get("archive_sha256"),
                        "status": "published_verified_publisher" if pub == "coim.uk" else "published_pending_transfer",
                        "checkedAtUtc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                    },
                )
                continue

            print(f"\n>>> Dry-run: {pkg} {ver} ({tool})", flush=True)
            subprocess.run([tool, "pub", "publish", "--dry-run"], cwd=pkg_dir, check=True)

            print(f">>> Publishing LIVE: {pkg} {ver}", flush=True)
            subprocess.run([tool, "pub", "publish", "--force"], cwd=pkg_dir, check=True)

            indexed = wait_for_indexed(pkg, ver)
            pub = get_publisher(pkg)
            record_ledger(
                ledger,
                pkg,
                ver,
                {
                    "name": pkg,
                    "version": ver,
                    "url": f"https://pub.dev/packages/{pkg}",
                    "publisher": pub,
                    "sourceCommit": sha,
                    "archiveSha256": indexed.get("archive_sha256"),
                    "archiveUrl": indexed.get("archive_url"),
                    "status": "published_verified_publisher" if pub == "coim.uk" else "published_pending_transfer",
                    "publishedAtUtc": datetime.datetime.now(datetime.timezone.utc).isoformat(),
                },
            )
            published_this_run += 1
            print(f"  LIVE & INDEXED: https://pub.dev/packages/{pkg} (publisher={pub})", flush=True)

        print(
            "\nBatch complete — transfer any pending packages to verified publisher 'coim.uk' via pub.dev admin UI, "
            "then run --verify-publishers-only."
        )
        return 0


if __name__ == "__main__":
    raise SystemExit(main())
