import 'package:flutter/material.dart';

/// Search bar widget for song search
class SongSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;

  const SongSearchBar({
    super.key,
    required this.controller,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          labelText: 'Search for a song',
          hintText: 'Enter song name or artist...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    controller.clear();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
        ),
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => onSearch(),
        onChanged: (value) {
          // Trigger rebuild to show/hide clear button
          (context as Element).markNeedsBuild();
        },
      ),
    );
  }
}
