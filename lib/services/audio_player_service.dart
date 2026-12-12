import 'package:just_audio/just_audio.dart';
import '../models/song.dart';

/// Service for managing audio playback of Spotify preview URLs
class AudioPlayerService {
  final AudioPlayer _audioPlayer;
  Song? _currentSong;
  
  AudioPlayerService() : _audioPlayer = AudioPlayer();

  /// Get the audio player instance
  AudioPlayer get player => _audioPlayer;

  /// Get current song being played
  Song? get currentSong => _currentSong;

  /// Play a song preview
  Future<void> playSong(Song song) async {
    final previewUrl = song.previewUrl;
    if (previewUrl == null || previewUrl.isEmpty) {
      throw Exception('No preview available for this song');
    }

    // If already playing this song, just resume
    if (_currentSong?.id == song.id && _audioPlayer.playing) {
      return;
    }

    // Stop current playback if any
    if (_audioPlayer.playing) {
      await _audioPlayer.stop();
    }

    try {
      _currentSong = song;
      await _audioPlayer.setUrl(previewUrl);
      await _audioPlayer.play();
    } catch (e) {
      _currentSong = null;
      throw Exception('Failed to play audio: $e');
    }
  }

  /// Pause playback
  Future<void> pause() async {
    await _audioPlayer.pause();
  }

  /// Resume playback
  Future<void> resume() async {
    await _audioPlayer.play();
  }

  /// Stop playback
  Future<void> stop() async {
    await _audioPlayer.stop();
    _currentSong = null;
  }

  /// Seek to a specific position
  Future<void> seek(Duration position) async {
    await _audioPlayer.seek(position);
  }

  /// Check if currently playing
  bool get isPlaying => _audioPlayer.playing;

  /// Get current position stream
  Stream<Duration> get positionStream => _audioPlayer.positionStream;

  /// Get duration stream
  Stream<Duration?> get durationStream => _audioPlayer.durationStream;

  /// Get playing state stream
  Stream<bool> get playingStream => _audioPlayer.playingStream;

  /// Get player state stream
  Stream<PlayerState> get playerStateStream => _audioPlayer.playerStateStream;

  /// Check if a specific song is currently playing
  bool isPlayingSong(Song song) {
    return _currentSong?.id == song.id && _audioPlayer.playing;
  }

  /// Check if a specific song is current (playing or paused)
  bool isCurrentSong(Song song) {
    return _currentSong?.id == song.id;
  }

  /// Dispose resources
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }
}
