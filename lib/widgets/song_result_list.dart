import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/song.dart';
import '../providers/translation_provider.dart';
import '../screens/lyrics_screen.dart';

/// List widget displaying song search results
class SongResultList extends ConsumerWidget {
  final List<Song> songs;

  const SongResultList({
    super.key,
    required this.songs,
  });

  Future<void> _openInSpotify(BuildContext context, Song song) async {
    final uri = Uri.parse(song.spotifyUri);
    final webUrl = Uri.parse(song.spotifyUrl);
    
    // Try to open in Spotify app first
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else if (await canLaunchUrl(webUrl)) {
      // Fallback to web player
      await launchUrl(webUrl, mode: LaunchMode.externalApplication);
    } else {
      if (context.mounted) {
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
  Widget build(BuildContext context, WidgetRef ref) {
    return ListView.builder(
      itemCount: songs.length,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      // Performance optimizations
      physics: const BouncingScrollPhysics(),
      cacheExtent: 100,
      itemBuilder: (context, index) {
        final song = songs[index];
        final language = ref.watch(songLanguageProvider(song));
        
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: () {
              // Navigate to lyrics screen
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => LyricsScreen(song: song),
                ),
              );
            },
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  // Album art
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: song.albumArtUrl != null
                        ? CachedNetworkImage(
                            imageUrl: song.albumArtUrl!,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Container(
                              width: 60,
                              height: 60,
                              color: Colors.grey[300],
                              child: const Icon(Icons.music_note),
                            ),
                            errorWidget: (context, url, error) => Container(
                              width: 60,
                              height: 60,
                              color: Colors.grey[300],
                              child: const Icon(Icons.music_note),
                            ),
                          )
                        : Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[300],
                            child: const Icon(Icons.music_note),
                          ),
                  ),
                  
                  const SizedBox(width: 12),
                  
                  // Song details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          song.name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          song.artist,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.album,
                              size: 14,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                song.album,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        if (language.isPunjabi) ...[
                          const SizedBox(height: 6),
                          _PunjabiBadge(),
                        ],
                      ],
                    ),
                  ),
                  
                  const SizedBox(width: 8),
                  
                  // Open in Spotify button
                  IconButton(
                    icon: Icon(
                      Icons.open_in_new,
                      color: Colors.green[700],
                      size: 28,
                    ),
                    onPressed: () => _openInSpotify(context, song),
                    tooltip: 'Open in Spotify',
                  ),
                  
                  // Navigate icon
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Colors.grey[400],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Marks results detected as Punjabi: tap through for an English meaning.
class _PunjabiBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.translate, size: 12, color: scheme.onPrimaryContainer),
          const SizedBox(width: 4),
          Text(
            'ਪੰਜਾਬੀ · English meaning',
            style: TextStyle(fontSize: 11, color: scheme.onPrimaryContainer),
          ),
        ],
      ),
    );
  }
}
