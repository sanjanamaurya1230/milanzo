import 'dart:math';

/// Result of comparing spoken text against the expected verification phrase.
class VoicePhraseMatchResult {
  final bool isMatch;
  final double expectedCoverage;
  final double lengthRatio;
  final int matchedWordCount;
  final int expectedWordCount;

  const VoicePhraseMatchResult({
    required this.isMatch,
    required this.expectedCoverage,
    required this.lengthRatio,
    required this.matchedWordCount,
    required this.expectedWordCount,
  });
}

/// Pure-Dart service that normalizes English and Hindi (Devanagari) phrases
/// and verifies spoken transcripts against expected prompts.
class VoicePhraseMatcher {
  const VoicePhraseMatcher._();

  static final RegExp _punctuationPattern =
      RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true);
  static final RegExp _whitespacePattern = RegExp(r'\s+');

  /// Evaluates whether [spoken] matches [expected] in word order while
  /// tolerating minor speech-to-text spelling/matra variations.
  static VoicePhraseMatchResult evaluate({
    required String expected,
    required String spoken,
    double minCoverage = 0.75,
    double minLengthRatio = 0.65,
  }) {
    final expectedWords = normalizeWords(expected);
    final spokenWords = normalizeWords(spoken);

    if (expectedWords.isEmpty || spokenWords.isEmpty) {
      return VoicePhraseMatchResult(
        isMatch: false,
        expectedCoverage: 0,
        lengthRatio: 0,
        matchedWordCount: 0,
        expectedWordCount: expectedWords.length,
      );
    }

    final m = expectedWords.length;
    final n = spokenWords.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));

    for (var i = 1; i <= m; i++) {
      for (var j = 1; j <= n; j++) {
        if (_wordsMatch(expectedWords[i - 1], spokenWords[j - 1])) {
          dp[i][j] = dp[i - 1][j - 1] + 1;
        } else {
          dp[i][j] = max(dp[i - 1][j], dp[i][j - 1]);
        }
      }
    }

    final matchedCount = dp[m][n];
    final coverage = matchedCount / m;
    final ratio = matchedCount / max(m, n);

    return VoicePhraseMatchResult(
      isMatch: coverage >= minCoverage && ratio >= minLengthRatio,
      expectedCoverage: coverage,
      lengthRatio: ratio,
      matchedWordCount: matchedCount,
      expectedWordCount: m,
    );
  }

  /// Splits [input] into normalized lowercase words, preserving Unicode
  /// letters and combining marks (e.g., Hindi Devanagari matras).
  static List<String> normalizeWords(String input) {
    final cleaned = input
        .toLowerCase()
        .replaceAll(_punctuationPattern, ' ')
        .replaceAll(_whitespacePattern, ' ')
        .trim();
    if (cleaned.isEmpty) return const [];
    return cleaned.split(' ');
  }

  static bool _wordsMatch(String a, String b) {
    if (a == b) return true;
    final maxLen = max(a.length, b.length);
    if (maxLen <= 2) return false;
    final dist = _levenshtein(a, b);
    if (maxLen <= 5) return dist <= 1;
    return dist <= 2;
  }

  static int _levenshtein(String s, String t) {
    final m = s.length;
    final n = t.length;
    var prev = List<int>.generate(n + 1, (j) => j);
    var curr = List<int>.filled(n + 1, 0);

    for (var i = 1; i <= m; i++) {
      curr[0] = i;
      for (var j = 1; j <= n; j++) {
        final cost = s[i - 1] == t[j - 1] ? 0 : 1;
        curr[j] = min(
          min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }
    return prev[n];
  }
}
