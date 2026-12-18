## Summary

<!-- Briefly describe what this PR changes and why. -->

## Affected Packages

- [ ] Foundation (`coim_diagram_scene`, `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_diagram_flutter`)
- [ ] BPMN (`coim_bpmn_moddle`, `coim_feel`, `coim_bpmn_viewer_core`, `coim_bpmn_modeler`, `coim_flutter_bpmnviewer`, `coim_flutter_bpmn`)
- [ ] ERD (`coim_erd_core`, `coim_erd_modeler`, `coim_flutter_erdviewer`, `coim_flutter_erd`)
- [ ] Collaboration (`coim_collab_core`, `coim_collab_server`, `coim_flutter_collab`, `coim_bpmn_collab`, `coim_erd_collab`)
- [ ] Docs / Website / Tooling

## Verification Checklist

- [ ] `dart analyze` and `flutter analyze` report zero issues
- [ ] Relevant unit, widget, and integration tests pass
- [ ] No forbidden cross-tier or runtime dependencies introduced (pure-Dart, viewer-only, domain isolation)
- [ ] Codegen determinism verified (`dart run tools/codegen/bin/verify_codegen.dart`) if moddle descriptors changed
- [ ] Differential oracles verified (`--verify-oracle`) if BPMN behavior changed
