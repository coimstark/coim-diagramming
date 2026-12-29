# Changelog

## 0.2.0

`coim_diagram_core` now contains the whole pure-Dart engine: the eight diagram domains,
FEEL, and the collaboration protocol, client, and validators.

- **Breaking:** import paths changed. See the
  [import reference](https://github.com/coimstark/coim-diagramming/blob/main/docs/migration-and-versioning.md).
- **Breaking:** Coim JSON documents carry a `format` key such as `coim-dmn/1.0`, and
  importers reject documents without it.
- **Breaking:** `CollabServerDomainValidator` is now `CollabDomainValidator`, and validators
  are named `BpmnCollabValidator`, `ErdCollabValidator`, and so on.
- Fixed BPMN and ERD validation rejecting edits to elements restored by undo.

## 0.1.0

- First release: the generic diagram editing engine.
