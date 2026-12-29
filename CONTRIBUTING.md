# Contributing

You need Flutter 3.50.3 or later (Dart 3.14.3). The BPMN comparison tools also need Node.js 24.

```sh
flutter pub get
```

## Before opening a pull request

```sh
dart analyze packages example benchmarks tools
python3 tools/ci/check_imports.py
dart run tools/codegen/bin/verify_codegen.dart

(cd packages/coim_diagram_core && dart test)
(cd packages/coim_collab_server && dart test)
(cd packages/coim_diagram_flutter && flutter test)
(cd example && flutter test)
```

If you change BPMN parsing, modeling, rules, diffing, linting, layout, rendering, or
simulation, also compare against the pinned bpmn.io projects:

```sh
node tools/upstream/sync.mjs --checkout
(cd tools/differential && npm ci)
for tool in moddle modeler differ linter auto_layout rendering simulation; do
  node tools/differential/compare_$tool.mjs --verify-oracle
done
```

## Guidelines

- [AGENTS.md](AGENTS.md) lists the package layout and the rules that CI enforces.
- Keep pull requests focused and add a test for each change in behavior.
- Regenerate `*.g.dart` files with `tools/codegen`; do not edit them.
- Mention any code or assets that come from elsewhere, with their license.
- Follow the [Code of Conduct](CODE_OF_CONDUCT.md).
