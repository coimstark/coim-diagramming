# bpmn_moddle

Pure-Dart BPMN 2.0.2 + BPMNDI + DC + DI + `bioc`/`color` + Camunda 7 + Camunda 8 / Zeebe metamodel and streaming lossless XML serializer modeled on [`bpmn-moddle`](https://github.com/bpmn-io/bpmn-moddle).

## Installation

```yaml
dependencies:
  bpmn_moddle: ^0.1.0
```

## Capabilities

- Strongly typed code-generated BPMN metamodel classes (`10` deterministic `*.g.dart` files) alongside dynamic `ModdlePackageDescriptor` registration (`registerPackage`).
- Lossless XML round-trips preserving unknown namespaces, extension attributes, `bpmn:ExtensionElements`, CDATA, comments, and reference IDs.
- Structured parse diagnostics, forward reference resolution, and security limits against malformed inputs, DTD/ENTITY expansion, and excessive nesting.

## Attribution

See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and [example/main.dart](example/main.dart).
