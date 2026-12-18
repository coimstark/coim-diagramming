# Migration & Versioning Policy

## Semantic Versioning Across 19 Packages

During the `0.x` series (`0.1.0` initial public launch), Coim follows conservative SemVer:

- **Patch (`0.1.x`):** Bug fixes, rendering refinements, doc improvements, non-breaking performance fixes.
- **Minor (`0.x.0`):** New capabilities or additive APIs; may include coordinated breaking API changes across the ecosystem when documented in `CHANGELOG.md`.
- **Major (`1.0.0`+):** Stable long-term API commitment with strict SemVer compatibility guarantees.

All 19 packages share version `0.1.0` at initial launch and declare compatible `^0.1.0` constraints on internal Coim dependencies.

## Migrating from Pre-Coim `bpmn-dart` (`baseline-bpmn-dart-v0.1.0`)

| Old Package Name | New Public / Shared Coim Package(s) |
| --- | --- |
| `diagram_core` | `coim_diagram_scene` (read-only) + `coim_diagram_core` (editing) |
| `diagram_flutter` | `coim_diagram_flutter_viewer` (read-only) + `coim_diagram_flutter` (editing) |
| `bpmn_moddle` | `coim_bpmn_moddle` |
| `bpmn_modeler` | `coim_bpmn_viewer_core` + `coim_feel` + `coim_bpmn_modeler` |
| `bpmn_flutter` | `coim_flutter_bpmnviewer` (viewer-only) or `coim_flutter_bpmn` (full SDK, re-exports viewer) |

Import paths for public Flutter consumers:

```dart
// Viewer-only BPMN (zero editor deps)
import 'package:coim_flutter_bpmnviewer/bpmnviewer.dart';

// Full BPMN SDK (re-exports viewer)
import 'package:coim_flutter_bpmn/bpmn.dart';

// Viewer-only ERD (zero editor/BPMN deps)
import 'package:coim_flutter_erdviewer/erdviewer.dart';

// Full ERD SDK (re-exports viewer)
import 'package:coim_flutter_erd/erd.dart';
```

## Automated Future Package Releases (OIDC)

Once `0.1.0` is published under the `coim.uk` verified publisher, future releases use GitHub Actions OIDC (`id-token: write`) via `.github/workflows/publish-package.yml` with **package-specific tags**:

```text
<package_name>-v<version>
# e.g. coim_flutter_bpmn-v0.1.1
```

Ecosystem showcase releases use the non-overlapping tag prefix:

```text
coim-ecosystem-v<version>
# e.g. coim-ecosystem-v0.1.0
```

Because tag patterns are disjoint, creating a GitHub ecosystem release never triggers duplicate `pub.dev` uploads.

## Releasing Dependent Packages in Order

When bumping multiple interdependent packages together, follow the 4-tier topological order in [`tools/release/release_manifest.json`](../tools/release/release_manifest.json) and verify each tier is indexed on `https://pub.dev/api/packages/<pkg>` before tagging the next tier:

1. **Tier 1:** `coim_diagram_scene`, `coim_bpmn_moddle`, `coim_feel`
2. **Tier 2:** `coim_diagram_core`, `coim_diagram_flutter_viewer`, `coim_bpmn_viewer_core`, `coim_erd_core`, `coim_collab_core`
3. **Tier 3:** `coim_diagram_flutter`, `coim_bpmn_modeler`, `coim_erd_modeler`, `coim_flutter_bpmnviewer`, `coim_flutter_erdviewer`, `coim_collab_server`, `coim_flutter_collab`
4. **Tier 4:** `coim_flutter_bpmn`, `coim_flutter_erd`, `coim_bpmn_collab`, `coim_erd_collab`
