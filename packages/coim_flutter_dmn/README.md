# coim_flutter_dmn

Full native Flutter DMN 1.3 SDK (re-exporting `coim_flutter_dmnviewer`) featuring interactive DRD modeling, a dedicated decision-table editor (desktop grid + smartphone rule cards), FEEL expression editing with live diagnostics, and an interactive evaluator highlighting matched rules and output badges.

## Usage

```dart
import 'package:coim_flutter_dmn/dmn.dart';

final controller = CoimDmnController()..createBlankDiagram();
CoimDmnEditor(controller: controller);
```
