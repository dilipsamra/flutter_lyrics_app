import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_lyrics_app/main.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/providers/song_provider.dart';
import 'package:flutter_lyrics_app/screens/home_screen.dart';
import 'package:flutter_lyrics_app/screens/library_screen.dart';
import 'package:flutter_lyrics_app/services/song_meaning_service.dart';
import 'package:flutter_lyrics_app/services/spotify_service.dart';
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
  bool showRomanized = false,
  AsyncValue<String>? romanized,
  int? activeLine,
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
          canRomanize: true,
          showRomanized: showRomanized,
          onToggleRomanized: (_) {},
          romanized: romanized,
          activeLineIndex: activeLine,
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

  testWidgets('glossary terms are highlighted inline and tappable',
      (tester) async {
    await tester.pumpWidget(_display(
        translation: _translation, mode: TranslationViewMode.lineByLine));
    expect(find.text('Tap highlighted words for slang & references'),
        findsOneWidget);
    expect(find.text('pind: village'), findsNothing);

    // Tap the highlighted "Pind" span inside the original line.
    final line = find.text('Pind diyan galiyan');
    final box = tester.getRect(line);
    await tester.tapAt(box.centerLeft + const Offset(8, 0));
    await tester.pump();
    expect(find.text('pind: village'), findsOneWidget);
  });

  testWidgets('playing line is highlighted', (tester) async {
    Color? bgOf(String text) {
      final box = tester.widget<AnimatedContainer>(find
          .ancestor(of: find.text(text), matching: find.byType(AnimatedContainer))
          .first);
      return (box.decoration as BoxDecoration).color;
    }

    await tester.pumpWidget(_display(
        translation: _translation, mode: TranslationViewMode.lineByLine));
    expect(bgOf('I miss you'), Colors.transparent);

    // Line index 2 = "Teri yaad aundi" / "I miss you".
    await tester.pumpWidget(_display(
        translation: _translation,
        mode: TranslationViewMode.lineByLine,
        activeLine: 2));
    await tester.pumpAndSettle();
    expect(bgOf('I miss you'), isNot(Colors.transparent));
    expect(bgOf('The village lanes'), Colors.transparent);
  });

  testWidgets('English lines are shown once with an EN tag', (tester) async {
    final t = SongTranslation(
      songId: 's',
      lines: const [
        LineTranslation(original: 'Pind diyan galiyan', meaning: 'Village lanes'),
        LineTranslation(original: 'We ride all night', isEnglish: true),
      ],
      source: 'ai',
      sourceLabel: 'test-model',
    );
    await tester.pumpWidget(
        _display(translation: t, mode: TranslationViewMode.lineByLine));
    expect(find.text('We ride all night'), findsOneWidget);
    expect(find.text('EN'), findsOneWidget);
    expect(find.text('Village lanes'), findsOneWidget);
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

  testWidgets('romanized toggle swaps Original text', (tester) async {
    const rom = '[Chorus]\nRoman line one\nRoman line two';
    await tester.pumpWidget(_display(
        showRomanized: true, romanized: const AsyncValue.data(rom)));
    expect(find.text('Romanized'), findsOneWidget);
    expect(find.textContaining('Roman line one'), findsOneWidget);
    expect(find.textContaining('Pind diyan galiyan'), findsNothing);
  });

  testWidgets('romanized lines appear under originals when aligned',
      (tester) async {
    const rom = '[Chorus]\nRoman line one\nRoman line two';
    await tester.pumpWidget(_display(
      translation: _translation,
      mode: TranslationViewMode.lineByLine,
      showRomanized: true,
      romanized: const AsyncValue.data(rom),
    ));
    expect(find.text('Pind diyan galiyan'), findsOneWidget);
    expect(find.text('Roman line one'), findsOneWidget);
  });

  testWidgets('library lists saved translations', (tester) async {
    final saved = [
      SavedSongTranslation(
        song: _songs.first,
        translation: _translation,
        savedAt: DateTime(2026),
      ),
    ];
    await tester.pumpWidget(ProviderScope(
      overrides: [
        savedTranslationsProvider.overrideWith((ref) async => saved),
      ],
      child: const MaterialApp(home: LibraryScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Kudi Pind Di'), findsOneWidget);
    expect(find.text('The singer misses someone from his village.'),
        findsOneWidget);
  });

  testWidgets('library empty state', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [savedTranslationsProvider.overrideWith((ref) async => [])],
      child: const MaterialApp(home: LibraryScreen()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('No saved translations yet'), findsOneWidget);
  });

  testWidgets('Punjabi-only filter hides other results', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        songSearchProvider.overrideWith((ref) => _FixedResults(_songs)),
      ],
      child: const MaterialApp(home: HomeScreen()),
    ));
    await tester.pump();
    expect(find.text('Kudi Pind Di'), findsOneWidget);
    expect(find.text('Blue Morning'), findsOneWidget);
    expect(find.text('Punjabi only (1)'), findsOneWidget);

    await tester.tap(find.text('Punjabi only (1)'));
    await tester.pump();
    expect(find.text('Kudi Pind Di'), findsOneWidget);
    expect(find.text('Blue Morning'), findsNothing);
  });
}

final _songs = [
  Song(
    id: 'p1',
    name: 'Kudi Pind Di',
    artist: 'Diljit Dosanjh',
    album: 'Test',
    durationMs: 1000,
    spotifyUrl: 'https://open.spotify.com/track/p1',
  ),
  Song(
    id: 'e1',
    name: 'Blue Morning',
    artist: 'The Examples',
    album: 'Test',
    durationMs: 1000,
    spotifyUrl: 'https://open.spotify.com/track/e1',
  ),
];

/// Search notifier preloaded with fixed results.
class _FixedResults extends SongSearchNotifier {
  _FixedResults(List<Song> songs) : super(SpotifyService()) {
    state = AsyncValue.data(songs);
  }
}

