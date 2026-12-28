import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/song.dart';

/// Service for interacting with Spotify API
class SpotifyService {
  final Dio _dio;
  String? _accessToken;
  DateTime? _tokenExpiry;

  SpotifyService() : _dio = Dio(BaseOptions(
    baseUrl: 'https://api.spotify.com/v1',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  /// Get OAuth access token using Client Credentials flow
  Future<void> _authenticate() async {
    // Check if token is still valid
    if (_accessToken != null && 
        _tokenExpiry != null && 
        DateTime.now().isBefore(_tokenExpiry!)) {
      return;
    }

    final clientId = dotenv.env['SPOTIFY_CLIENT_ID'];
    final clientSecret = dotenv.env['SPOTIFY_CLIENT_SECRET'];

    if (clientId == null || clientSecret == null) {
      throw Exception('Spotify credentials not found in .env file');
    }

    final credentials = base64Encode(utf8.encode('$clientId:$clientSecret'));

    try {
      final response = await Dio().post(
        'https://accounts.spotify.com/api/token',
        data: {'grant_type': 'client_credentials'},
        options: Options(
          headers: {
            'Authorization': 'Basic $credentials',
            'Content-Type': 'application/x-www-form-urlencoded',
          },
        ),
      );

      _accessToken = response.data['access_token'];
      final expiresIn = response.data['expires_in'] as int;
      _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
    } catch (e) {
      throw Exception('Failed to authenticate with Spotify: $e');
    }
  }

  /// Largest page size Spotify allows development-mode apps.
  static const maxPageSize = 10;

  /// Search for songs on Spotify
  Future<List<Song>> searchSongs(String query, {int limit = 20}) async {
    if (query.trim().isEmpty) {
      return [];
    }

    await _authenticate();

    try {
      // Development-mode Spotify apps (created since 2026) reject
      // limit > 10 with "400 Invalid limit", so fetch pages of 10 in
      // parallel.
      final pages = await Future.wait([
        for (var offset = 0; offset < limit; offset += maxPageSize)
          _dio.get(
            '/search',
            queryParameters: {
              'q': query,
              'type': 'track',
              'limit': (limit - offset).clamp(1, maxPageSize),
              'offset': offset,
            },
            options: Options(
              headers: {'Authorization': 'Bearer $_accessToken'},
            ),
          ),
      ]);

      final seen = <String>{};
      final songs = <Song>[];
      for (final response in pages) {
        final tracks = response.data['tracks']['items'] as List<dynamic>;
        for (final track in tracks) {
          if (track is! Map<String, dynamic>) continue;
          final song = Song.fromSpotifyJson(track);
          if (seen.add(song.id)) songs.add(song);
        }
      }
      return _attachGenres(songs);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        // Token expired, retry once
        _accessToken = null;
        await _authenticate();
        return searchSongs(query, limit: limit);
      }
      throw Exception('Failed to search songs: ${e.message}');
    } catch (e) {
      throw Exception('Failed to search songs: $e');
    }
  }

  /// Artist id -> genres, cached for the app session.
  final Map<String, List<String>> _genreCache = {};

  /// Spotify no longer returns artist genres to development-mode apps;
  /// once a response lacks the field, stop asking.
  bool _genresAvailable = true;

  /// Look up genres for all artists in [songs] (one batched request for
  /// uncached ids) and attach them. Genres are a nice-to-have for language
  /// detection, so failures just leave songs without genres.
  Future<List<Song>> _attachGenres(List<Song> songs) async {
    if (!_genresAvailable) return songs;
    final missing = {
      for (final s in songs) ...s.artistIds,
    }.where((id) => !_genreCache.containsKey(id)).toList();

    try {
      for (var i = 0; i < missing.length; i += 50) {
        final batch = missing.skip(i).take(50).join(',');
        final response = await _dio.get(
          '/artists',
          queryParameters: {'ids': batch},
          options: Options(headers: {'Authorization': 'Bearer $_accessToken'}),
        );
        for (final a in (response.data['artists'] as List<dynamic>)) {
          if (a is! Map) continue;
          final id = a['id'] as String?;
          if (id == null) continue;
          if (!a.containsKey('genres')) {
            _genresAvailable = false;
            return songs;
          }
          _genreCache[id] =
              (a['genres'] as List<dynamic>? ?? const []).cast<String>();
        }
      }
    } catch (e) {
      debugPrint('Spotify genre lookup failed: $e');
    }

    return [
      for (final s in songs)
        s.withGenres({
          for (final id in s.artistIds) ...?_genreCache[id],
        }.toList()),
    ];
  }

  /// Get a specific track by ID
  Future<Song> getTrack(String trackId) async {
    await _authenticate();

    try {
      final response = await _dio.get(
        '/tracks/$trackId',
        options: Options(
          headers: {'Authorization': 'Bearer $_accessToken'},
        ),
      );

      return Song.fromSpotifyJson(response.data);
    } on DioException catch (e) {
      throw Exception('Failed to get track: ${e.message}');
    } catch (e) {
      throw Exception('Failed to get track: $e');
    }
  }
}
