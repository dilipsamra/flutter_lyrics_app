import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_lyrics_app/models/song.dart';
import 'package:flutter_lyrics_app/services/language_detector.dart';

Song _song({
  String name = 'Track',
  String artist = 'Someone',
  String album = 'Album',
  List<String> genres = const [],
}) =>
    Song(
      genres: genres,
      id: 'x',
      name: name,
      artist: artist,
      album: album,
      durationMs: 1000,
      spotifyUrl: 'https://example.com',
    );

void main() {
  const d = LanguageDetector();

  group('detectFromSong', () {
    test('known Punjabi artist -> high', () {
      final g = d.detectFromSong(_song(artist: 'Diljit Dosanjh'));
      expect(g.isPunjabi, isTrue);
      expect(g.confidence, DetectionConfidence.high);
    });

    test('known artist among collaborators', () {
      final g = d.detectFromSong(_song(artist: 'Some DJ, Karan Aujla'));
      expect(g.isPunjabi, isTrue);
    });

    test('Gurmukhi title -> high', () {
      final g = d.detectFromSong(_song(name: 'ਸੋਹਣੀ ਕੁੜੀ'));
      expect(g.isPunjabi, isTrue);
      expect(g.confidence, DetectionConfidence.high);
    });

    test('Punjabi marker words in title', () {
      final g = d.detectFromSong(_song(name: 'Kudi Pind Di'));
      expect(g.isPunjabi, isTrue);
    });

    test('Spotify genre detects unlisted artists', () {
      final g = d.detectFromSong(_song(
          name: 'Night Drive',
          artist: 'New Artist',
          genres: ['desi', 'punjabi hip hop']));
      expect(g.isPunjabi, isTrue);
      expect(g.confidence, DetectionConfidence.high);
      expect(g.reason, contains('punjabi hip hop'));
    });

    test('"desi" or "bollywood" genre alone is not Punjabi', () {
      final g = d.detectFromSong(_song(
          name: 'Night Drive', artist: 'New Artist', genres: ['desi', 'bollywood']));
      expect(g.isPunjabi, isFalse);
    });

    test('classic-era artist and "ch" title', () {
      expect(
          d.detectFromSong(_song(
                  name: 'Kacherian Ch Mele Lagde', artist: 'Kulwinder Dhillon'))
              .confidence,
          DetectionConfidence.high);
      // Title alone (unknown artist) is also enough.
      expect(
          d.detectFromSong(
                  _song(name: 'Kacherian Ch Mele Lagde', artist: 'Unknown Band'))
              .isPunjabi,
          isTrue);
    });

    test('ambiguous single-name artist alone is not enough', () {
      final g = d.detectFromSong(_song(name: 'Night Drive', artist: 'Garry'));
      expect(g.isPunjabi, isFalse);
    });

    test('English song -> not Punjabi', () {
      final g = d.detectFromSong(_song(name: 'Blue Morning', artist: 'The Examples'));
      expect(g.isPunjabi, isFalse);
    });
  });

  group('detectFromLyrics', () {
    test('romanized Punjabi lyrics', () {
      const lyrics = '''
[Verse 1]
Mainu tere naal rehna kudiye
Tainu ki dassa main ki karda
Pind vich gallan hondi saadi
Munde kehnde jatt ne gaddi rakhi
''';
      final g = d.detectFromLyrics(lyrics);
      expect(g.isPunjabi, isTrue);
      expect(g.confidence, DetectionConfidence.high);
    });

    test('Gurmukhi lyrics', () {
      final g = d.detectFromLyrics('ਮੈਨੂੰ ਤੇਰੇ ਨਾਲ ਰਹਿਣਾ\nਪਿੰਡ ਵਿੱਚ ਗੱਲਾਂ');
      expect(g.isPunjabi, isTrue);
    });

    test('English lyrics', () {
      const lyrics = '''
Walking down the road tonight
Everything is shining bright
I will call you when I land
Hold the moment in your hand
''';
      expect(d.detectFromLyrics(lyrics).isPunjabi, isFalse);
    });

    test('section headers are ignored', () {
      expect(d.detectFromLyrics('[Chorus: Jatt Kudi]').isPunjabi, isFalse);
    });
  });

  test('combine keeps strong metadata as low when lyrics unclear', () {
    final song = d.detectFromSong(_song(artist: 'Sidhu Moose Wala'));
    final g = d.combine(song, LanguageGuess.unknown);
    expect(g.isPunjabi, isTrue);
    expect(g.confidence, DetectionConfidence.low);
  });
}
