# Changelog

## 0.1.0

- Initial release of `bpmn_moddle`: pure-Dart BPMN 2.0.2 + BPMNDI + DC + DI + `bioc`/`color` + Camunda 7 + Camunda 8 / Zeebe metamodel with 10 deterministically generated `*.g.dart` files (verified bit-for-bit via SHA-256 `verify_codegen.dart`).
- Streaming lossless XML reader/writer preserving unknown namespaces, attributes, `ExtensionElements`, CDATA, comments, and reference IDs, with structured diagnostics and security limits against malformed inputs/DTD expansion.
- Runtime `ModdlePackageDescriptor` registration (`registerPackage`).
- Verified against `612/612` upstream XML 1.0 fixtures via `compare_moddle.mjs --verify-oracle`.
- Added standalone `THIRD_PARTY_NOTICES.md` attribution.
