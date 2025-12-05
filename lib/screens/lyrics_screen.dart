import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/song.dart';
import '../providers/lyrics_provider.dart';
import '../providers/translation_provider.dart';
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
  @override
  void initState() {
    super.initState();
    // Fetch lyrics when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(currentLyricsProvider.notifier).fetchLyrics(widget.song);
    });
  }

  void _translateLyrics(String lyrics) {
    ref.read(currentTranslationProvider.notifier).translatePunjabiLyrics(lyrics);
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

  @override
  Widget build(BuildContext context) {
    final lyricsState = ref.watch(currentLyricsProvider);
    final translationState = ref.watch(currentTranslationProvider);
    final viewMode = ref.watch(translationViewModeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lyrics'),
        elevation: 2,
        actions: [
          // View mode toggle
          PopupMenuButton<TranslationViewMode>(
            icon: const Icon(Icons.view_module),
            tooltip: 'View mode',
            onSelected: (mode) {
              ref.read(translationViewModeProvider.notifier).state = mode;
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: TranslationViewMode.original,
                child: Row(
                  children: [
                    Icon(Icons.text_fields),
                    SizedBox(width: 8),
                    Text('Original'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: TranslationViewMode.translated,
                child: Row(
                  children: [
                    Icon(Icons.translate),
                    SizedBox(width: 8),
                    Text('Translated'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: TranslationViewMode.sideBySide,
                child: Row(
                  children: [
                    Icon(Icons.view_column),
                    SizedBox(width: 8),
                    Text('Side by Side'),
                  ],
                ),
              ),
            ],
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
                  color: Colors.black.withOpacity(0.1),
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

          // Lyrics content
          Expanded(
            child: lyricsState.when(
              data: (lyrics) {
                if (lyrics == null) {
                  return const Center(child: Text('No lyrics available'));
                }

                return LyricsDisplay(
                  lyrics: lyrics,
                  translation: translationState.value,
                  viewMode: viewMode,
                  onTranslate: () => _translateLyrics(lyrics.lyrics),
                  onCopy: (text) => _copyToClipboard(text),
                  isTranslating: translationState.isLoading,
                );
              },
              loading: () => const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Fetching lyrics from Genius...'),
                  ],
                ),
              ),
              error: (error, stack) => Center(
                child: Padding(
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
                      const Text(
                        'Failed to load lyrics',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        error.toString(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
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

  @override
  void dispose() {
    // Clear lyrics and translation when leaving screen
    ref.read(currentLyricsProvider.notifier).clearLyrics();
    ref.read(currentTranslationProvider.notifier).clearTranslation();
    super.dispose();
  }
}
