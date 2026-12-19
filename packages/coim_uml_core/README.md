# coim_uml_core

Pure-Dart UML 2.5 semantic model repository (`UmlModel`) supporting **all 14 UML diagram types** with reusable elements shared across diagram views, JSON serialization, practical XMI 2.5 interchange, validation, scene building, and SVG export.

> Note: Not yet published to `pub.dev` in this local workspace release wave.

## Supported 14 Diagram Types

- **Structural (7):** Class, Object, Package, Component, Composite Structure, Deployment, Profile.
- **Behavioral (7):** Use Case, Activity, State Machine, Sequence, Communication, Interaction Overview, Timing.

## XMI 2.5 Compatibility Boundaries

`UmlXmiCodec` imports and exports `uml:Model`, `uml:Package`, `uml:Class`, `uml:Interface`, `uml:Enumeration`, `uml:DataType`, `uml:Component`, `uml:Node`, `uml:Stereotype`, `uml:Actor`, `uml:UseCase`, `uml:StateMachine`/`uml:State`, `uml:Activity`, `uml:Lifeline`, `uml:Property` (attributes), `uml:Operation`, `uml:Generalization`, `uml:Association`, `uml:InterfaceRealization`, `uml:Dependency`, `uml:Include`, and `uml:Extend`. Diagram layout coordinates, combined fragments, timing intervals, and custom vendor profiles are preserved losslessly in `UmlJsonCodec` and round-tripped via `<xmi:Extension>` when using `UmlXmiCodec`.
