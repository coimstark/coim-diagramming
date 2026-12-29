# Third-Party Notices for `coim_diagram_core`

Original Coim code is licensed under the MIT License. It is a native Dart and Flutter
implementation and bundles no JavaScript, fonts, or browser runtime. Parts of its behavior
follow the projects below. Full license texts and pinned commits
are in the repository's
[THIRD_PARTY_NOTICES.md](https://github.com/coimstark/coim-diagramming/blob/main/THIRD_PARTY_NOTICES.md).

## Generic engine

- **`diagram-js` (15.30.1, `067dd3cb625b`)**: MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`object-refs` (0.4.0, `c595c5e61e68`)**: MIT License, Copyright (c) 2014-present Niklas Lindemann / bpmn-io.
- **`path-intersection` (4.2.1, `fb9ea94dbcf0`)**: MIT License.
- **`didi` (12.0.0, `92e03dd919bc`)**: MIT License.
- **`ids` (3.0.2, `e1bb6677569c`)**: MIT License.

## BPMN

- **`bpmn-moddle` (10.4.0, `045efd23c501`)**: MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`moddle` (8.2.1, `fb53497515b2`)**: MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`moddle-xml` (13.0.0, `9487fea85c52`)**: MIT License, Copyright (c) 2014-present Camunda Services GmbH.
- **`bpmn-in-color-moddle` (0.2.0, `c5ccb4288ff7`)**: MIT License.
- **`camunda-bpmn-moddle` (8.0.2, `44113884e6da`)**: MIT License, Copyright (c) Camunda Services GmbH.
- **`zeebe-bpmn-moddle` (2.1.0, `4f26dbfd19d7`)**: MIT License, Copyright (c) Camunda Services GmbH.
- **`bpmn-js` (18.33.1, `ec91aa7407a6`)**: bpmn.io License, Copyright (c) 2014-present Camunda Services GmbH.
- **`bpmn-js-headless` (0.2.0, `1b806a6219f0`)**: behavioral reference for headless modeling.
- **`bpmn-auto-layout` (2.0.0-alpha.2, `b708f69cacc5`)**: MIT License.
- **`bpmn-js-differ` (4.0.0, `f0d4e3043bc5`)**: MIT License.
- **`bpmnlint` (12.2.0, `bbebb52d86da`)**: MIT License.
- **`bpmn-js-token-simulation` (1.1.0, `03e8b48fb467`)**: MIT License.
- **`extract-process-variables` (2.2.1, `549fce561814`)**: MIT License.
- **OMG BPMN 2.0.2 specification**.

Files under `lib/src/bpmn/metamodel/generated/` are generated from the MIT-licensed
descriptors of `bpmn-moddle`, `camunda-bpmn-moddle`, `zeebe-bpmn-moddle`, and
`bpmn-in-color-moddle`.

## FEEL, DMN, CMMN, and UML

These are design references only; no code from them is included.

- **OMG DMN 1.3**, **OMG CMMN 1.1**, **OMG UML 2.5.1**, and **OMG XMI 2.5.1** specifications.
- **`dmn-moddle`** and **`cmmn-moddle`** (MIT License), **`dmn-js`** and **`cmmn-js`** (bpmn.io License).
- **`feelers`** and **`lezer-feel`** grammar concepts.
