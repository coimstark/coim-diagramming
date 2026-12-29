#!/usr/bin/env python3
"""Write website/src/api_data.json from the `dart doc` output of both packages."""

from __future__ import annotations

import concurrent.futures
import json
import pathlib
import subprocess
import tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUTPUT = ROOT / "website" / "src" / "api_data.json"
PACKAGES = ("coim_diagram_flutter", "coim_diagram_core")
LIBRARY = 9
MEMBERS_SHOWN = 12


def text(value: object, limit: int = 220) -> str:
    joined = " ".join(str(value or "").split())
    return joined if len(joined) <= limit else joined[: limit - 3].rstrip() + "..."


def catalog(package: str) -> dict[str, object]:
    source = ROOT / "packages" / package
    with tempfile.TemporaryDirectory(prefix="coim-dartdoc-") as output:
        result = subprocess.run(
            ["dart", "doc", "--output", output], cwd=source, text=True, capture_output=True
        )
        if result.returncode != 0:
            raise SystemExit(f"dart doc failed for {package}:\n{result.stdout}{result.stderr}")
        entries = json.loads((pathlib.Path(output) / "index.json").read_text())

    libraries, types, members = [], [], {}
    for entry in entries:
        owner = entry.get("enclosedBy") or {}
        if entry.get("kind") == LIBRARY:
            libraries.append({"name": entry["name"], "href": entry["href"], "desc": text(entry.get("desc"))})
        elif owner.get("kind") == LIBRARY:
            types.append(entry)
        elif owner:
            members.setdefault(owner["href"], set()).add(entry["name"].rsplit(".", 1)[-1])
    description = next(
        line.split(":", 1)[1].strip().strip('"')
        for line in (source / "pubspec.yaml").read_text().splitlines()
        if line.startswith("description:")
    )
    return {
        "name": package,
        "description": description,
        "libraries": sorted(libraries, key=lambda e: e["name"]),
        "types": [
            {
                "name": e["name"],
                "kind": e["kind"],
                "lib": e["enclosedBy"]["name"],
                "href": e["href"],
                "desc": text(e.get("desc")),
                "members": sorted(members.get(e["href"], ()))[:MEMBERS_SHOWN],
                "memberCount": len(members.get(e["href"], ())),
            }
            for e in sorted(types, key=lambda e: (e["kind"], e["name"]))
        ],
    }


def main() -> None:
    with concurrent.futures.ThreadPoolExecutor() as pool:
        packages = list(pool.map(catalog, PACKAGES))
    OUTPUT.write_text(json.dumps(packages, separators=(",", ":")) + "\n")
    for package in packages:
        print(f"{package['name']}: {len(package['libraries'])} libraries, {len(package['types'])} symbols")


if __name__ == "__main__":
    main()
