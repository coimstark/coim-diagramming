/// Built-in Moddle primitive and generic types.
const Set<String> builtInTypes = <String>{
  'String',
  'Boolean',
  'Integer',
  'Real',
  'Element',
};

/// Built-in simple scalar types that serialize as XML attributes or text.
const Set<String> simpleTypes = <String>{
  'String',
  'Boolean',
  'Integer',
  'Real',
};

/// Returns `true` if [type] is a built-in Moddle type.
bool isBuiltInType(String type) => builtInTypes.contains(type);

/// Returns `true` if [type] is a built-in simple scalar type.
bool isSimpleType(String type) => simpleTypes.contains(type);

/// Coerces an XML string [value] into its Dart runtime representation for
/// built-in simple [type]s, matching `moddle`'s `coerceType` semantics.
Object? coerceType(String type, String value) {
  switch (type) {
    case 'String':
      return value;
    case 'Boolean':
      return value == 'true';
    case 'Integer':
      return int.tryParse(value.trim());
    case 'Real':
      return double.tryParse(value.trim());
    default:
      return value;
  }
}

/// Converts a Dart runtime value back to its canonical XML string form.
String formatSimpleValue(Object value) {
  if (value is bool) {
    return value ? 'true' : 'false';
  }
  if (value is double && value == value.truncateToDouble()) {
    // Match JS String(number) for whole-valued floats like 100.0 -> "100".
    if (value.isFinite) {
      return value.toInt().toString();
    }
  }
  return value.toString();
}
