import '../data/initial_data.dart';

/// Résultat structuré de l'analyse locale d'une phrase vocale.
class ParsedVoiceCommand {
  /// Direction reconnue (`Avancer`, `Reculer`, `Gauche`, `Droite`, `STOP`),
  /// ou `null` si aucune direction n'a été détectée.
  final String? direction;

  /// Indique si l'utilisateur a demandé de lever l'arrêt local (`Reprendre`).
  final bool resume;

  /// Vitesse entière extraite de la phrase, ou `null` si non mentionnée.
  final int? speed;

  /// Demande explicite d'activation (`true`) ou de désactivation (`false`)
  /// du mode prudent, ou `null` si non mentionné.
  final bool? safeMode;

  /// Score de confiance dans `[0.0, 1.0]` (`0.0` si non reconnu).
  final double confidence;

  /// Transcription brute fournie au parseur.
  final String rawTranscript;

  /// Transcription normalisée utilisée pendant l'analyse.
  final String normalizedTranscript;

  /// Crée une instance de [ParsedVoiceCommand].
  const ParsedVoiceCommand({
    required this.rawTranscript,
    required this.normalizedTranscript,
    this.direction,
    this.resume = false,
    this.speed,
    this.safeMode,
    this.confidence = 0.0,
  });

  /// Indique si au moins une intention exploitable a été reconnue.
  bool get isRecognized =>
      direction != null || resume || speed != null || safeMode != null;

  /// Résumé lisible en français de l'interprétation pour l'interface locale.
  String formatInterpretation() {
    if (!isRecognized) {
      return 'Aucune commande reconnue';
    }
    final parts = <String>[];
    if (safeMode != null) {
      parts.add(safeMode! ? 'Mode prudent : Activer' : 'Mode prudent : Désactiver');
    }
    if (speed != null) {
      parts.add('Vitesse : $speed %');
    }
    if (resume) {
      parts.add('Action : Reprendre');
    }
    if (direction != null) {
      parts.add('Direction : $direction');
    }
    return parts.join(' • ');
  }

  @override
  String toString() =>
      'ParsedVoiceCommand(direction: $direction, resume: $resume, '
      'speed: $speed, safeMode: $safeMode, '
      'confidence: ${confidence.toStringAsFixed(2)}, '
      'rawTranscript: "$rawTranscript")';
}

/// Parseur d'intentions vocales 100 % local (Français, Darija latin/arabe, Anglais).
///
/// N'effectue aucun appel réseau et ne communique avec aucun robot réel.
class VoiceCommandParser {
  const VoiceCommandParser();

  static const Map<String, List<String>> _directionSynonyms = {
    'Avancer': [
      'avance',
      'avancer',
      'forward',
      'ahead',
      'zid',
      'zid l9odam',
      'l9odam',
      'lgodam',
      'sir l9odam',
      'قدام',
      'زيد القدام',
      'زيد قدام',
      'القدام',
      'سير القدام',
      'سير قدام',
      'امام',
    ],
    'Reculer': [
      'recule',
      'reculer',
      'arriere',
      'back',
      'backward',
      'backwards',
      'reverse',
      'rja3',
      'rje3',
      'llor',
      'lour',
      'lor',
      'رجع',
      'ارجع',
      'الور',
      'للور',
      'لورا',
    ],
    'Gauche': [
      'gauche',
      'left',
      'lisr',
      'liser',
      'dour lisr',
      'يسار',
      'ليسر',
      'ليسار',
      'اليسار',
      'دور ليسر',
    ],
    'Droite': [
      'droite',
      'right',
      'limn',
      'limen',
      'dour limn',
      'يمين',
      'ليمن',
      'ليمين',
      'اليمين',
      'دور ليمن',
    ],
    stopDirection: [
      'stop',
      'arret',
      'arrete',
      'arreter',
      'halt',
      'wqef',
      'wqf',
      'waqef',
      'hbs',
      'habes',
      '7bes',
      '7bs',
      'وقف',
      'حبس',
    ],
  };

  static const List<String> _resumeSynonyms = [
    'reprendre',
    'reprends',
    'continue',
    'continuer',
    'demarre',
    'demarrer',
    'resume',
    'kmmel',
    'kmel',
    'kemel',
    'kamel',
    'كمل',
  ];

  static const List<String> _safeModeOffPhrases = [
    'mode prudent off',
    'prudent off',
    'safe mode off',
    'desactiver mode prudent',
    'desactive mode prudent',
    'desactiver le mode prudent',
    'desactive le mode prudent',
    'disable safe mode',
    'sans mode prudent',
    'mode normal',
    'ايقاف الوضع الامن',
    'الغاء الوضع الامن',
    'حيد الوضع الامن',
  ];

  static const List<String> _safeModeOnPhrases = [
    'mode prudent on',
    'prudent on',
    'safe mode on',
    'activer mode prudent',
    'active mode prudent',
    'activer le mode prudent',
    'active le mode prudent',
    'enable safe mode',
    'mode prudent',
    'safe mode',
    'mode securite',
    'prudent',
    'تفعيل الوضع الامن',
    'الوضع الامن',
    'وضع الحذر',
  ];

  static const Set<String> _speedKeywords = {
    'vitesse',
    'speed',
    'sor3a',
    'soraa',
    'سرعة',
    'السرعة',
    'a',
  };

  static final RegExp _arabicDiacriticsRegExp =
      RegExp(r'[\u064B-\u065F\u0670\u0640]');
  static final RegExp _punctuationExceptPercentRegExp = RegExp(
    r"[^\w\u0600-\u06FF\s%-]|[،؛؟]",
  );
  static final RegExp _numberTokenRegExp = RegExp(r'^-?\d+%?$');
  static final RegExp _speedExtractRegExp = RegExp(
    r'(?<![a-zA-Z\u0600-\u06FF])(-?\d+)\s*(%)?(?![a-zA-Z\u0600-\u06FF])',
  );

  /// Normalise un texte d'entrée : minuscules, suppression des accents/diacritiques,
  /// suppression de la ponctuation superflue et réduction des espaces multiples.
  static String normalize(String input) {
    final lowered = input.toLowerCase();
    final withoutDiacritics = _stripDiacritics(lowered);
    final withoutPunctuation = withoutDiacritics
        .replaceAll('_', ' ')
        .replaceAll(_punctuationExceptPercentRegExp, ' ');
    return withoutPunctuation.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static String _stripDiacritics(String input) {
    const latinMap = {
      'à': 'a',
      'á': 'a',
      'â': 'a',
      'ã': 'a',
      'ä': 'a',
      'å': 'a',
      'ç': 'c',
      'è': 'e',
      'é': 'e',
      'ê': 'e',
      'ë': 'e',
      'ì': 'i',
      'í': 'i',
      'î': 'i',
      'ï': 'i',
      'ñ': 'n',
      'ò': 'o',
      'ó': 'o',
      'ô': 'o',
      'õ': 'o',
      'ö': 'o',
      'ù': 'u',
      'ú': 'u',
      'û': 'u',
      'ü': 'u',
      'ý': 'y',
      'ÿ': 'y',
      'أ': 'ا',
      'إ': 'ا',
      'آ': 'ا',
      'ٱ': 'ا',
      'ى': 'ي',
    };

    final withoutArabicTashkeel = input.replaceAll(_arabicDiacriticsRegExp, '');
    final buffer = StringBuffer();
    for (var i = 0; i < withoutArabicTashkeel.length; i++) {
      final ch = withoutArabicTashkeel[i];
      buffer.write(latinMap[ch] ?? ch);
    }
    return buffer.toString();
  }

  /// Calcule la distance de Levenshtein entre deux chaînes normalisées.
  static int levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var prev = List<int>.generate(b.length + 1, (j) => j);
    var curr = List<int>.filled(b.length + 1, 0);

    for (var i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (var j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        final del = prev[j] + 1;
        final ins = curr[j - 1] + 1;
        final sub = prev[j - 1] + cost;
        curr[j] = del < ins ? (del < sub ? del : sub) : (ins < sub ? ins : sub);
      }
      final tmp = prev;
      prev = curr;
      curr = tmp;
    }

    return prev[b.length];
  }

  /// Analyse [transcript] et retourne un [ParsedVoiceCommand] structuré.
  ParsedVoiceCommand parse(String transcript) {
    final normalized = normalize(transcript);
    if (normalized.isEmpty) {
      return ParsedVoiceCommand(
        rawTranscript: transcript,
        normalizedTranscript: '',
      );
    }

    final safeModeMatch = _detectSafeMode(normalized);
    final sanitizedForWords = normalized.replaceAll('%', ' ').replaceAll(
          RegExp(r'\s+'),
          ' ',
        ).trim();
    final tokens = sanitizedForWords.isEmpty
        ? const <String>[]
        : sanitizedForWords.split(' ');

    // Ignore les tokens réservés au mode prudent lors de la recherche de direction.
    final wordTokens = _filterConsumedSafeModeTokens(tokens, safeModeMatch?.matchedPhrase);

    final directionMatch = _detectDirection(wordTokens);
    final resumeMatch = _detectResume(wordTokens);

    final hasSpeedKeyword = tokens.any(_speedKeywords.contains);
    final hasOtherIntent = directionMatch != null ||
        resumeMatch != null ||
        safeModeMatch != null;

    final speedResult = _extractSpeed(
      normalized,
      allowBareNumber: hasSpeedKeyword || hasOtherIntent,
    );

    final confidences = <double>[
      if (directionMatch != null) directionMatch.confidence,
      ?resumeMatch,
      if (safeModeMatch != null) safeModeMatch.confidence,
      if (speedResult != null) 0.95,
    ];

    final overallConfidence = confidences.isEmpty
        ? 0.0
        : confidences.reduce((a, b) => a + b) / confidences.length;

    return ParsedVoiceCommand(
      rawTranscript: transcript,
      normalizedTranscript: normalized,
      direction: directionMatch?.value,
      resume: resumeMatch != null,
      speed: speedResult,
      safeMode: safeModeMatch?.enabled,
      confidence: overallConfidence,
    );
  }

  _SafeModeMatch? _detectSafeMode(String normalized) {
    for (final phrase in _safeModeOffPhrases) {
      final normPhrase = normalize(phrase);
      if (_containsPhrase(normalized, normPhrase)) {
        return _SafeModeMatch(enabled: false, confidence: 1.0, matchedPhrase: normPhrase);
      }
    }
    for (final phrase in _safeModeOnPhrases) {
      final normPhrase = normalize(phrase);
      if (_containsPhrase(normalized, normPhrase)) {
        return _SafeModeMatch(enabled: true, confidence: 1.0, matchedPhrase: normPhrase);
      }
    }
    return null;
  }

  bool _containsPhrase(String normalizedText, String normalizedPhrase) {
    final textNoPercent = normalizedText.replaceAll('%', ' ').replaceAll(
          RegExp(r'\s+'),
          ' ',
        ).trim();
    return textNoPercent == normalizedPhrase ||
        textNoPercent.startsWith('$normalizedPhrase ') ||
        textNoPercent.endsWith(' $normalizedPhrase') ||
        textNoPercent.contains(' $normalizedPhrase ');
  }

  List<String> _filterConsumedSafeModeTokens(
    List<String> tokens,
    String? matchedPhrase,
  ) {
    if (matchedPhrase == null) return tokens;
    final consumed = matchedPhrase.split(' ').toSet();
    return tokens.where((t) => !consumed.contains(t)).toList();
  }

  _MatchResult<String>? _detectDirection(List<String> tokens) {
    _MatchResult<String>? best;

    // 1. Correspondances multi-mots (fenêtre glissante de 2 mots).
    for (var i = 0; i < tokens.length - 1; i++) {
      final bigram = '${tokens[i]} ${tokens[i + 1]}';
      for (final entry in _directionSynonyms.entries) {
        for (final rawSyn in entry.value) {
          final syn = normalize(rawSyn);
          if (!syn.contains(' ')) continue;
          final candidate = _scoreMatch(bigram, syn, entry.key);
          if (candidate != null &&
              (best == null || candidate.confidence > best.confidence)) {
            best = candidate;
          }
        }
      }
    }

    // 2. Correspondances par mot isolé (exacte puis fuzzy via Levenshtein).
    for (final token in tokens) {
      if (_numberTokenRegExp.hasMatch(token) || _speedKeywords.contains(token)) {
        continue;
      }
      for (final entry in _directionSynonyms.entries) {
        for (final rawSyn in entry.value) {
          final syn = normalize(rawSyn);
          if (syn.contains(' ')) continue;
          final candidate = _scoreMatch(token, syn, entry.key);
          if (candidate != null &&
              (best == null || candidate.confidence > best.confidence)) {
            best = candidate;
          }
        }
      }
    }

    return best;
  }

  double? _detectResume(List<String> tokens) {
    double? best;
    for (final token in tokens) {
      if (_numberTokenRegExp.hasMatch(token) || _speedKeywords.contains(token)) {
        continue;
      }
      for (final rawSyn in _resumeSynonyms) {
        final syn = normalize(rawSyn);
        final candidate = _scoreMatch(token, syn, true);
        if (candidate != null && (best == null || candidate.confidence > best)) {
          best = candidate.confidence;
        }
      }
    }
    return best;
  }

  _MatchResult<T>? _scoreMatch<T>(String token, String target, T value) {
    if (token == target) {
      return _MatchResult<T>(value: value, confidence: 1.0);
    }

    // Pas de fuzzy matching sur les mots très courts pour éviter les faux positifs.
    final maxLen = token.length > target.length ? token.length : target.length;
    final minLen = token.length < target.length ? token.length : target.length;
    if (minLen <= 3 || maxLen <= 3) {
      return null;
    }

    final maxDistance = maxLen >= 7 ? 2 : 1;
    final distance = levenshteinDistance(token, target);
    if (distance <= maxDistance) {
      final score = (1.0 - (distance / maxLen)).clamp(0.65, 0.92);
      return _MatchResult<T>(value: value, confidence: score);
    }
    return null;
  }

  int? _extractSpeed(String normalized, {required bool allowBareNumber}) {
    final matches = _speedExtractRegExp.allMatches(normalized).toList();
    if (matches.isEmpty) return null;

    // Privilégie une mention avec '%' ou précédée d'un mot-clé de vitesse.
    for (final match in matches) {
      final hasPercent = match.group(2) == '%';
      final value = int.tryParse(match.group(1) ?? '');
      if (value == null) continue;
      if (hasPercent) {
        return value;
      }
    }

    if (!allowBareNumber) {
      return null;
    }

    for (final match in matches) {
      final value = int.tryParse(match.group(1) ?? '');
      if (value != null) {
        return value;
      }
    }
    return null;
  }
}

class _MatchResult<T> {
  final T value;
  final double confidence;

  const _MatchResult({
    required this.value,
    required this.confidence,
  });
}

class _SafeModeMatch {
  final bool enabled;
  final double confidence;
  final String matchedPhrase;

  const _SafeModeMatch({
    required this.enabled,
    required this.confidence,
    required this.matchedPhrase,
  });
}
