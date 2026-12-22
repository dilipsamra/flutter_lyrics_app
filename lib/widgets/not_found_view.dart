import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/lyrics_candidate.dart';
import '../models/song.dart';
import '../providers/lyrics_provider.dart';
import '../providers/translation_provider.dart';

/// Shown when no lyrics source has the song: near misses, "what's it
/// about?", paste-your-own, retry.
class NotFoundView extends ConsumerStatefulWidget {
  final Song song;
  final Object error;
  final VoidCallback onPaste;
  final VoidCallback onRetry;
  final ValueChanged<LyricsCandidate> onPickCandidate;

  const NotFoundView({
    super.key,
    required this.song,
    required this.error,
    required this.onPaste,
    required this.onRetry,
    required this.onPickCandidate,
  });

  @override
  ConsumerState<NotFoundView> createState() => _NotFoundViewState();
}

class _NotFoundViewState extends ConsumerState<NotFoundView> {
  bool _aboutRequested = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.error;
    final notFound = e is LyricsNotFoundException;
    final candidates = notFound ? e.candidates : const <LyricsCandidate>[];
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(notFound ? Icons.search_off : Icons.error_outline,
              size: 56, color: Colors.grey[400]),
          const SizedBox(height: 12),
          Text(
            notFound
                ? 'Couldn\'t find lyrics for this song'
                : 'Failed to load lyrics',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            notFound
                ? 'Searched Genius and LRCLIB, including the artist\'s other '
                    'songs and other spellings of the title.'
                : e.toString(),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: Colors.grey[700]),
          ),
          if (candidates.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Did you mean…?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            for (final c in candidates)
              Card(
                margin: const EdgeInsets.symmetric(vertical: 3),
                child: ListTile(
                  dense: true,
                  title: Text(c.title),
                  subtitle: Text('${c.artist} · ${c.source.label}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => widget.onPickCandidate(c),
                ),
              ),
          ],
          const SizedBox(height: 20),
          if (!_aboutRequested)
            FilledButton.icon(
              onPressed: () => setState(() => _aboutRequested = true),
              icon: const Icon(Icons.auto_awesome),
              label: const Text('What\'s this song about?'),
            )
          else
            _AboutCard(song: widget.song),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: widget.onPaste,
            icon: const Icon(Icons.content_paste),
            label: const Text('Paste lyrics'),
          ),
          TextButton.icon(
            onPressed: widget.onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
          if (notFound && e.attempts.isNotEmpty)
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                title: Text('What was tried',
                    style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                children: [
                  Text(e.attempts.join('\n'),
                      style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AboutCard extends ConsumerWidget {
  final Song song;
  const _AboutCard({required this.song});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final about = ref.watch(songAboutProvider(song));
    final scheme = Theme.of(context).colorScheme;

    return Card(
      color: scheme.secondaryContainer.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: about.when(
          loading: () => const Row(
            children: [
              SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Looking this song up…'),
            ],
          ),
          error: (e, _) => Text('Couldn\'t look it up: $e'),
          data: (a) {
            if (!a.known) {
              return Text(
                a.fromWeb
                    ? 'No reliable information about this song online.'
                    : 'The AI doesn\'t know this song well enough to explain '
                        'it without the lyrics (it\'s told not to guess). '
                        'Pasting the lyrics will get you the full meaning.',
                style: TextStyle(color: Colors.grey[800]),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('What it\'s about',
                    style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 6),
                Text(a.summary!, style: const TextStyle(height: 1.5)),
                if (a.themes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final t in a.themes)
                        Chip(
                            label: Text(t),
                            visualDensity: VisualDensity.compact),
                    ],
                  ),
                ],
                if (a.sources.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  for (final s in a.sources.take(4))
                    InkWell(
                      onTap: () => launchUrl(Uri.parse(s.url),
                          mode: LaunchMode.externalApplication),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text('↗ ${s.title}',
                            style: TextStyle(
                                fontSize: 12, color: scheme.primary)),
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                Text(
                  a.fromWeb
                      ? 'From a web search · no lyrics, so no line-by-line'
                      : 'From the AI\'s general knowledge (${a.confidence} '
                          'confidence) · may contain mistakes',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
