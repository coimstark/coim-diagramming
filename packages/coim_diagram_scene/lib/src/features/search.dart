import '../core/element_registry.dart';
import '../model/diagram_element.dart';

/// Highlighted token span in a search result.
final class SearchToken {
  const SearchToken({required this.value, required this.matched});

  final String value;
  final bool matched;
}

/// Ranked element search hit matching `diagram-js/lib/features/search`.
final class DiagramSearchResult {
  const DiagramSearchResult({
    required this.element,
    required this.primaryTokens,
    required this.secondaryTokens,
    required this.score,
  });

  final DiagramElement element;
  final List<SearchToken> primaryTokens;
  final List<SearchToken> secondaryTokens;
  final int score;
}

/// Provider supplying searchable primary/secondary text for a [DiagramElement].
abstract interface class SearchProvider {
  List<DiagramSearchResult> find(String pattern);
}

/// Default element search implementation scanning element IDs, types, and
/// labels via [ElementRegistry].
class DiagramSearch {
  DiagramSearch(this._elementRegistry);

  final ElementRegistry _elementRegistry;
  final List<SearchProvider> _providers = <SearchProvider>[];

  void registerProvider(SearchProvider provider) {
    _providers.add(provider);
  }

  /// Searches registered providers and built-in ID/type/label matching,
  /// returning deduplicated hits sorted by relevance score.
  List<DiagramSearchResult> find(
    String pattern, {
    String Function(DiagramElement element)? labelExtractor,
  }) {
    final trimmed = pattern.trim();
    if (trimmed.isEmpty) return const <DiagramSearchResult>[];

    final byId = <String, DiagramSearchResult>{};
    if (_providers.isNotEmpty) {
      for (final p in _providers) {
        for (final hit in p.find(trimmed)) {
          final existing = byId[hit.element.id];
          if (existing == null || hit.score > existing.score) {
            byId[hit.element.id] = hit;
          }
        }
      }
      final combined = byId.values.toList()
        ..sort((a, b) => b.score.compareTo(a.score));
      return combined;
    }

    final needle = trimmed.toLowerCase();
    final words = needle
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final results = <DiagramSearchResult>[];

    for (final el in _elementRegistry.getAll()) {
      if (el.isRoot || el.isLabel) continue;
      final attachedLabelText =
          (el.label?.metadata['text'] as String?) ??
          (el.label?.metadata['name'] as String?) ??
          '';
      final label =
          labelExtractor?.call(el) ??
          (attachedLabelText.isNotEmpty
              ? attachedLabelText
              : ((el.metadata['name'] as String?) ?? ''));
      final idLower = el.id.toLowerCase();
      final labelLower = label.toLowerCase();
      final typeLower = el.type.toLowerCase();

      final allWordsMatchLabel =
          labelLower.isNotEmpty && words.every(labelLower.contains);
      final allWordsMatchId = words.every(idLower.contains);
      final allWordsMatchType =
          typeLower.isNotEmpty && words.every(typeLower.contains);
      if (!allWordsMatchLabel && !allWordsMatchId && !allWordsMatchType) {
        continue;
      }

      var score = 0;
      if (labelLower == needle || idLower == needle) score += 100;
      if (labelLower.startsWith(needle)) score += 50;
      if (allWordsMatchLabel) score += 30;
      if (idLower.startsWith(needle)) score += 20;
      if (allWordsMatchId) score += 10;
      if (allWordsMatchType) score += 5;

      results.add(
        DiagramSearchResult(
          element: el,
          primaryTokens: _tokenize(
            label.isNotEmpty ? label : (el.type.isNotEmpty ? el.type : el.id),
            words,
          ),
          secondaryTokens: _tokenize(el.id, words),
          score: score,
        ),
      );
    }

    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }

  static List<SearchToken> _tokenize(String text, List<String> words) {
    if (text.isEmpty) return const <SearchToken>[];
    if (words.isEmpty) {
      return <SearchToken>[SearchToken(value: text, matched: false)];
    }
    final lower = text.toLowerCase();
    final intervals = <(int, int)>[];
    for (final w in words) {
      var start = 0;
      while (true) {
        final idx = lower.indexOf(w, start);
        if (idx == -1) break;
        intervals.add((idx, idx + w.length));
        start = idx + w.length;
      }
    }
    if (intervals.isEmpty) {
      return <SearchToken>[SearchToken(value: text, matched: false)];
    }
    intervals.sort((a, b) => a.$1.compareTo(b.$1));
    final merged = <(int, int)>[intervals.first];
    for (final iv in intervals.skip(1)) {
      final last = merged.last;
      if (iv.$1 <= last.$2) {
        merged[merged.length - 1] = (
          last.$1,
          iv.$2 > last.$2 ? iv.$2 : last.$2,
        );
      } else {
        merged.add(iv);
      }
    }
    final tokens = <SearchToken>[];
    var cursor = 0;
    for (final iv in merged) {
      if (iv.$1 > cursor) {
        tokens.add(
          SearchToken(value: text.substring(cursor, iv.$1), matched: false),
        );
      }
      tokens.add(
        SearchToken(value: text.substring(iv.$1, iv.$2), matched: true),
      );
      cursor = iv.$2;
    }
    if (cursor < text.length) {
      tokens.add(SearchToken(value: text.substring(cursor), matched: false));
    }
    return tokens;
  }
}
