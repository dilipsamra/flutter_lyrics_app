import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/song.dart';
import '../providers/spotify_player_provider.dart';

/// Play / pause / seek this song in the Spotify app (App Remote).
class SpotifyPlayerBar extends ConsumerStatefulWidget {
  final Song song;
  final VoidCallback onOpenInSpotify;

  /// Tells the screen whether synced lyrics are available ("Lines follow
  /// the song" hint).
  final bool hasSync;

  const SpotifyPlayerBar({
    super.key,
    required this.song,
    required this.onOpenInSpotify,
    this.hasSync = false,
  });

  @override
  ConsumerState<SpotifyPlayerBar> createState() => _SpotifyPlayerBarState();
}

class _SpotifyPlayerBarState extends ConsumerState<SpotifyPlayerBar> {
  Timer? _tick;
  double? _dragMs;

  @override
  void initState() {
    super.initState();
    // Repaint the progress bar while playing.
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) {
      final s = ref.read(spotifyPlayerProvider);
      if (mounted && s.isOn(widget.song) && !(s.player?.isPaused ?? true)) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static String _fmt(int ms) {
    final s = (ms / 1000).floor();
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(spotifyPlayerProvider);
    final notifier = ref.read(spotifyPlayerProvider.notifier);
    final green = Colors.green[700]!;
    final onThis = state.isConnected && state.isOn(widget.song);
    final p = state.player;

    Widget body;
    if (state.status == SpotifyStatus.connecting) {
      body = const Row(
        children: [
          SizedBox(
              width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 12),
          Expanded(child: Text('Connecting to Spotify…')),
        ],
      );
    } else if (onThis && p != null) {
      final pos = (_dragMs ?? p.positionAt(DateTime.now()).toDouble())
          .clamp(0, p.durationMs.toDouble())
          .toDouble();
      body = Row(
        children: [
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: green),
            icon: Icon(p.isPaused ? Icons.play_arrow : Icons.pause),
            tooltip: p.isPaused ? 'Resume' : 'Pause',
            onPressed: notifier.togglePause,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                    overlayShape: SliderComponentShape.noOverlay,
                    activeTrackColor: green,
                    thumbColor: green,
                  ),
                  child: Slider(
                    value: pos,
                    max: p.durationMs > 0 ? p.durationMs.toDouble() : 1,
                    onChanged: (v) => setState(() => _dragMs = v),
                    onChangeEnd: (v) {
                      setState(() => _dragMs = null);
                      notifier.seekTo(v.round());
                    },
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(_fmt(pos.round()),
                        style: const TextStyle(fontSize: 11)),
                    const Spacer(),
                    if (widget.hasSync)
                      Text('Lines follow the song',
                          style: TextStyle(fontSize: 11, color: green)),
                    const Spacer(),
                    Text(_fmt(p.durationMs),
                        style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Open in Spotify',
            onPressed: widget.onOpenInSpotify,
          ),
        ],
      );
    } else {
      final err = state.status == SpotifyStatus.error ? state.error : null;
      final otherTrack = state.isConnected && p?.trackName != null;
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: green,
                      padding: const EdgeInsets.symmetric(vertical: 12)),
                  onPressed: err?.spotifyMissing == true
                      ? null
                      : () => notifier.playSong(widget.song),
                  icon: const Icon(Icons.play_arrow),
                  label: Text(err == null ? 'Play in Spotify' : 'Try again'),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.open_in_new),
                tooltip: 'Open in Spotify',
                onPressed: widget.onOpenInSpotify,
              ),
            ],
          ),
          if (otherTrack && err == null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Now playing: ${p!.trackName}${p.artistName == null ? '' : ' · ${p.artistName}'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ),
          if (err != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(err.message,
                  style: TextStyle(fontSize: 12, color: Colors.red[700])),
            ),
        ],
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      ),
      child: body,
    );
  }
}
