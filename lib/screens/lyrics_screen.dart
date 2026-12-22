import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/song.dart';
import '../models/lyrics.dart';
import '../models/song_translation.dart';
import '../providers/spotify_player_provider.dart';
import '../services/synced_lyrics.dart';
import '../widgets/spotify_player_bar.dart';
import '../providers/lyrics_provider.dart';
import '../widgets/not_found_view.dart';
import '../widgets/paste_lyrics_dialog.dart';
import '../providers/translation_provider.dart';
import '../services/language_detector.dart';
import '../widgets/lyrics_display.dart';

/// Screen displaying song lyrics with translation options
class LyricsScreen extends ConsumerStatefulWidget {
  final Song song;

  const LyricsScreen({
    super.key,
    required this.song,
  });

  @override
  ConsumerState<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends ConsumerState<LyricsScreen> {
  bool _showRomanized = false;

  // Time-synced lyrics (LRCLIB) for highlighting the line being sung.
  List<SyncedLine>? _synced;
  String? _syncedForLyrics;
  LyricsSync? _sync;
  SongTranslation? _syncedTranslation;
  int? _activeLine;
  Timer? _syncTimer;

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadSynced(Lyrics lyrics) async {
    if (_syncedForLyrics == lyrics.lyrics) return;
    _syncedForLyrics = lyrics.lyrics;
    try {
      final lrc = await ref.read(lrclibServiceProvider).syncedLyrics(
          widget.song,
          gurmukhi: RegExp(r'[\u0A00-\u0A7F]').hasMatch(lyrics.lyrics));
      if (!mounted || _syncedForLyrics != lyrics.lyrics) return;
      setState(() {
        _synced = lrc == null ? null : LyricsSync.parseLrc(lrc);
        _syncedTranslation = null; // re-align
      });
    } catch (e) {
      debugPrint('Synced lyrics unavailable: $e');
    }
  }

  /// Alignment for [t], memoised per translation object.
  LyricsSync? _syncFor(SongTranslation? t) {
    if (t == null || _synced == null) return null;
    if (!identical(t, _syncedTranslation)) {
      _syncedTranslation = t;
      _sync = LyricsSync.align(_synced!, t.lines);
    }
    return _sync;
  }

  void _tickSync() {
    final player = ref.read(spotifyPlayerProvider);
    final sync = _sync;
    int? line;
    if (sync != null && player.isOn(widget.song) && player.player != null) {
      line = sync.lineAt(
          Duration(milliseconds: player.player!.positionAt(DateTime.now())));
    }
    if (line != _activeLine && mounted) setState(() => _activeLine = line);
  }

  @override
  void initState() {
    super.initState();
    _syncTimer =
        Timer.periodic(const Duration(milliseconds: 300), (_) => _tickSync());
    // Clear previous state and fetch new lyrics when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Clear any previous lyrics and translations
      ref.read(currentLyricsProvider.notifier).clearLyrics();
      ref.read(songMeaningProvider.notifier).clear();
      // Reset view mode to original
      ref.read(translationViewModeProvider.notifier).state =
          TranslationViewMode.original;
      // Fetch new lyrics
      ref.read(currentLyricsProvider.notifier).fetchLyrics(widget.song);
    });
  }

  Future<void> _translateLyrics(String lyrics,
      {bool force = false, bool highQuality = false}) async {
    await ref.read(songMeaningProvider.notifier).translate(widget.song, lyrics,
        forceRefresh: force, highQuality: highQuality);
    if (!mounted) return;

    final state = ref.read(songMeaningProvider);
    if (state.hasError) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Translation failed: ${state.error}'),
          duration: const Duration(seconds: 5),
          backgroundColor: Colors.red[700],
        ),
      );
    } else if (state.value != null) {
      // Unaligned human translations read better as a block.
      ref.read(translationViewModeProvider.notifier).state =
          state.value!.hasLineMeanings
              ? TranslationViewMode.lineByLine
              : TranslationViewMode.meaning;
    }
  }

  Future<void> _pasteLyrics() async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => const PasteLyricsDialog(),
    );
    if (text == null || text.trim().isEmpty || !mounted) return;
    ref.read(translationViewModeProvider.notifier).state =
        TranslationViewMode.original;
    ref.read(currentLyricsProvider.notifier).useManualLyrics(widget.song, text);
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _openInSpotify() async {
    final uri = Uri.parse(widget.song.spotifyUri);
    final webUrl = Uri.parse(widget.song.spotifyUrl);

    // Try to open in Spotify app first
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(webUrl)) {
      // Fallback to web player
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('Could not open Spotify. Please install the Spotify app.'),
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final lyricsState = ref.watch(currentLyricsProvider);
    final translationState = ref.watch(songMeaningProvider);
    final viewMode = ref.watch(translationViewModeProvider);
    final meaning = ref.read(songMeaningProvider.notifier);

    // When lyrics arrive, show any saved translation straight away.
    ref.listen(currentLyricsProvider, (prev, next) {
      final lyrics = next.valueOrNull;
      if (lyrics != null && prev?.valueOrNull != lyrics) {
        // Different lyrics (e.g. pasted) mean a different song state.
        if (prev?.valueOrNull != null) meaning.clear();
        meaning.loadCached(widget.song, lyrics.lyrics,
            anyLyrics: lyrics.source == LyricsSource.saved);
        _loadSynced(lyrics);
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lyrics'),
        elevation: 2,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note),
            tooltip: 'Use your own lyrics',
            onPressed: _pasteLyrics,
          ),
        ],
      ),
      body: Column(
        children: [
          // Song info header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Album art
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: widget.song.albumArtUrl != null
                      ? CachedNetworkImage(
                          imageUrl: widget.song.albumArtUrl!,
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey[300],
                            child: const Icon(Icons.music_note, size: 40),
                          ),
                          errorWidget: (context, url, error) => Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey[300],
                            child: const Icon(Icons.music_note, size: 40),
                          ),
                        )
                      : Container(
                          width: 80,
                          height: 80,
                          color: Colors.grey[300],
                          child: const Icon(Icons.music_note, size: 40),
                        ),
                ),
                const SizedBox(width: 16),
                // Song details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.song.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.song.artist,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.song.album,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          SpotifyPlayerBar(
            song: widget.song,
            onOpenInSpotify: _openInSpotify,
            hasSync: _syncFor(translationState.valueOrNull) != null,
          ),

          // Lyrics content
          Expanded(
            child: lyricsState.when(
              data: (lyrics) {
                if (lyrics == null) {
                  return const Center(child: Text('No lyrics available'));
                }

                final detector = ref.read(languageDetectorProvider);
                final language = lyrics.language == 'pa'
                    ? const LanguageGuess(true, DetectionConfidence.high,
                        'Genius lists these lyrics as Punjabi')
                    : detector.combine(
                        ref.read(songLanguageProvider(widget.song)),
                        detector.detectFromLyrics(lyrics.lyrics),
                      );

                final romUrl = lyrics.translationUrls['romanization'];
                final canRomanize = romUrl != null && lyrics.language == 'pa';

                return LyricsDisplay(
                  activeLineIndex: _activeLine,
                  canRomanize: canRomanize,
                  showRomanized: _showRomanized,
                  onToggleRomanized: (v) => setState(() => _showRomanized = v),
                  romanized: canRomanize && _showRomanized
                      ? ref.watch(romanizedLyricsProvider(romUrl))
                      : null,
                  lyrics: lyrics,
                  language: language,
                  translation: translationState.valueOrNull,
                  viewMode: viewMode,
                  onViewModeChanged: (m) =>
                      ref.read(translationViewModeProvider.notifier).state = m,
                  onTranslate: () => _translateLyrics(lyrics.lyrics),
                  onRetranslate: () => _translateLyrics(lyrics.lyrics,
                      force: true, highQuality: true),
                  onCopy: _copyToClipboard,
                  isTranslating: translationState.isLoading,
                  aiAvailable: meaning.aiAvailable,
                  aiModel: meaning.aiModel,
                );
              },
              loading: () => const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Fetching lyrics…'),
                    SizedBox(height: 4),
                    Text('Hard-to-find songs can take ~15 s',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              error: (error, stack) => NotFoundView(
                song: widget.song,
                error: error,
                onPaste: _pasteLyrics,
                onRetry: () => ref
                    .read(currentLyricsProvider.notifier)
                    .fetchLyrics(widget.song),
                onPickCandidate: (c) => ref
                    .read(currentLyricsProvider.notifier)
                    .useCandidate(widget.song, c),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
