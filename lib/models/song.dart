/// Model representing a Spotify song/track
class Song {
  final String id;
  final String name;
  final String artist;
  final String album;
  final String? albumArtUrl;
  final int durationMs;
  final String? previewUrl;
  final String spotifyUrl;

  /// Spotify artist ids, in credit order.
  final List<String> artistIds;

  /// Union of the artists' Spotify genres ("punjabi pop", "bhangra", ...).
  /// Filled in after search with one batched artists request; empty if
  /// unavailable.
  final List<String> genres;

  Song({
    required this.id,
    required this.name,
    required this.artist,
    required this.album,
    this.albumArtUrl,
    required this.durationMs,
    this.previewUrl,
    required this.spotifyUrl,
    this.artistIds = const [],
    this.genres = const [],
  });

  Song withGenres(List<String> genres) => Song(
        id: id,
        name: name,
        artist: artist,
        album: album,
        albumArtUrl: albumArtUrl,
        durationMs: durationMs,
        previewUrl: previewUrl,
        spotifyUrl: spotifyUrl,
        artistIds: artistIds,
        genres: genres,
      );

  /// Create a Song from Spotify API JSON response
  factory Song.fromSpotifyJson(Map<String, dynamic> json) {
    final artists = (json['artists'] as List<dynamic>)
        .map((artist) => artist['name'] as String)
        .join(', ');

    final albumData = json['album'] as Map<String, dynamic>;
    final images = albumData['images'] as List<dynamic>;
    final albumArtUrl = images.isNotEmpty 
        ? images[0]['url'] as String? 
        : null;

    // Get Spotify URLs - prefer app URL, fallback to web URL
    final externalUrls = json['external_urls'] as Map<String, dynamic>;
    final spotifyWebUrl = externalUrls['spotify'] as String;

    return Song(
      id: json['id'] as String,
      name: json['name'] as String,
      artist: artists,
      album: albumData['name'] as String,
      albumArtUrl: albumArtUrl,
      durationMs: json['duration_ms'] as int,
      previewUrl: json['preview_url'] as String?, // Deprecated, often null
      spotifyUrl: spotifyWebUrl,
      artistIds: (json['artists'] as List<dynamic>)
          .map((a) => a['id'] as String?)
          .whereType<String>()
          .toList(),
    );
  }
  
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'artist': artist,
        'album': album,
        'albumArtUrl': albumArtUrl,
        'durationMs': durationMs,
        'previewUrl': previewUrl,
        'spotifyUrl': spotifyUrl,
        'artistIds': artistIds,
        'genres': genres,
      };

  factory Song.fromJson(Map<String, dynamic> json) => Song(
        id: json['id'] as String,
        name: json['name'] as String,
        artist: json['artist'] as String,
        album: json['album'] as String,
        albumArtUrl: json['albumArtUrl'] as String?,
        durationMs: json['durationMs'] as int,
        previewUrl: json['previewUrl'] as String?,
        spotifyUrl: json['spotifyUrl'] as String,
        artistIds: (json['artistIds'] as List? ?? const []).cast<String>(),
        genres: (json['genres'] as List? ?? const []).cast<String>(),
      );

  /// Get Spotify app deep link URI
  String get spotifyUri => 'spotify:track:$id';

  /// Get formatted duration (e.g., "3:45")
  String get formattedDuration {
    final minutes = (durationMs / 60000).floor();
    final seconds = ((durationMs % 60000) / 1000).floor();
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  String toString() => '$name by $artist';
}
