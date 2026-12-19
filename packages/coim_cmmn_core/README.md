# coim_cmmn_core

Pure-Dart OMG CMMN 1.1 semantic model, XML (`cmmn:definitions` + `cmmndi:CMMNDI`) and JSON codecs, validator, read-only scene builder, and SVG exporter.

> Note: Not yet published to `pub.dev` in this local workspace release wave.

## Supported Constructs

- Cases, `casePlanModel`, nested stages, planning tables, and discretionary items.
- Tasks (`generic`, `human`, `process`, `decision`, `case`), milestones, and event listeners (`generic`, `timer`, `user`).
- Sentries with `planItemOnPart` (`standardEvent`) + `ifPart`, plus entry (white diamond) and exit (black diamond) criteria.
- Case file items, roles, text annotations, and associations.
- Plan item control markers (`required`, `repetition`, `manualActivation`, `autoComplete`).
- Application-driven lifecycle states (`available`, `enabled`, `active`, `completed`, `terminated`, `failed`, `suspended`).

## Compatibility Boundaries

- Preserves unknown extension attributes and unrecognized root XML fragments on import/export.
- Does not embed an execution engine; lifecycle monitoring is driven by external application data.
