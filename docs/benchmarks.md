# Performance Benchmarks

All measurements below were collected directly from the reproducible benchmark harnesses against the actual workspace packages.

## Environment & Methodology

- **Hardware**: Apple M4 Max (14 CPU cores, 36 GB RAM)
- **OS**: macOS 27.2 (`26B123`, `macos_arm64`)
- **Toolchain**: Flutter `3.50.3` (stable, Metal Impeller backend), Dart `3.14.3`
- **Build modes measured**:
  - Pure-Dart Native AOT (`dart compile exe benchmarks/bin/run_benchmarks.dart`)
  - Flutter Profile AOT (`flutter build macos --profile -t lib/perf_benchmark_main.dart`) using `SchedulerBinding.instance.addTimingsCallback` across live frames (reporting real `FrameTiming.buildDuration` UI thread and `FrameTiming.rasterDuration` GPU raster thread percentiles).
- **Synthetic test diagrams**: Generated BPMN 2.0.2 + BPMNDI processes laid out in a 25-column grid (`50`, `250`, `500`, `2,500`, and `5,000` flow nodes corresponding to **`101`, `501`, `1,001`, `5,001`, and `10,001` total diagram elements** including shapes, sequence flows, and external labels), plus a **Complex Topology** containing multi-Pool collaborations, nested Lanes, 3-level nested SubProcesses, cross-pool MessageFlows, multiline labels, and dense `camunda:properties` extension payloads, plus a **Concurrent Token Simulation** parallel/inclusive + SubProcess workload.
- **Timing boundary distinction (Pure-Dart vs Flutter)**:
  - **Pure-Dart AOT** times raw headless engine execution (`BpmnModdle.fromXmlSync`/`toXmlSync`, `HeadlessBpmnModeler.importXmlSync`, `CommandStack`, `ManhattanLayout`, `SpatialIndex`, `BpmnDiffer`, `BpmnLinter`, `BpmnSvgExporter`, `BpmnAutoLayout`, `BpmnTokenSimulator`) without Flutter UI or GPU overhead. Notice Pure-Dart `Import ms` (`11.16 ms` at 1,001 elements, `222.02 ms` at 10,001 elements) excludes Flutter's widget build, `TextPainter` layout, and GPU shader/rasterization pipeline.
  - **Flutter Profile AOT** times full mounted `BpmnModeler` frames (`Import + First Render ms` includes XML parse + model import + `DiagramSceneController` spatial rebuild + initial Flutter build/layout + 2 rendered vsync frames; Pan/Zoom/Drag report true UI-thread `buildDuration` and GPU-thread `rasterDuration` percentiles). Notice at 10,001 elements, Flutter `Import+Render` takes `166.54 ms` while viewport culling keeps Pan UI `p50/p95` at `4.48/4.86 ms` (`100%` within `8.33 ms`).
- **Mobile note**: Hardware frame-timing measurements below were captured on `macos_arm64`; physical iOS/Android SoC frame budgets depend on device GPU/CPU tier and are not extrapolated here.

## Reproduce

```bash
# Pure-Dart AOT compiled benchmark (101 .. 10,001 elements + Complex Topology + Simulation + Session Stability)
dart compile exe benchmarks/bin/run_benchmarks.dart -o benchmarks/bpmn_bench_aot && ./benchmarks/bpmn_bench_aot && rm -f benchmarks/bpmn_bench_aot

# Flutter Profile AOT frame-timing benchmark (macOS ARM64 Metal Impeller)
(cd example && flutter build macos --profile -t lib/perf_benchmark_main.dart && ./build/macos/Build/Products/Profile/bpmn_example.app/Contents/MacOS/bpmn_example)
```

## 1. Pure-Dart Engine Scaling (Dart AOT, `macos_arm64`)

| Nodes | Total Els | XML (KB) | Parse ms (MB/s) | Serialize ms (MB/s) | Import ms | Create ms (p50/p95) | Move ms (p50/p95) | Undo ms (p50/p95) | Redo ms (p50/p95) | Route us (p50/p95) | Spatial us (p50/p95/p99) | Select 1/250 (us) | Diff (ms) | Lint (ms) | SVG Export (ms) | AutoLayout (ms) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 50 | 101 | 24.7 | 0.91 (26.6) | 0.63 (38.3) | 1.00 | 0.025/0.029 | 0.032/0.036 | 0.004/0.005 | 0.004/0.004 | 9.0/12.0 | 0.0/0.0/0.0 | 1.0/2.0 | 0.46 | 0.46 | 0.92 | 1.59 |
| 250 | 501 | 124.8 | 3.48 (35.0) | 2.60 (46.9) | 5.22 | 0.050/0.054 | 0.055/0.059 | 0.005/0.006 | 0.006/0.006 | 14.0/18.0 | 1.0/1.0/2.0 | 1.0/16.0 | 2.18 | 2.13 | 4.35 | 8.26 |
| 500 | 1,001 | 251.1 | 7.05 (34.8) | 5.13 (47.8) | 11.16 | 0.086/0.099 | 0.084/0.093 | 0.008/0.008 | 0.008/0.010 | 20.0/22.0 | 2.0/2.0/2.0 | 1.0/18.0 | 4.62 | 4.17 | 9.06 | 19.71 |
| 2,500 | 5,001 | 1,279.5 | 36.49 (34.2) | 32.54 (38.4) | 84.39 | 0.299/0.316 | 0.297/0.309 | 0.021/0.023 | 0.026/0.028 | 60.0/71.0 | 3.0/4.0/5.0 | 1.0/15.0 | 21.91 | 22.37 | 48.06 | - |
| 5,000 | 10,001 | 2,576.3 | 74.61 (33.7) | 65.30 (38.5) | 222.02 | 0.588/0.845 | 0.581/0.611 | 0.041/0.049 | 0.050/0.054 | 111.0/123.0 | 1.0/2.0/2.0 | 1.0/16.0 | 44.65 | 46.91 | 96.39 | - |

## 2. Complex Topology, Concurrent Simulation & Session Stability (Dart AOT)

- **Complex Collaboration Topology** (2 Pools, nested Lanes, 3-level nested SubProcesses, cross-pool MessageFlows, multiline labels, 40 `camunda:properties` extension entries; `30.6 KB`, `106` elements):
  - Parse: `0.79 ms` (`38.0 MB/s`) | Serialize: `0.59 ms` | Import: `1.12 ms` | Diff: `0.47 ms` | Lint: `0.49 ms` | SVG: `0.39 ms`
- **Concurrent Token Simulation** (parallel 3-branch split with inner SubProcess execution + join, 20-run mean):
  - `0.016 ms/run` (`13` steps/run)
- **Memory & Disposal Check (10x 1,001-element Import/Dispose Cycles)**:
  - RSS `102.1 MB` before -> `101.3 MB` after 5 cycles -> `101.8 MB` after 10 cycles (`168.6 MB` peak `maxRss`).
- **20x Document Switch + 200-step Edit/Undo/Redo Session** (alternating Complex Collaboration & 1,001-element documents, 50 create + 50 property update + 50 undo + 50 redo):
  - Session commands total: `1.72 ms` | RSS `100.3 MB` -> `100.3 MB` (`0.0 MB` net growth, peak `168.6 MB`).

## 3. Flutter Profile AOT Frame-Timing Results (macOS ARM64 Metal Impeller, 1280x800)

Measured inside live `BpmnModeler` (Metal Impeller):

| Workload | Total Els | Import + Render (ms) | Pan UI p50/p95 (ms) | Pan Raster p50/p95 (ms) | Pan <=16.67ms / <=8.33ms | Zoom UI p50/p95 (ms) | Zoom Raster p50/p95 (ms) | Drag Preview UI/Raster p50 (ms) | HitTest p50/p95 (us) | RenderCache (Paths/Text) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 50 Nodes | 101 | 10.67 | 1.50/1.80 | 0.47/0.61 | 100%/100% | 1.63/3.29 | 0.47/1.82 | 0.65/1.12 | 1 / 6 | 45 / 16 |
| 250 Nodes | 501 | 19.65 | 2.17/2.65 | 0.74/0.83 | 100%/100% | 2.04/3.19 | 1.09/1.67 | 0.30/0.64 | 1 / 4 | 234 / 79 |
| 500 Nodes | 1,001 | 24.39 | 2.11/2.54 | 0.81/0.93 | 100%/100% | 2.34/3.39 | 0.88/1.29 | 0.56/1.85 | 2 / 5 | 234 / 79 |
| 2,500 Nodes | 5,001 | 87.30 | 3.22/4.12 | 2.11/4.30 | 100%/100% | 3.35/4.21 | 2.09/2.48 | 0.30/2.04 | 0 / 3 | 234 / 79 |
| 5,000 Nodes | 10,001 | 166.54 | 4.48/4.86 | 3.66/3.94 | 100%/100% | 4.60/5.38 | 3.61/4.22 | 0.27/3.68 | 2 / 3 | 234 / 79 |
| Complex (2 Pools + 3-Sub + Ext) | 25 | 10.09 | 1.35/3.01 | 0.43/0.59 | 100%/100% | 1.41/1.75 | 0.45/1.61 | - / - | - / - | 3 / 13 |

## 4. Profile-Guided Optimizations (Measured Before vs After at 10,001 Elements)

| Metric (5,000 Nodes / 10,001 Elements) | Initial Baseline (Profile) | Hardened SDK (Profile) | Improvement |
| --- | ---: | ---: | ---: |
| Flutter `Import + First Render` | 11,267.96 ms | **166.54 ms** | **67.7x faster** |
| Flutter 5,001 Elements `Import + First Render` | 2,466.40 ms | **87.30 ms** | **28.3x faster** |
| Pan UI Thread `p50 / p95` | 8.41 / 9.61 ms | **4.48 / 4.86 ms** | **1.9x faster** |
| Pan Raster Thread `p50 / p95` | 7.63 / 8.35 ms | **3.66 / 3.94 ms** | **2.1x faster** |
| Pan frames within `<= 8.33 ms` (120 Hz budget) | 41% | **100%** | **+59 pp** |
| Drag Preview UI Thread `p50` | 3.62 ms | **0.27 ms** | **13.4x faster** |
| Pure-Dart AOT `importXmlSync` | 311.05 ms | **222.02 ms** | **1.40x faster** |

## 5. Measured Release Footprints & Dependency Isolation (`macos_arm64 --release`)

Measured via `python3 tools/benchmarks/measure_footprint.py` against 7 clean
standalone Flutter apps outside the monorepo resolving release-form `.tar.gz`
archives over a staged loopback `PUB_HOSTED_URL` server (**zero**
`dependency_overrides`, **zero** `path:` dependencies). Saved in
[`benchmarks/footprint_results.json`](../benchmarks/footprint_results.json).

| App Profile | Total Pkgs | `coim_*` Pkgs | `App.framework` (KiB) | Delta vs Baseline (KiB) | `.app` Bundle (MiB) | Forbidden Verified Absent |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `app_01_empty_baseline` | 8 | 0 | 6,182.4 | +0.0 | 36.12 | 4 |
| `app_02_bpmn_viewer_only` | 15 | 5 | 11,115.1 | **+4,932.7** | 40.94 | 13 |
| `app_03_bpmn_full_sdk` | 20 | 10 | 15,679.4 | **+9,497.1** | 45.40 | 9 |
| `app_04_erd_viewer_only` | 12 | 4 | 10,154.1 | **+3,971.8** | 40.00 | 14 |
| `app_05_erd_full_sdk` | 16 | 8 | 11,979.9 | **+5,797.5** | 41.79 | 11 |
| `app_06_collab_bpmn` | 24 | 14 | 15,903.6 | **+9,721.3** | 45.62 | 5 |
| `app_07_live_readonly_bpmn_viewer` | 17 | 7 | 11,435.4 | **+5,253.0** | 41.25 | 10 |

Key takeaways:
- **BPMN viewer-only (`coim_flutter_bpmnviewer`)** adds **48.1% less** AOT delta than the full BPMN SDK (`+4.82 MiB` vs `+9.27 MiB`, saving `4.46 MiB` and 5 `coim_*` packages).
- **ERD viewer-only (`coim_flutter_erdviewer`)** adds **31.5% less** AOT delta than the full ERD SDK (`+3.88 MiB` vs `+5.66 MiB`, saving `1.78 MiB` and 4 `coim_*` packages).
- **Collaboration-enabled BPMN (`app_06_collab_bpmn`)** wires `CollabSessionController`, `WebSocketCollabTransport`, `BpmnCollabAdapter`, `CoimCollabCanvasBridge`, `CoimCollabPresencePainter`, `CoimCollabParticipantBar`, `CoimCollabConflictBanner`, `CoimCollabCommentsPanel`, `CoimCollabCommentBadges`, and `CoimCollabHistoryDrawer` — adding **`+224.2 KiB`** AOT delta over `app_03_bpmn_full_sdk`.
- **Live read-only BPMN monitoring (`app_07_live_readonly_bpmn_viewer`)** wires `CollabSessionController` (viewer role), `WebSocketCollabTransport`, `CollabReadOnlyBridge`, `CoimCollabCanvasBridge`, `CoimCollabPresencePainter`, `CoimCollabParticipantBar`, and `CoimCollabCommentBadges` — adding **`+320.3 KiB`** over `app_02_bpmn_viewer_only` while pulling strictly 7 `coim_*` packages with **zero** `coim_bpmn_modeler`, `coim_diagram_core`, `coim_diagram_flutter`, or `coim_feel` (and staying **4.14 MiB smaller** than `app_03_bpmn_full_sdk`).
- **Methodology correction:** An earlier probe revision only referenced collaboration types via `debugPrint('$Type')`, allowing Flutter AOT tree-shaking to eliminate collaboration runtime code (resulting in identical sizes). Probes `app_06` and `app_07` now instantiate and mount full runtime collaboration widget trees.

## 6. Ecosystem Benchmarks (ERD, Viewer vs Modeler, Collaboration — Native AOT)

Measured via Native AOT compilation (`dart compile exe benchmarks/bin/run_ecosystem_benchmarks.dart`) on `macos_arm64` (Dart `3.14.3`). Saved in [`benchmarks/ecosystem_results.json`](../benchmarks/ecosystem_results.json).

- **BPMN 500-Node (`1,000` elements) Viewer vs Modeler (5 equal warmups each, 20 alternating timed runs + isolated subprocess RSS):**
  - `HeadlessBpmnViewer`: init `0.123 ms` median (`0.126 ms` mean, `0.139 ms` p95) | `importXmlSync` **`8.27 ms`** median (`8.30 ms` mean, `8.56 ms` p95) | isolated subprocess `maxRss = 57.0 MiB` (`56.5 MiB` current RSS)
  - `HeadlessBpmnModeler`: init `0.209 ms` median (`0.206 ms` mean, `0.225 ms` p95) | `importXmlSync` **`8.38 ms`** median (`8.35 ms` mean, `8.49 ms` p95) | isolated subprocess `maxRss = 58.1 MiB` (`55.6 MiB` current RSS)
  - **Methodology correction:** An earlier run executed inside the Dart JIT VM with 1 warmup and 1 timed run, causing `HeadlessBpmnViewer` (`23.96 ms`) to pay cold JIT compilation before `HeadlessBpmnModeler` (`16.25 ms`) executed. Under Native AOT with equal warmup and alternating runs, `HeadlessBpmnViewer` initializes **41% faster** (`0.123 ms` vs `0.209 ms`), imports slightly faster at median (`8.27 ms` vs `8.38 ms`), and peaks slightly lower in RSS (`57.0 MiB` vs `58.1 MiB`).
- **ERD Multi-Schema SQL Benchmarks (Native AOT):**

| Tables | Relationships | SQL Bytes | JSON Bytes | Parse (ms) | AutoLayout (ms) | Scene Build (ms) | Validate (ms) | JSON Round-Trip (ms) |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100 | 99 | 20,433 | 76,960 | 1.90 | 0.08 | 0.13 | 0.10 | 1.09 |
| 500 | 499 | 103,232 | 389,468 | 8.89 | 0.29 | 0.54 | 1.23 | 5.38 |
| 1,000 | 999 | 206,732 | 780,977 | 25.29 | 0.55 | 1.17 | 4.90 | 12.92 |

- **Live Collaboration Loopback WebSocket (`1,000` burst ops, `maxOpsPerSecond: 10000`, Native AOT):**
  - Delivered: **`1,000 / 1,000`** (`66.76 ms` total wall time, `1.28 MiB` RSS delta)
  - Wire payload: **`293.2 B/op`** average
  - Broadcast latency: `p50 = 49.64 ms`, `p95 = 56.61 ms`, `p99 = 57.23 ms` (burst-queued)
  - Cold reconnect catch-up to `rev 1,000`: **`9.03 ms`**
