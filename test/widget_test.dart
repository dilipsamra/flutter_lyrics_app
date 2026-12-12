import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_lyrics_app/main.dart';
import 'package:flutter_lyrics_app/models/lyrics.dart';
import 'package:flutter_lyrics_app/models/song_translation.dart';
import 'package:flutter_lyrics_app/providers/translation_provider.dart';
import 'package:flutter_lyrics_app/services/language_detector.dart';
import 'package:flutter_lyrics_app/widgets/lyrics_display.dart';

// Made-up lines only.
final _lyrics = Lyrics(
  songTitle: 'Test Song',
  artist: 'Test Artist',
  lyrics: '[Chorus]\nPind diyan galiyan\nTeri yaad aundi',
  sourceUrl: 'https://genius.com/test',
);

final _translation = SongTranslation(
  songId: 's',
  summary: 'The singer misses someone from his village.',
  themes: const ['Nostalgia'],
  lines: const [
    LineTranslation(original: '[Chorus]', isHeader: true),
    LineTranslation(
        original: 'Pind diyan galiyan',
        meaning: 'The village lanes',
        note: 'Pind means village'),
    LineTranslation(original: 'Teri yaad aundi', meaning: 'I miss you'),
  ],
  glossary: const [SlangTerm(term: 'pind', meaning: 'village')],
  source: 'ai',
  sourceLabel: 'test-model',
);

const _punjabi =
    LanguageGuess(true, DetectionConfidence.high, 'Test reason');

Widget _display({
  SongTranslation? translation,
  LanguageGuess language = _punjabi,
  TranslationViewMode mode = TranslationViewMode.original,
  VoidCallback? onTranslate,
}) =>
    MaterialApp(
      home: Scaffold(
        body: LyricsDisplay(
          lyrics: _lyrics,
          language: language,
          translation: translation,
          viewMode: mode,
          onViewModeChanged: (_) {},
          onTranslate: onTranslate ?? () {},
          onRetranslate: () {},
          onCopy: (_) {},
          aiAvailable: true,
          aiModel: 'test-model',
        ),
      ),
    );

void main() {
  testWidgets('app starts on the search screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LyricsApp()));
    expect(find.text('Punjabi Lyrics Translator'), findsOneWidget);
    expect(find.text('Search for songs on Spotify'), findsOneWidget);
  });

  testWidgets('Punjabi song shows the meaning banner', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_display(onTranslate: () => tapped = true));
    expect(find.text('This song is in Punjabi'), findsOneWidget);
    await tester.tap(find.text('See English meaning'));
    expect(tapped, isTrue);
  });

  testWidgets('non-Punjabi song shows only a subtle link', (tester) async {
    await tester.pumpWidget(_display(language: LanguageGuess.unknown));
    expect(find.text('This song is in Punjabi'), findsNothing);
    expect(find.text('Translate meaning to English'), findsOneWidget);
  });

  testWidgets('Lines view shows meanings and expands notes', (tester) async {
    await tester.pumpWidget(_display(
        translation: _translation, mode: TranslationViewMode.lineByLine));
    expect(find.text('The village lanes'), findsOneWidget);
    expect(find.text('I miss you'), findsOneWidget);
    expect(find.text('Pind means village'), findsNothing);
    await tester.tap(find.text('The village lanes'));
    await tester.pump();
    expect(find.text('Pind means village'), findsOneWidget);
  });

  testWidgets('Meaning view shows summary, themes and glossary',
      (tester) async {
    await tester.pumpWidget(
        _display(translation: _translation, mode: TranslationViewMode.meaning));
    expect(find.text('The singer misses someone from his village.'),
        findsOneWidget);
    expect(find.text('Nostalgia'), findsOneWidget);
    expect(find.textContaining('AI (test-model)'), findsOneWidget);
  });
}
