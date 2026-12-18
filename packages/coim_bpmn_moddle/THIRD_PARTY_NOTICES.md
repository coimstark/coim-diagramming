# Third-Party Notices — `coim_bpmn_moddle`

`coim_bpmn_moddle` generates strongly typed Dart metamodel classes from upstream
moddle JSON descriptors and implements a streaming XML reader/writer informed
by the following open-source projects (see the workspace
`THIRD_PARTY_NOTICES.md` and `upstream/manifest.json` for full pinned commits
and verbatim license texts):

- **`bpmn-moddle` (10.4.0, `045efd23c501`)** — MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`moddle` (8.2.1, `fb53497515b2`)** — MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`moddle-xml` (13.0.0, `9487fea85c52`)** — MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`bpmn-in-color-moddle` (0.2.0, `c5ccb4288ff7`)** — MIT License.
- **`camunda-bpmn-moddle` (8.0.2, `44113884e6da`)** — MIT License, Copyright (c) Camunda Services GmbH.
- **`zeebe-bpmn-moddle` (2.1.0, `4f26dbfd19d7`)** — MIT License, Copyright (c) Camunda Services GmbH.
- **OMG BPMN 2.0.2 Specification** — Metamodel descriptors and XML semantics reference the Object Management Group BPMN 2.0.2 specification.

## Generated Code Provenance

Files under `lib/src/generated/` are deterministically generated from the
MIT-licensed upstream moddle JSON descriptors (`bpmn-moddle`, `camunda-bpmn-moddle`,
`zeebe-bpmn-moddle`, `bpmn-in-color-moddle`). See
https://github.com/coimstark/coim-diagramming/blob/main/THIRD_PARTY_NOTICES.md
for verbatim license texts.
