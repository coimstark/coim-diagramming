/// Security configuration for XML parsing to guard against XXE, entity
/// expansion bombs, and resource-exhaustion payloads.
final class XmlSecurityOptions {
  const XmlSecurityOptions({
    this.maxXmlBytes = 50 * 1024 * 1024,
    this.maxTextBytes = 10 * 1024 * 1024,
    this.maxDepth = 256,
    this.maxElements = 500000,
    this.maxAttributesPerElement = 256,
    this.allowDtd = false,
  });

  /// Maximum allowed UTF-8 byte length of input XML (default 50 MiB).
  final int maxXmlBytes;

  /// Maximum total UTF-8 text/CDATA bytes across all nodes (default 10 MiB).
  final int maxTextBytes;

  /// Maximum element nesting depth (default 256).
  final int maxDepth;

  /// Maximum total XML elements in a single document (default 500,000).
  final int maxElements;

  /// Maximum attributes allowed on a single XML element (default 256).
  final int maxAttributesPerElement;

  /// Whether `<!DOCTYPE` or `<!ENTITY` declarations are permitted (default false).
  final bool allowDtd;
}

/// Exception thrown when an XML payload violates [XmlSecurityOptions].
final class BpmnXmlSecurityException implements Exception {
  const BpmnXmlSecurityException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'BpmnXmlSecurityException($code): $message';
}

/// Computes exact UTF-8 encoded byte length in a single zero-allocation pass.
int computeUtf8ByteLength(String text) {
  var bytes = 0;
  final len = text.length;
  for (var i = 0; i < len; i++) {
    final c = text.codeUnitAt(i);
    if (c <= 0x7F) {
      bytes += 1;
    } else if (c <= 0x7FF) {
      bytes += 2;
    } else if (c >= 0xD800 && c <= 0xDBFF && i + 1 < len) {
      final next = text.codeUnitAt(i + 1);
      if (next >= 0xDC00 && next <= 0xDFFF) {
        bytes += 4;
        i++;
      } else {
        bytes += 3;
      }
    } else {
      bytes += 3;
    }
  }
  return bytes;
}

/// Performs fast pre-parse security checks on raw [xml] before streaming.
void validateXmlSecurityPreScan(String xml, XmlSecurityOptions options) {
  if (xml.length > options.maxXmlBytes) {
    throw BpmnXmlSecurityException(
      'XML_SIZE_LIMIT',
      'XML input exceeds maximum allowed size (${options.maxXmlBytes} bytes).',
    );
  }
  if (xml.length * 3 > options.maxXmlBytes &&
      computeUtf8ByteLength(xml) > options.maxXmlBytes) {
    throw BpmnXmlSecurityException(
      'XML_SIZE_LIMIT',
      'XML input exceeds maximum allowed size (${options.maxXmlBytes} bytes).',
    );
  }

  if (!options.allowDtd && _containsForbiddenDtd(xml)) {
    throw const BpmnXmlSecurityException(
      'DTD_FORBIDDEN',
      'XML DOCTYPE and ENTITY declarations are disallowed for security.',
    );
  }
}

bool _matchesAsciiLower(String input, int start, List<int> lowerCodes) {
  if (start + lowerCodes.length > input.length) return false;
  for (var j = 0; j < lowerCodes.length; j++) {
    final cu = input.codeUnitAt(start + j);
    final lowered = (cu >= 0x41 && cu <= 0x5A) ? (cu | 0x20) : cu;
    if (lowered != lowerCodes[j]) return false;
  }
  final afterIdx = start + lowerCodes.length;
  if (afterIdx >= input.length) return true;
  final after = input.codeUnitAt(afterIdx);
  return after <= 0x20 || after == 0x3E /* > */ || after == 0x5B /* [ */;
}

// '<!doctype' and '<!entity'
const List<int> _doctypeLower = <int>[
  0x3C,
  0x21,
  0x64,
  0x6F,
  0x63,
  0x74,
  0x79,
  0x70,
  0x65,
];
const List<int> _entityLower = <int>[
  0x3C,
  0x21,
  0x65,
  0x6E,
  0x74,
  0x69,
  0x74,
  0x79,
];

bool _containsForbiddenDtd(String input) {
  final len = input.length;
  var i = 0;
  while (i < len) {
    if (input.codeUnitAt(i) != 0x3C /* < */ ) {
      i++;
      continue;
    }
    if (i + 3 < len &&
        input.codeUnitAt(i + 1) == 0x21 &&
        input.codeUnitAt(i + 2) == 0x2D &&
        input.codeUnitAt(i + 3) == 0x2D) {
      final end = input.indexOf('-->', i + 4);
      if (end == -1) break;
      i = end + 3;
      continue;
    }
    if (input.startsWith('<![CDATA[', i)) {
      final end = input.indexOf(']]>', i + 9);
      if (end == -1) break;
      i = end + 3;
      continue;
    }
    if (i + 1 < len && input.codeUnitAt(i + 1) == 0x3F /* ? */ ) {
      final end = input.indexOf('?>', i + 2);
      if (end == -1) break;
      i = end + 2;
      continue;
    }
    if (i + 1 < len && input.codeUnitAt(i + 1) == 0x21 /* ! */ ) {
      if (_matchesAsciiLower(input, i, _doctypeLower) ||
          _matchesAsciiLower(input, i, _entityLower)) {
        return true;
      }
    }
    i++;
  }
  return false;
}
