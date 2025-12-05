import 'package:flutter/material.dart';
import '../models/lyrics.dart';
import '../models/translation.dart';
import '../providers/translation_provider.dart';

/// Widget for displaying lyrics with translation options
class LyricsDisplay extends StatelessWidget {
  final Lyrics lyrics;
  final Translation? translation;
  final TranslationViewMode viewMode;
  final VoidCallback onTranslate;
  final Function(String) onCopy;
  final bool isTranslating;

  const LyricsDisplay({
    super.key,
    required this.lyrics,
    this.translation,
    required this.viewMode,
    required this.onTranslate,
    required this.onCopy,
    this.isTranslating = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Translation controls
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            border: Border(
              bottom: BorderSide(
                color: Colors.grey[300]!,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: translation == null && !isTranslating ? onTranslate : null,
                  icon: isTranslating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.translate),
                  label: Text(
                    translation != null
                        ? 'Translated'
                        : isTranslating
                            ? 'Translating...'
                            : 'Translate to English',
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (translation != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => onCopy(translation!.translatedText),
                  icon: const Icon(Icons.copy),
                  tooltip: 'Copy translation',
                ),
              ],
              const SizedBox(width: 8),
              IconButton(
                onPressed: () => onCopy(lyrics.lyrics),
                icon: const Icon(Icons.copy_all),
                tooltip: 'Copy lyrics',
              ),
            ],
          ),
        ),

        // Lyrics content
        Expanded(
          child: _buildLyricsContent(context),
        ),
      ],
    );
  }

  Widget _buildLyricsContent(BuildContext context) {
    switch (viewMode) {
      case TranslationViewMode.original:
        return _buildSingleView(
          context,
          lyrics.lyrics,
          'Original Lyrics',
        );

      case TranslationViewMode.translated:
        if (translation == null) {
          return _buildNoTranslationMessage(context);
        }
        return _buildSingleView(
          context,
          translation!.translatedText,
          'English Translation',
        );

      case TranslationViewMode.sideBySide:
        if (translation == null) {
          return _buildNoTranslationMessage(context);
        }
        return _buildSideBySideView(context);
    }
  }

  Widget _buildSingleView(BuildContext context, String text, String title) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
          ),
          const SizedBox(height: 12),
          SelectableText(
            text,
            style: const TextStyle(
              fontSize: 16,
              height: 1.8,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: 24),
          // Source attribution
          Row(
            children: [
              Icon(Icons.source, size: 16, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                'Source: Genius',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSideBySideView(BuildContext context) {
    final originalLines = lyrics.lyrics.split('\n');
    final translatedLines = translation!.translatedText.split('\n');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Original',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  'English',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700],
                      ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: Colors.grey[300]),
          const SizedBox(height: 12),
          
          // Display lyrics side by side
          ...List.generate(
            originalLines.length > translatedLines.length 
                ? originalLines.length 
                : translatedLines.length,
            (index) {
              final originalLine = index < originalLines.length 
                  ? originalLines[index] 
                  : '';
              final translatedLine = index < translatedLines.length 
                  ? translatedLines[index] 
                  : '';

              if (originalLine.trim().isEmpty && translatedLine.trim().isEmpty) {
                return const SizedBox(height: 12);
              }

              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: SelectableText(
                        originalLine,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: Colors.grey[800],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: SelectableText(
                        translatedLine,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: Colors.blue[800],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          
          const SizedBox(height: 24),
          // Source attribution
          Row(
            children: [
              Icon(Icons.source, size: 16, color: Colors.grey[500]),
              const SizedBox(width: 4),
              Text(
                'Lyrics: Genius | Translation: Google Translate',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[500],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoTranslationMessage(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.translate,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No translation available',
              style: TextStyle(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tap "Translate to English" to get the translation',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
