/// Whole-song English translation focused on *meaning*, not word glosses.
class SongTranslation {
  final String songId;

  /// 2–3 sentence explanation of what the song is about.
  final String? summary;
  final List<String> themes;

  /// One entry per lyrics line, same order and count as the original lyrics.
  final List<LineTranslation> lines;

  /// Slang / cultural terms used in the song.
  final List<SlangTerm> glossary;

  /// Human English translation from Genius contributors, if one exists.
  /// Not necessarily line-aligned with the original.
  final String? humanTranslation;
  final String? humanTranslationUrl;

  /// Where it came from: 'ai', 'genius', 'offline-glossary', 'google'.
  final String source;

  /// Model name or engine label shown in the UI.
  final String sourceLabel;

  /// True for low-quality fallbacks (word-by-word glossary).
  final bool isRough;

  final bool fromCache;

  /// Non-persisted notice for the UI, e.g. why a fallback was used.
  final String? warning;

  const SongTranslation({
    required this.songId,
    required this.lines,
    required this.source,
    required this.sourceLabel,
    this.summary,
    this.themes = const [],
    this.glossary = const [],
    this.humanTranslation,
    this.humanTranslationUrl,
    this.isRough = false,
    this.fromCache = false,
    this.warning,
  });

  bool get hasMeaning => summary != null && summary!.trim().isNotEmpty;

  bool get hasHumanTranslation =>
      humanTranslation != null && humanTranslation!.trim().isNotEmpty;

  /// False when we only have an unaligned block translation.
  bool get hasLineMeanings =>
      lines.any((l) => l.meaning != null || l.isEnglish);

  /// Plain English text, line-aligned with the original lyrics.
  String get meaningText => lines.map((l) => l.displayMeaning).join('\n');

  SongTranslation copyWith({bool? fromCache, String? warning}) =>
      SongTranslation(
        songId: songId,
        lines: lines,
        source: source,
        sourceLabel: sourceLabel,
        summary: summary,
        themes: themes,
        glossary: glossary,
        humanTranslation: humanTranslation,
        humanTranslationUrl: humanTranslationUrl,
        isRough: isRough,
        fromCache: fromCache ?? this.fromCache,
        warning: warning ?? this.warning,
      );

  Map<String, dynamic> toJson() => {
        'songId': songId,
        'summary': summary,
        'themes': themes,
        'lines': lines.map((l) => l.toJson()).toList(),
        'glossary': glossary.map((g) => g.toJson()).toList(),
        if (humanTranslation != null) 'humanTranslation': humanTranslation,
        if (humanTranslationUrl != null)
          'humanTranslationUrl': humanTranslationUrl,
        'source': source,
        'sourceLabel': sourceLabel,
        'isRough': isRough,
      };

  factory SongTranslation.fromJson(Map<String, dynamic> json) => SongTranslation(
        songId: json['songId'] as String,
        summary: json['summary'] as String?,
        themes: (json['themes'] as List? ?? const []).cast<String>(),
        lines: (json['lines'] as List)
            .map((l) => LineTranslation.fromJson(l as Map<String, dynamic>))
            .toList(),
        glossary: (json['glossary'] as List? ?? const [])
            .map((g) => SlangTerm.fromJson(g as Map<String, dynamic>))
            .toList(),
        humanTranslation: json['humanTranslation'] as String?,
        humanTranslationUrl: json['humanTranslationUrl'] as String?,
        source: json['source'] as String,
        sourceLabel: json['sourceLabel'] as String? ?? json['source'] as String,
        isRough: json['isRough'] as bool? ?? false,
      );
}

class LineTranslation {
  final String original;

  /// Natural English meaning. Null for blank lines and section headers.
  final String? meaning;
  final String? literal;
  final String? note;

  /// `[Chorus]`, `[Verse 1: Artist]` etc. Shown as-is, never translated.
  final bool isHeader;

  /// The whole line is already English: shown once, never "translated".
  final bool isEnglish;

  const LineTranslation({
    required this.original,
    this.meaning,
    this.literal,
    this.note,
    this.isHeader = false,
    this.isEnglish = false,
  });

  bool get isBlank => original.trim().isEmpty;

  /// What to show in the English column.
  String get displayMeaning =>
      isHeader || isBlank || isEnglish ? original : (meaning ?? original);

  bool get hasDetails =>
      (literal != null && literal!.isNotEmpty && literal != meaning) ||
      (note != null && note!.isNotEmpty);

  Map<String, dynamic> toJson() => {
        'original': original,
        if (meaning != null) 'meaning': meaning,
        if (literal != null) 'literal': literal,
        if (note != null) 'note': note,
        if (isHeader) 'isHeader': true,
        if (isEnglish) 'isEnglish': true,
      };

  factory LineTranslation.fromJson(Map<String, dynamic> json) => LineTranslation(
        original: json['original'] as String,
        meaning: json['meaning'] as String?,
        literal: json['literal'] as String?,
        note: json['note'] as String?,
        isHeader: json['isHeader'] as bool? ?? false,
        isEnglish: json['isEnglish'] as bool? ?? false,
      );
}

class SlangTerm {
  /// The term exactly as written in the lyrics (Gurmukhi or romanized), so
  /// it can be highlighted inline.
  final String term;

  /// Latin-letter form when [term] is in Gurmukhi; null otherwise.
  final String? romanized;
  final String meaning;

  const SlangTerm({required this.term, required this.meaning, this.romanized});

  /// "ਜੱਟ (jatt)" or just "jatt".
  String get label => romanized == null || romanized == term
      ? term
      : '$term ($romanized)';

  Map<String, dynamic> toJson() => {
        'term': term,
        if (romanized != null) 'romanized': romanized,
        'meaning': meaning,
      };

  factory SlangTerm.fromJson(Map<String, dynamic> json) => SlangTerm(
        term: json['term'] as String,
        romanized: json['romanized'] as String?,
        meaning: json['meaning'] as String,
      );
}
