/// Process variable metadata surfaced to FEEL autocomplete and diagnostics,
/// ported from upstream `@bpmn-io/extract-process-variables`.
final class FeelVariableInfo {
  const FeelVariableInfo({
    required this.name,
    this.type = 'Any',
    this.detail,
    this.originElementId,
    this.children = const <FeelVariableInfo>[],
  });

  final String name;
  final String type;
  final String? detail;
  final String? originElementId;
  final List<FeelVariableInfo> children;
}
