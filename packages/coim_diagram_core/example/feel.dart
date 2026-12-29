import 'package:coim_diagram_core/feel.dart';

void main() {
  final res = FeelParser.parse('= orderTotal > 100 and region = "APAC"');
  print('FEEL valid: ${res.isValid}, tokens: ${res.tokens.length}');
}
