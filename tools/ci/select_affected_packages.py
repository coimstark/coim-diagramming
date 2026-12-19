#!/usr/bin/env python3
"""Select affected Coim packages (reverse dependency closure) from changed paths.

Reads `tools/release/ecosystem_manifest.json` (49 packages) and outputs JSON
(or GitHub Actions outputs with `--github-output`) so routine CI only analyzes
and tests packages impacted by a change.

Usage:
  python3 tools/ci/select_affected_packages.py --files packages/coim_flowchart_core/lib/a.dart
  python3 tools/ci/select_affected_packages.py --base HEAD~1 --head HEAD
  python3 tools/ci/select_affected_packages.py --base origin/main --head HEAD --github-output
"""

from __future__ import annotations

import argparse
import collections
import json
import pathlib
import subprocess
import sys

REPO_ROOT = pathlib.Path(__file__).resolve().parents[2]
MANIFEST_PATH = REPO_ROOT / "tools" / "release" / "ecosystem_manifest.json"


def _changed_files_from_git(base: str, head: str) -> list[str]:
    cmd = ["git", "diff", "--name-only", f"{base}...{head}"]
    res = subprocess.run(cmd, cwd=REPO_ROOT, text=True, capture_output=True)
    if res.returncode != 0:
        cmd = ["git", "diff", "--name-only", base, head]
        res = subprocess.run(cmd, cwd=REPO_ROOT, text=True, capture_output=True, check=True)
    return [line.strip() for line in res.stdout.splitlines() if line.strip()]


def select_affected(changed_files: list[str], *, force_all: bool = False) -> dict[str, object]:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    packages: dict[str, dict[str, object]] = manifest["packages"]

    reverse_deps: dict[str, set[str]] = collections.defaultdict(set)
    for pkg, meta in packages.items():
        for dep in meta.get("internalDependencies", []):  # type: ignore[union-attr]
            if isinstance(dep, str) and dep in packages:
                reverse_deps[dep].add(pkg)

    run_all = force_all
    run_codegen = force_all
    run_example = force_all
    seeds: set[str] = set()

    for raw in changed_files:
        p = raw.strip().lstrip("./")
        if not p:
            continue
        if p in {"pubspec.yaml", "pubspec.lock", ".github/workflows/ci.yml", "tools/ci/select_affected_packages.py"}:
            run_all = True
            run_codegen = True
            run_example = True
            continue
        if p.startswith("tools/codegen/"):
            run_codegen = True
            seeds.add("coim_bpmn_moddle")
            continue
        if p.startswith("example/"):
            run_example = True
            continue
        if p.startswith("packages/"):
            parts = p.split("/")
            if len(parts) >= 2 and parts[1] in packages:
                pkg_name = parts[1]
                seeds.add(pkg_name)
                if pkg_name == "coim_bpmn_moddle":
                    run_codegen = True

    if run_all:
        affected = set(packages.keys())
    else:
        affected = set(seeds)
        queue = collections.deque(seeds)
        while queue:
            cur = queue.popleft()
            for dependent in reverse_deps.get(cur, ()):
                if dependent not in affected:
                    affected.add(dependent)
                    queue.append(dependent)

    dart_pkgs = sorted(
        f"packages/{pkg}" for pkg in affected if packages[pkg].get("kind") == "dart"
    )
    flutter_pkgs = sorted(
        f"packages/{pkg}" for pkg in affected if packages[pkg].get("kind") == "flutter"
    )
    flutter_test_dirs = sorted(
        f"packages/{pkg}/test"
        for pkg in affected
        if packages[pkg].get("kind") == "flutter"
        and (REPO_ROOT / "packages" / pkg / "test").is_dir()
    )

    return {
        "run_all": run_all,
        "run_codegen": run_codegen,
        "run_example": run_example,
        "affected_count": len(affected),
        "dart_packages": dart_pkgs,
        "flutter_packages": flutter_pkgs,
        "flutter_test_dirs": flutter_test_dirs,
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--files", nargs="*", help="Explicit changed repo-relative paths.")
    parser.add_argument("--base", help="Base git ref for diff.")
    parser.add_argument("--head", default="HEAD", help="Head git ref for diff.")
    parser.add_argument("--all", action="store_true", help="Select all 49 packages.")
    parser.add_argument("--github-output", action="store_true", help="Print key=value lines for $GITHUB_OUTPUT.")
    args = parser.parse_args()

    if args.all:
        changed: list[str] = []
    elif args.files is not None:
        changed = list(args.files)
    elif args.base:
        try:
            changed = _changed_files_from_git(args.base, args.head)
        except Exception as exc:
            sys.stderr.write(f"Warning: git diff failed ({exc}); falling back to --all.\n")
            args.all = True
            changed = []
    else:
        changed = []

    result = select_affected(changed, force_all=args.all)
    if args.github_output:
        print(f"run_all={'true' if result['run_all'] else 'false'}")
        print(f"run_codegen={'true' if result['run_codegen'] else 'false'}")
        print(f"run_example={'true' if result['run_example'] else 'false'}")
        print(f"affected_count={result['affected_count']}")
        print(f"dart_packages={' '.join(result['dart_packages'])}")  # type: ignore[arg-type]
        print(f"flutter_packages={' '.join(result['flutter_packages'])}")  # type: ignore[arg-type]
        print(f"flutter_test_dirs={' '.join(result['flutter_test_dirs'])}")  # type: ignore[arg-type]
    else:
        print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
