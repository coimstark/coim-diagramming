# coim_dmn_collab

Pure-Dart DMN 1.3 collaboration adapter and server-side structural validator built on `coim_collab_core` and `coim_collab_server`.

> Note: Not yet published to `pub.dev` in this local workspace release wave.

## Features

- Maps `HeadlessDmnModeler` transactions (DRD nodes, requirements, decision tables, boxed expressions, moves, and resizes) to revisioned `CollabOperation`s.
- Emits inverse mutations so selective per-user undo reverts only that user's edits.
- Validates incoming connections on the server via `DmnCollabServerValidator`.
