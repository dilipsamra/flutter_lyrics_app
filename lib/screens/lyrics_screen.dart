import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/song.dart';
import '../models/lyrics.dart';
import '../providers/lyrics_provider.dart';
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

  @override
  void initState() {
    super.initState();
    // Clear previous state and fetch new lyrics when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Clear any previous lyrics and translations
      ref.read(currentLyricsProvider.notifier).clearLyrics();
      ref.read(songMeaningProvider.notifier).clear();
      // Reset view mode to original
      ref.read(translationViewModeProvider.notifier).state = TranslationViewMode.original;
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
            content: Text('Could not open Spotify. Please install the Spotify app.'),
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

          // Open in Spotify button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                bottom: BorderSide(
                  color: Colors.grey[300]!,
                  width: 1,
                ),
              ),
            ),
            child: ElevatedButton.icon(
              onPressed: () => _openInSpotify(),
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open in Spotify'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green[700],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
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
                  ],
                ),
              ),
              error: (error, stack) => Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 64,
                        color: Colors.red[300],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        error is LyricsNotFoundException
                            ? 'Couldn\'t find lyrics for this song'
                            : 'Failed to load lyrics',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error is LyricsNotFoundException
                            ? 'Checked Genius and LRCLIB. You can paste the '
                                'lyrics from anywhere and still get the '
                                'English meaning.\n\n${error.attempts.join('\n')}'
                            : error.toString(),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _pasteLyrics,
                        icon: const Icon(Icons.content_paste),
                        label: const Text('Paste lyrics'),
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () {
                          ref.read(currentLyricsProvider.notifier)
                              .fetchLyrics(widget.song);
                        },
                        icon: const Icon(Icons.refresh),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
