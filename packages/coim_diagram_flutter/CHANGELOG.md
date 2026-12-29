# Changelog

## 0.2.0

`coim_diagram_flutter` is now the complete Coim SDK for Flutter. It contains the viewers
and editors for BPMN, ERD, DMN, CMMN, UML, flowchart, mind map, and workflow diagrams,
and the optional collaboration widgets. Everything except the BPMN viewer is published for
the first time.

- **Breaking:** import paths changed. See the
  [import reference](https://github.com/coimstark/coim-diagramming/blob/main/docs/migration-and-versioning.md).
- **Breaking:** Coim JSON documents carry a `format` key such as `coim-dmn/1.0`, and
  importers reject documents without it.

## 0.1.0

- First release: the generic interactive diagram canvas.
