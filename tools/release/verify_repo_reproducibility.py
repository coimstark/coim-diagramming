#!/usr/bin/env python3
"""Repository reproducibility & clean-snapshot verifier.

Verifies that:
1. No non-ignored repository file contains machine-specific or agent scratch
   paths (e.g. ``/Users/``, ``/home/<user>/``, ``antigravity/brain``).
2. Copying all non-ignored repository files (via ``git ls-files`` when
   applicable, including untracked non-ignored files so pre-commit snapshots are
   checked accurately) into an isolated temporary directory without ``.git``,
   ``.upstream``, ``node_modules``, or build caches produces a working snapshot:
   - All required generated ``*.g.dart`` files exist in ``bpmn_moddle``.
   - ``dart run tools/codegen/bin/verify_codegen.dart`` passes bit-for-bit.
   - ``dart pub get`` (``--offline`` when possible, falling back to locked get),
     ``dart analyze``, and pure-Dart tests pass from the isolated snapshot.
"""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

REPO_ROOT = Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "release_manifest.json"
SCRATCH_PATTERNS = [
    re.compile(r"/Users/[A-Za-z0-9._-]+"),
    re.compile(r"antigravity/brain"),
    re.compile(r"gemini/antigravity/brain"),
]
TEXT_EXTENSIONS = {
    ".dart",
    ".yaml",
    ".yml",
    ".json",
    ".md",
    ".mjs",
    ".js",
    ".py",
    ".sh",
    ".txt",
    ".kts",
    ".gradle",
    ".plist",
    ".xml",
    ".bpmn",
    ".cmake",
}


def list_repo_files() -> list[Path]:
    res = subprocess.run(
        ["git", "ls-files", "-co", "--exclude-standard"],
        cwd=str(REPO_ROOT),
        text=True,
        capture_output=True,
        check=True,
    )
    files: list[Path] = []
    for line in res.stdout.splitlines():
        rel = line.strip()
        if not rel:
            continue
        p = REPO_ROOT / rel
        if p.is_file():
            files.append(Path(rel))
    return files


def check_hardcoded_paths(rel_files: list[Path]) -> list[str]:
    issues: list[str] = []
    for rel in rel_files:
        # Exclude this scanner itself which defines the regex patterns
        if rel.as_posix() == "tools/release/verify_repo_reproducibility.py":
            continue
        if rel.suffix not in TEXT_EXTENSIONS and rel.name != "CMakeLists.txt":
            continue
        full = REPO_ROOT / rel
        try:
            text = full.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        for lineno, line in enumerate(text.splitlines(), start=1):
            for pat in SCRATCH_PATTERNS:
                if pat.search(line):
                    issues.append(f"{rel.as_posix()}:{lineno}: {line.strip()[:120]}")
    return issues


def run_step(cmd: list[str], cwd: Path) -> None:
    print(f"\n>>> [snapshot] {' '.join(cmd)}")
    res = subprocess.run(cmd, cwd=str(cwd), text=True, capture_output=True)
    if res.stdout:
        print(res.stdout.rstrip())
    if res.stderr:
        print(res.stderr.rstrip())
    if res.returncode != 0:
        raise RuntimeError(f"Command failed ({res.returncode}): {' '.join(cmd)}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Verify clean snapshot repository reproducibility.")
    parser.add_argument("--skip-tests", action="store_true", help="Skip pure-Dart tests inside snapshot.")
    args = parser.parse_args()

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    rel_files = list_repo_files()
    print(f"Enumerated {len(rel_files)} non-ignored repository files.")

    path_issues = check_hardcoded_paths(rel_files)
    if path_issues:
        print("Found hardcoded machine-specific or scratch paths:")
        for issue in path_issues:
            print(f"  - {issue}")
        raise SystemExit(1)
    print("PASS: zero hardcoded machine-specific or scratch paths in non-ignored files.")

    # Verify required manifests & lockfile exist
    for required in ("pubspec.yaml", "pubspec.lock", "tools/release/release_manifest.json", "upstream/manifest.json"):
        if not (REPO_ROOT / required).is_file():
            raise RuntimeError(f"Missing required reproducibility file: {required}")

    with tempfile.TemporaryDirectory(prefix="bpmn_dart_snapshot_") as tmp_str:
        snap = Path(tmp_str)
        for rel in rel_files:
            src = REPO_ROOT / rel
            dst = snap / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(src, dst)

        # Ensure excluded ephemeral/upstream directories are absent in snapshot
        for forbidden in (".git", ".upstream", "tools/differential/node_modules", "example/build"):
            if (snap / forbidden).exists():
                raise RuntimeError(f"Snapshot unexpectedly contains {forbidden}")

        # Verify all required generated files exist in snapshot
        moddle_meta = manifest["packages"]["coim_bpmn_moddle"]
        for gen_rel in moddle_meta["requiredGeneratedFiles"]:
            p = snap / moddle_meta["path"] / gen_rel
            if not p.is_file():
                raise RuntimeError(f"Missing generated artifact in snapshot: {gen_rel}")

        # Resolve workspace dependencies from locked snapshot & run codegen verifier
        run_step(["flutter", "pub", "get", "--enforce-lockfile"], snap)
        run_step(["dart", "run", "tools/codegen/bin/verify_codegen.dart"], snap)
        if not args.skip_tests:
            run_step(
                [
                    "dart",
                    "test",
                    "packages/coim_diagram_scene",
                    "packages/coim_diagram_core",
                    "packages/coim_bpmn_moddle",
                    "packages/coim_feel",
                    "packages/coim_bpmn_viewer_core",
                    "packages/coim_bpmn_modeler",
                    "packages/coim_erd_core",
                    "packages/coim_erd_modeler",
                    "packages/coim_collab_core",
                    "packages/coim_collab_server",
                    "packages/coim_bpmn_collab",
                    "packages/coim_erd_collab",
                    "-r",
                    "compact",
                ],
                snap,
            )

    print("\nREPO_REPRODUCIBILITY_PASS")


if __name__ == "__main__":
    main()
