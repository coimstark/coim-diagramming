#!/usr/bin/env python3
"""Print the tests affected by the files changed since BASE.

A change inside one diagram domain selects that domain's tests in all three
packages. Any other package change selects every test.

Usage: select_tests.py BASE | --all    (output suits $GITHUB_OUTPUT)
"""

from __future__ import annotations

import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
DOMAINS = "bpmn|erd|dmn|cmmn|uml|flowchart|mindmap|workflow"
IN_DOMAIN = re.compile(
    rf"packages/coim_diagram_(?:core|flutter)/(?:lib/src|test)/({DOMAINS})[/.]"
    rf"|packages/coim_diagram_(?:core|flutter)/(?:lib|example)/({DOMAINS})(?:_\w+)?\.dart"
    rf"|packages/coim_collab_server/test/domains/coim_({DOMAINS})_"
)
IGNORED = re.compile(r".*\.(md|png)$|.*/LICENSE$")


def affected(files: list[str]) -> set[str] | None:
    """Returns the affected domains, or None when everything is affected."""
    domains: set[str] = set()
    for name in files:
        if IGNORED.match(name):
            continue
        match = IN_DOMAIN.match(name)
        if match:
            domains.add(next(g for g in match.groups() if g))
        elif name.startswith(("packages/", "tools/codegen/", "tools/ci/", "pubspec", ".github/")):
            return None
    return domains


def main() -> int:
    base = sys.argv[1]
    if base == "--all":
        domains = None
    else:
        diff = subprocess.run(
            ["git", "diff", "--name-only", base, "HEAD"],
            cwd=ROOT, text=True, capture_output=True,
        )
        # An unknown base (first push, force push) selects everything.
        domains = affected(diff.stdout.split()) if diff.returncode == 0 else None
    if domains is None:
        core = flutter = server = ["test"]
    else:
        core = flutter = [f"test/{d}" for d in sorted(domains)]
        server = [f"test/domains/coim_{d}_collab_test.dart" for d in sorted(domains)]
    print(f"core={' '.join(core)}")
    print(f"flutter={' '.join(flutter)}")
    print(f"server={' '.join(server)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
