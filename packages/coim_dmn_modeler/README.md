# coim_dmn_modeler

Pure-Dart headless DMN 1.3 modeling engine featuring transactional undo/redo commands, OMG DMN connection legality rules, layered DRD auto-layout, and native FEEL-powered decision evaluation across all 7 hit policies (`UNIQUE`, `FIRST`, `PRIORITY`, `ANY`, `COLLECT`, `RULE ORDER`, `OUTPUT ORDER`).

## Usage

```dart
import 'package:coim_dmn_modeler/coim_dmn_modeler.dart';

final modeler = HeadlessDmnModeler()..createBlankDiagram();
final res = modeler.evaluate({'season': 'Winter', 'guestCount': 4});
print(res.outputs);
modeler.dispose();
```
