# coim_feel

**Tier 1 · Pure-Dart FEEL Tooling** · Part of the [Coim Native Diagramming Ecosystem](https://diagrams.coim.uk)

Standalone pure-Dart FEEL (Friendly Enough Expression Language) parser, syntax diagnostic reporter, highlighter tokenizer, and context-aware autocomplete engine.

## Why Choose `coim_feel`

Built for BPMN/Zeebe/DMN expression fields and reusable in any Dart or Flutter app needing FEEL syntax validation and cursor-aware suggestions without CodeMirror, Monaco, or JS.

## Installation

```sh
dart pub add coim_feel
```

## Quick Start

```dart
import 'package:coim_feel/coim_feel.dart';

void main() {
  final result = FeelParser.parse('= orderTotal > 100 and region = "APAC"');
  print('Valid: ${result.isValid}, tokens: ${result.tokens.length}');
}
```

## Capabilities

- Lexical tokenizer and recursive parser covering paths, contexts, lists, ranges, temporal expressions, and operators
- Exact error span diagnostics for inline editor underlines and validation
- Context-aware autocomplete for variables, built-in functions, and operators
- Zero third-party JS runtime or Flutter dependencies

## Platform Support

| Platform | Status | Runtime |
| --- | --- | --- |
| Android | Supported | Native Dart / Flutter (no WebView) |
| iOS & iPadOS | Supported | Native Dart / Flutter (no WebView) |
| macOS | Supported | Native Dart / Flutter (no WebView) |
| Windows | Supported | Native Dart / Flutter (no WebView) |
| Linux | Supported | Native Dart / Flutter (no WebView) |
| Web | Not supported | Native-only package |

## Ecosystem Boundaries

- **Excluded dependencies:** Language editing, diagnostics, and completion only — does not bundle a full DMN execution engine or Flutter UI.
- **Related packages:**
- `coim_bpmn_modeler`
- `coim_flutter_bpmn`

## Documentation & Links

- Website & Guides: [https://diagrams.coim.uk](https://diagrams.coim.uk)
- API Reference: [https://diagrams.coim.uk/api/coim_feel/](https://diagrams.coim.uk/api/coim_feel/)
- Source Code: [https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_feel](https://github.com/coimstark/coim-diagramming/tree/main/packages/coim_feel)
- Issue Tracker: [https://github.com/coimstark/coim-diagramming/issues](https://github.com/coimstark/coim-diagramming/issues)

## License & Attribution

Original Coim source code is licensed under the [MIT License](LICENSE). See [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) for upstream notices and provenance.
