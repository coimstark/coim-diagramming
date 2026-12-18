# Third-Party Notices — `coim_bpmn_viewer_core`

`coim_bpmn_viewer_core` ports and adapts behavioral contracts from the following
open-source projects (see the workspace `THIRD_PARTY_NOTICES.md` and
`upstream/manifest.json` for full pinned commits and verbatim license texts):

- **`bpmn-js` (18.33.1, `ec91aa7407a6`)** — bpmn.io License, Copyright (c) 2014-present Camunda Services GmbH.
- **`bpmn-js-headless` (0.2.0, `1b806a6219f0`)** — Behavioral reference for headless BPMN modeling.
- **`bpmn-auto-layout` (2.0.0-alpha.2, `b708f69cacc5`)** — MIT License.
- **`bpmn-js-differ` (4.0.0, `f0d4e3043bc5`)** — MIT License.
- **`bpmnlint` (12.2.0, `bbebb52d86da`)** — MIT License.
- **`bpmn-js-token-simulation` (1.1.0, `03e8b48fb467`)** — MIT License.
- **`extract-process-variables` (2.2.1, `549fce561814`)** — MIT License.
- **OMG BPMN 2.0.2 Specification** — Choreography & Conversation modeling extensions follow OMG BPMN 2.0.2 semantics.

## Redistribution Note

This package is an original native Dart/Flutter implementation. It does **not**
bundle `bpmn-js` JavaScript code or `bpmn-font` font binaries. All upstream
license references above reflect behavioral specifications and differential
test parity (`upstream/manifest.json` in `coimstark/coim-diagramming`).
