import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../models/song.dart';
import '../services/audio_player_service.dart';

/// Provider for AudioPlayerService instance
final audioPlayerServiceProvider = Provider<AudioPlayerService>((ref) {
  final service = AudioPlayerService();
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

/// Provider for current playing song
final currentPlayingSongProvider = StateProvider<Song?>((ref) => null);

/// Provider for playing state
final isPlayingProvider = StreamProvider<bool>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.playingStream;
});

/// Provider for current position
final positionProvider = StreamProvider<Duration>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.positionStream;
});

/// Provider for duration
final durationProvider = StreamProvider<Duration?>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.durationStream;
});

/// Provider for player state
final playerStateProvider = StreamProvider<PlayerState>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return service.playerStateStream;
});

/// Notifier for managing audio playback
class AudioPlayerNotifier extends StateNotifier<AsyncValue<void>> {
  final AudioPlayerService _service;
  final Ref _ref;

  AudioPlayerNotifier(this._service, this._ref) : super(const AsyncValue.data(null));

  /// Play a song
  Future<void> play(Song song) async {
    state = const AsyncValue.loading();
    try {
      await _service.playSong(song);
      _ref.read(currentPlayingSongProvider.notifier).state = song;
      state = const AsyncValue.data(null);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Pause playback
  Future<void> pause() async {
    try {
      await _service.pause();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Resume playback
  Future<void> resume() async {
    try {
      await _service.resume();
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Stop playback
  Future<void> stop() async {
    try {
      await _service.stop();
      _ref.read(currentPlayingSongProvider.notifier).state = null;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Toggle play/pause
  Future<void> togglePlayPause(Song song) async {
    if (_service.isPlayingSong(song)) {
      await pause();
    } else if (_service.isCurrentSong(song)) {
      await resume();
    } else {
      await play(song);
    }
  }

  /// Seek to position
  Future<void> seek(Duration position) async {
    try {
      await _service.seek(position);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

/// Provider for audio player notifier
final audioPlayerNotifierProvider = StateNotifierProvider<AudioPlayerNotifier, AsyncValue<void>>((ref) {
  final service = ref.watch(audioPlayerServiceProvider);
  return AudioPlayerNotifier(service, ref);
});
