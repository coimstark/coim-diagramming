/// Default XML namespace prefix-to-URI mappings defined by moddle-xml.
const Map<String, String> defaultNamespaceMap = <String, String>{
  'xsi': 'http://www.w3.org/2001/XMLSchema-instance',
  'xml': 'http://www.w3.org/XML/1998/namespace',
};

/// Parsed XML / Moddle qualified name consisting of an optional [prefix],
/// a [localName], and the combined [name] (`prefix:localName` or `localName`).
final class NsName {
  const NsName({
    required this.name,
    required this.prefix,
    required this.localName,
  });

  final String name;
  final String prefix;
  final String localName;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NsName &&
          other.name == name &&
          other.prefix == prefix &&
          other.localName == localName;

  @override
  int get hashCode => Object.hash(name, prefix, localName);

  @override
  String toString() => name;
}

/// Parses a `(prefix:)localName` string into an [NsName], applying
/// [defaultPrefix] when [rawName] has no explicit prefix.
NsName parseNameNs(String rawName, [String defaultPrefix = '']) {
  final idx = rawName.indexOf(':');
  late final String localName;
  late final String prefix;

  if (idx == -1) {
    localName = rawName;
    prefix = defaultPrefix;
  } else {
    final secondIdx = rawName.indexOf(':', idx + 1);
    if (secondIdx != -1) {
      throw ArgumentError(
        'Expected <prefix:localName> or <localName>, got "$rawName"',
      );
    }
    prefix = rawName.substring(0, idx);
    localName = rawName.substring(idx + 1);
  }

  final fullName = prefix.isNotEmpty ? '$prefix:$localName' : localName;
  return NsName(name: fullName, prefix: prefix, localName: localName);
}
