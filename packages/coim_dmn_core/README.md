# coim_dmn_core

Pure-Dart DMN 1.3 semantic model, OMG DMN/DMNDI XML codec, JSON codec, structural validator, headless read-only DRD viewer, scene builder, and SVG exporter.

Zero Flutter, WebView, or editing engine dependencies.

## Usage

```dart
import 'package:coim_dmn_core/coim_dmn_core.dart';

final viewer = HeadlessDmnViewer()..importXml(xmlString);
final issues = viewer.validate();
final svg = viewer.exportSvg();
viewer.dispose();
```
