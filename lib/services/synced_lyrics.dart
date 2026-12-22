import '../models/song_translation.dart';
import 'genius_matcher.dart';

class SyncedLine {
  final Duration time;
  final String text;
  const SyncedLine(this.time, this.text);
}

/// Time-synced lyrics (LRC format, from LRCLIB) mapped onto the lines the
/// app displays, so the current line can be highlighted during playback.
class LyricsSync {
  /// Display line index -> when it starts.
  final Map<int, Duration> startTimes;

  /// Sorted (time, line index) for lookups.
  final List<(Duration, int)> _timeline;

  LyricsSync._(this.startTimes)
      : _timeline = startTimes.entries.map((e) => (e.value, e.key)).toList()
          ..sort((a, b) => a.$1.compareTo(b.$1));

  bool get isEmpty => startTimes.isEmpty;

  /// Index of the line being sung at [position], or null before the first.
  int? lineAt(Duration position) {
    int? current;
    for (final (t, i) in _timeline) {
      if (t > position) break;
      current = i;
    }
    return current;
  }

  static final _stamp = RegExp(r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');

  /// Parse LRC text. Lines can carry several timestamps; metadata tags
  /// ([ar:...]) and empty lines are dropped.
  static List<SyncedLine> parseLrc(String lrc) {
    final out = <SyncedLine>[];
    for (final raw in lrc.split('\n')) {
      final stamps = _stamp.allMatches(raw).toList();
      if (stamps.isEmpty) continue;
      final text = raw.substring(stamps.last.end).trim();
      if (text.isEmpty) continue;
      for (final m in stamps) {
        final frac = m.group(3) ?? '0';
        final ms = int.parse(frac.padRight(3, '0').substring(0, 3));
        out.add(SyncedLine(
          Duration(
            minutes: int.parse(m.group(1)!),
            seconds: int.parse(m.group(2)!),
            milliseconds: ms,
          ),
          text,
        ));
      }
    }
    out.sort((a, b) => a.time.compareTo(b.time));
    return out;
  }

  /// Align synced lines to display lines in order, tolerating extra or
  /// missing lines on either side (looks a few lines ahead). Returns null
  /// when too few lines match, e.g. Gurmukhi display vs romanized LRC.
  static LyricsSync? align(List<SyncedLine> synced, List<LineTranslation> lines,
      {double minCoverage = 0.3}) {
    if (synced.isEmpty) return null;
    final starts = <int, Duration>{};
    var j = 0;
    var content = 0;
    for (var i = 0; i < lines.length; i++) {
      final l = lines[i];
      if (l.isHeader || l.isBlank) continue;
      content++;
      for (var k = j; k < synced.length && k <= j + 4; k++) {
        if (GeniusMatcher.similarity(l.original, synced[k].text) >= 0.6) {
          starts[i] = synced[k].time;
          j = k + 1;
          break;
        }
      }
    }
    if (content == 0 || starts.length / content < minCoverage) return null;
    return LyricsSync._(starts);
  }
}
