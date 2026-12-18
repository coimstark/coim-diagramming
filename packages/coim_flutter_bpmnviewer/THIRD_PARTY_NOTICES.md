# Third-Party Notices — `coim_flutter_bpmnviewer`

`coim_flutter_bpmnviewer` integrates native Flutter rendering, UI panels, and interactions
whose behavioral specifications reference the following open-source projects
(see the workspace `THIRD_PARTY_NOTICES.md` and `upstream/manifest.json` for
full pinned commits and verbatim license texts):

- **`bpmn-js` (18.33.1, `ec91aa7407a6`)** — bpmn.io License, Copyright (c) 2014-present Camunda Services GmbH.
  - Note: Per the upstream `bpmn-js` license, applications rendering `bpmn-js`-derived diagrams should preserve appropriate attribution / project link visibility as required.
- **`bpmn-js-properties-panel` (5.65.4, `0a565abb4962`)** — MIT License.
- **`properties-panel` (3.62.0, `eb397a4707fe`)** — MIT License.
- **`diagram-js-minimap` (5.6.0, `2a0c4662ef10`)** — MIT License.
- **`bpmn-font` (0.13.0, `0517bf642b28`)** — SIL OFL (vector glyphs in `BpmnSymbolIcon` are drawn natively via Flutter `Canvas` paths without bundling the webfont).
- **`bpmn-js-token-simulation` (1.1.0, `03e8b48fb467`)** — MIT License.
- **`camunda-bpmn-moddle` (8.0.2, `44113884e6da`)** & **`zeebe-bpmn-moddle` (2.1.0, `4f26dbfd19d7`)** — MIT License.

## Redistribution Note

This package is an original native Dart/Flutter implementation. It does **not**
bundle `bpmn-js` JavaScript code or `bpmn-font` font binaries. All upstream
license references above reflect behavioral specifications and differential
test parity (`upstream/manifest.json` in `coimstark/coim-diagramming`).
