import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/song_provider.dart';

/// Search bar widget for song search with live search support
class SongSearchBar extends ConsumerStatefulWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;

  const SongSearchBar({
    super.key,
    required this.controller,
    required this.onSearch,
  });

  @override
  ConsumerState<SongSearchBar> createState() => _SongSearchBarState();
}

class _SongSearchBarState extends ConsumerState<SongSearchBar> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: widget.controller,
        decoration: InputDecoration(
          labelText: 'Search for a song',
          hintText: 'Enter song name or artist...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: widget.controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    widget.controller.clear();
                    ref.read(songSearchProvider.notifier).clearResults();
                    setState(() {});
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
        ),
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => widget.onSearch(),
        onChanged: (value) {
          // Live search with debouncing for better performance
          ref.read(songSearchProvider.notifier).searchSongs(value);
          setState(() {}); // Update UI for clear button
        },
      ),
    );
  }
}
