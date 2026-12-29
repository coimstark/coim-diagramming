# Coim repository guide

Coim is one native Flutter diagramming SDK with an optional collaboration server. It covers
eight domains: BPMN 2.0.2, ERD, DMN 1.3, CMMN 1.1, UML 2.5, flowchart, mind map, and workflow.

## Packages

| Package | Role | Published |
| --- | --- | --- |
| `coim_diagram_flutter` | The Flutter SDK that apps install | pub.dev |
| `coim_diagram_core` | Pure-Dart engine used by the SDK and the server | pub.dev |
| `coim_collab_server` | Standalone collaboration server | Never; container or executable |

Do not add packages. New capabilities go into an existing package behind their own library.

- Core internals: `lib/src/{scene,editing,feel,collab}` and `lib/src/<domain>/{model,editing,collab}`.
- Flutter internals: `lib/src/{viewer,editor,collab}` and `lib/src/<domain>/{viewer,editor}`.
- Public libraries sit directly in `lib/` and only export.
- `example/` is Coim Studio. `website/` is https://diagrams.coim.uk.

## Rules

`tools/ci/check_imports.py` enforces the first four.

1. `coim_diagram_core` and the server never use Flutter or `dart:ui`. Nothing uses a WebView,
   JavaScript, or `dart:ffi`.
2. Viewer libraries never reach editing, FEEL, or collaboration code.
3. Domains never reach each other. Only BPMN and DMN editing use FEEL.
4. Collaboration is reachable only through `collab.dart` and `<domain>_collab.dart`.
5. Generated `*.g.dart` files are committed and reproducible; change them through `tools/codegen`.
6. Every Coim JSON document has a `format` key such as `coim-dmn/1.0`. Readers accept only the
   formats they write. The collaboration protocol accepts only its exact version.
7. Publishing to pub.dev and pushing to a remote need the owner's authorization.

## Working reliably

- Run the affected tests and report real results, including failures and skipped checks.
- When moving or removing code, reconcile the full file list; do not sample or truncate.
- No placeholders, invented measurements, or claims without evidence.
- Do not add compatibility layers, aliases, or migration code without a confirmed user.

See [CONTRIBUTING.md](CONTRIBUTING.md) for the commands.
