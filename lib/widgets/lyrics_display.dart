import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/lyrics.dart';
import '../models/song_translation.dart';
import '../providers/translation_provider.dart';
import '../services/language_detector.dart';
import '../services/term_highlighter.dart';

/// Lyrics with a Punjabi-detection prompt and English meaning views.
class LyricsDisplay extends StatelessWidget {
  final Lyrics lyrics;
  final SongTranslation? translation;
  final LanguageGuess language;
  final TranslationViewMode viewMode;
  final ValueChanged<TranslationViewMode> onViewModeChanged;
  final VoidCallback onTranslate;
  final VoidCallback onRetranslate;
  final ValueChanged<String> onCopy;
  final bool isTranslating;
  final bool aiAvailable;
  final String? aiModel;

  /// Romanized version of Gurmukhi lyrics (linked on Genius), if any.
  final bool canRomanize;
  final bool showRomanized;
  final ValueChanged<bool>? onToggleRomanized;
  final AsyncValue<String>? romanized;

  /// Line being sung right now (Spotify playback + synced lyrics).
  final int? activeLineIndex;

  const LyricsDisplay({
    super.key,
    required this.lyrics,
    required this.language,
    required this.viewMode,
    required this.onViewModeChanged,
    required this.onTranslate,
    required this.onRetranslate,
    required this.onCopy,
    this.translation,
    this.isTranslating = false,
    this.aiAvailable = false,
    this.aiModel,
    this.canRomanize = false,
    this.showRomanized = false,
    this.onToggleRomanized,
    this.romanized,
    this.activeLineIndex,
  });

  /// Romanized text, only when toggled on and loaded.
  String? get _romanizedText => showRomanized ? romanized?.valueOrNull : null;

  /// Romanized lines aligned to the original's content lines, or null if
  /// the line counts differ.
  List<String>? _alignedRomanized(List<LineTranslation> lines) {
    final text = _romanizedText;
    if (text == null) return null;
    bool isContent(String l) =>
        l.trim().isNotEmpty && !RegExp(r'^\s*\[.*\]\s*$').hasMatch(l);
    final rom = text.split('\n').where(isContent).toList();
    final count = lines.where((l) => !l.isHeader && !l.isBlank).length;
    return rom.length == count ? rom : null;
  }

  Widget _romanizeToggle(BuildContext context) {
    if (!canRomanize) return const SizedBox.shrink();
    final r = showRomanized ? romanized : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          FilterChip(
            avatar: const Icon(Icons.abc, size: 18),
            label: const Text('Romanized'),
            selected: showRomanized,
            onSelected: onToggleRomanized,
          ),
          const SizedBox(width: 12),
          if (r != null && r.isLoading)
            const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2)),
          if (r != null && r.hasError)
            Expanded(
              child: Text('Couldn\'t load romanized lyrics',
                  style: TextStyle(fontSize: 12, color: Colors.red[700])),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (translation == null) _buildTranslatePrompt(context),
        if (translation != null) _buildViewSwitcher(context),
        Expanded(child: _buildContent(context)),
      ],
    );
  }

  // ------------------------------------------------------------ top bars

  Widget _buildTranslatePrompt(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (isTranslating) {
      return _Banner(
        color: scheme.secondaryContainer,
        child: Row(
          children: [
            const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                aiAvailable
                    ? 'Checking Genius for a human translation, then '
                        'working out the meaning with ${aiModel ?? 'AI'}…\n'
                        'First time only; it\'s saved for next time.'
                    : 'Translating offline…',
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      );
    }

    if (language.isPunjabi) {
      return _Banner(
        color: scheme.primaryContainer,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.translate, color: scheme.onPrimaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'This song is in Punjabi',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: scheme.onPrimaryContainer,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              language.reason,
              style: TextStyle(
                  fontSize: 12,
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.8)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onTranslate,
                icon: const Icon(Icons.auto_awesome),
                label: const Text('See English meaning'),
              ),
            ),
            if (!aiAvailable) ...[
              const SizedBox(height: 6),
              Text(
                'No AI key set: you\'ll get a rough word-by-word version.',
                style: TextStyle(
                    fontSize: 12,
                    color: scheme.onPrimaryContainer.withValues(alpha: 0.8)),
              ),
            ],
          ],
        ),
      );
    }

    // Not detected as Punjabi: keep a low-key option.
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: _bottomBorder(context),
      child: Row(
        children: [
          Expanded(
            child: TextButton.icon(
              onPressed: onTranslate,
              icon: const Icon(Icons.translate, size: 18),
              label: const Text('Translate meaning to English'),
            ),
          ),
          IconButton(
            onPressed: () => onCopy(lyrics.lyrics),
            icon: const Icon(Icons.copy_all),
            tooltip: 'Copy lyrics',
          ),
        ],
      ),
    );
  }

  Widget _buildViewSwitcher(BuildContext context) {
    final t = translation!;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
      decoration: _bottomBorder(context),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<TranslationViewMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                        value: TranslationViewMode.original,
                        label: Text('Original')),
                    ButtonSegment(
                        value: TranslationViewMode.lineByLine,
                        label: Text('Lines')),
                    ButtonSegment(
                        value: TranslationViewMode.meaning,
                        label: Text('Meaning')),
                  ],
                  selected: {viewMode},
                  onSelectionChanged: (s) => onViewModeChanged(s.first),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                onSelected: (v) {
                  switch (v) {
                    case 'copy-en':
                      onCopy(t.meaningText);
                    case 'copy-orig':
                      onCopy(lyrics.lyrics);
                    case 'redo':
                      onRetranslate();
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                      value: 'copy-en', child: Text('Copy English')),
                  const PopupMenuItem(
                      value: 'copy-orig', child: Text('Copy original')),
                  if (aiAvailable)
                    const PopupMenuItem(
                        value: 'redo',
                        child: Text('Re-translate (higher quality, slower)')),
                ],
              ),
            ],
          ),
          if (t.warning != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.info_outline,
                    size: 16,
                    color: t.isRough ? Colors.orange[700] : Colors.grey[600]),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    t.warning!,
                    style: TextStyle(
                        fontSize: 12,
                        color:
                            t.isRough ? Colors.orange[800] : Colors.grey[700]),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // ------------------------------------------------------------- content

  Widget _buildContent(BuildContext context) {
    final t = translation;
    if (t == null || viewMode == TranslationViewMode.original) {
      return _buildOriginal(context);
    }
    return viewMode == TranslationViewMode.lineByLine
        ? _buildLineByLine(context, t)
        : _buildMeaning(context, t);
  }

  Widget _buildOriginal(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _romanizeToggle(context),
          SelectableText(
            _romanizedText ?? lyrics.lyrics,
            style: const TextStyle(fontSize: 16, height: 1.8),
          ),
          const SizedBox(height: 24),
          _attribution(context),
        ],
      ),
    );
  }

  Widget _buildLineByLine(BuildContext context, SongTranslation t) {
    if (!t.hasLineMeanings) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.format_align_left, size: 48, color: Colors.grey[400]),
              const SizedBox(height: 12),
              Text(
                'The human translation doesn\'t line up with these lyrics '
                'line by line.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey[700]),
              ),
              const SizedBox(height: 12),
              FilledButton.tonal(
                onPressed: () => onViewModeChanged(TranslationViewMode.meaning),
                child: const Text('Read it in Meaning'),
              ),
              if (aiAvailable) ...[
                const SizedBox(height: 4),
                TextButton(
                  onPressed: onRetranslate,
                  child: const Text('Align with AI'),
                ),
              ],
            ],
          ),
        ),
      );
    }
    final rom = _alignedRomanized(t.lines);
    final highlighter = TermHighlighter(t.glossary);
    // Map each content line index -> romanized line.
    final romFor = <int, String>{};
    if (rom != null) {
      var k = 0;
      for (var i = 0; i < t.lines.length; i++) {
        if (!t.lines[i].isHeader && !t.lines[i].isBlank) romFor[i] = rom[k++];
      }
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      // Keep nearby lines built so the playing line can scroll into view.
      cacheExtent: 4000,
      itemCount: t.lines.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) {
          final misaligned =
              showRomanized && _romanizedText != null && rom == null;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _romanizeToggle(context),
              if (!highlighter.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(Icons.touch_app_outlined,
                          size: 14, color: Colors.grey[600]),
                      const SizedBox(width: 4),
                      Text('Tap highlighted words for slang & references',
                          style:
                              TextStyle(fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
                ),
              if (misaligned)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Romanized lyrics don\'t line up here; see Original.',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ),
            ],
          );
        }
        i -= 1;
        if (i == t.lines.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 16),
            child: _attribution(context),
          );
        }
        final line = t.lines[i];
        if (line.isBlank) return const SizedBox(height: 12);
        if (line.isHeader) {
          return Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(
              line.original.trim(),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                    letterSpacing: 0.5,
                  ),
            ),
          );
        }
        return _LineTile(
            line: line,
            romanized: romFor[i],
            highlighter: highlighter,
            isActive: i == activeLineIndex);
      },
    );
  }

  Widget _buildMeaning(BuildContext context, SongTranslation t) {
    final theme = Theme.of(context);
    final notes = t.lines
        .where((l) => !l.isHeader && l.note != null && l.note!.isNotEmpty)
        .toList();
    // Repeated chorus lines share notes; show each once.
    final seen = <String>{};
    final uniqueNotes =
        notes.where((l) => seen.add(l.original.trim().toLowerCase())).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (t.hasMeaning) ...[
          Text('What it\'s about', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(t.summary!, style: const TextStyle(fontSize: 16, height: 1.6)),
        ] else if (!t.hasHumanTranslation)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'A song summary needs the AI translator. Add a free '
                'LLM_API_KEY to .env (see README), then choose '
                '"Re-translate (higher quality)".',
                style: TextStyle(color: Colors.grey[700]),
              ),
            ),
          ),
        if (t.themes.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [for (final th in t.themes) Chip(label: Text(th))],
          ),
        ],
        if (t.glossary.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Slang & references', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final g in t.glossary)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RichText(
                text: TextSpan(
                  style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  children: [
                    TextSpan(
                      text: '${g.label}: ',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: g.meaning),
                  ],
                ),
              ),
            ),
        ],
        if (uniqueNotes.isNotEmpty && !t.isRough) ...[
          const SizedBox(height: 24),
          Text('Line notes', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final l in uniqueNotes)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('"${l.original.trim()}"',
                      style: TextStyle(
                          fontStyle: FontStyle.italic,
                          color: Colors.grey[600])),
                  const SizedBox(height: 2),
                  Text(l.note!),
                ],
              ),
            ),
        ],
        // Show the human translation in full when it's the main source, or
        // when it couldn't be aligned line by line.
        if (t.hasHumanTranslation &&
            (t.source == 'genius' || !t.hasLineMeanings)) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Icon(Icons.people_outline,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Text('English translation by Genius contributors',
                  style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 8),
          SelectableText(
            t.humanTranslation!,
            style: const TextStyle(fontSize: 15, height: 1.7),
          ),
        ],
        const SizedBox(height: 24),
        _attribution(context),
      ],
    );
  }

  // -------------------------------------------------------------- helpers

  Widget _attribution(BuildContext context) {
    final t = translation;
    final parts = ['Lyrics: ${lyrics.source.label}'];
    if (t != null) {
      final src = switch (t.source) {
        'ai' when t.hasHumanTranslation =>
          'AI (${t.sourceLabel}) guided by Genius human translation',
        'ai' => 'AI (${t.sourceLabel})',
        'genius' => 'Genius English Translations (human)',
        'google' => 'Google Translate',
        _ => 'Offline glossary (rough)',
      };
      parts.add('Translation: $src${t.fromCache ? ' · saved' : ''}');
    }
    return Row(
      children: [
        Icon(Icons.source, size: 16, color: Colors.grey[500]),
        const SizedBox(width: 4),
        Expanded(
          child: Text(parts.join(' | '),
              style: TextStyle(fontSize: 12, color: Colors.grey[500])),
        ),
      ],
    );
  }

  BoxDecoration _bottomBorder(BuildContext context) => BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
      );
}

class _Banner extends StatelessWidget {
  final Color color;
  final Widget child;
  const _Banner({required this.color, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }
}

/// Original line with its English meaning underneath. Glossary terms in
/// the original are highlighted; tapping one shows its meaning inline.
/// Tapping the line reveals the literal rendering and cultural note.
class _LineTile extends StatefulWidget {
  final LineTranslation line;
  final String? romanized;
  final TermHighlighter? highlighter;
  final bool isActive;
  const _LineTile({
    required this.line,
    this.romanized,
    this.highlighter,
    this.isActive = false,
  });

  @override
  State<_LineTile> createState() => _LineTileState();
}

class _LineTileState extends State<_LineTile> {
  bool _expanded = false;
  SlangTerm? _selected;
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void didUpdateWidget(covariant _LineTile old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      // Follow the song: bring the playing line into view.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Scrollable.ensureVisible(context,
              alignment: 0.35,
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeOut);
        }
      });
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  /// [text] with glossary terms as tappable highlighted spans.
  InlineSpan _highlighted(String text, TextStyle base, ColorScheme scheme) {
    final matches = widget.highlighter?.find(text) ?? const <TermMatch>[];
    if (matches.isEmpty) return TextSpan(text: text, style: base);

    final spans = <InlineSpan>[];
    var pos = 0;
    for (final m in matches) {
      if (m.start > pos) {
        spans.add(TextSpan(text: text.substring(pos, m.start)));
      }
      final selected = identical(_selected, m.term);
      final r = TapGestureRecognizer()
        ..onTap = () => setState(
            () => _selected = identical(_selected, m.term) ? null : m.term);
      _recognizers.add(r);
      spans.add(TextSpan(
        text: text.substring(m.start, m.end),
        recognizer: r,
        style: TextStyle(
          color: scheme.onTertiaryContainer,
          backgroundColor: selected
              ? scheme.tertiaryContainer
              : scheme.tertiaryContainer.withValues(alpha: 0.45),
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.underline,
          decorationStyle: TextDecorationStyle.dotted,
          decorationColor: scheme.tertiary,
        ),
      ));
      pos = m.end;
    }
    if (pos < text.length) spans.add(TextSpan(text: text.substring(pos)));
    return TextSpan(style: base, children: spans);
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final l = widget.line;
    final scheme = Theme.of(context).colorScheme;
    final meaningStyle = TextStyle(
      fontSize: 16,
      height: 1.4,
      fontWeight: FontWeight.w500,
      color: scheme.primary,
    );

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: widget.isActive
            ? Colors.green.withValues(alpha: 0.12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: widget.isActive ? Colors.green[600]! : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: InkWell(
        onTap:
            l.hasDetails ? () => setState(() => _expanded = !_expanded) : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (l.isEnglish)
                // Already English: show once, no duplicate "translation".
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 3, right: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[400]!),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('EN',
                          style:
                              TextStyle(fontSize: 9, color: Colors.grey[600])),
                    ),
                    Expanded(
                      child: Text.rich(_highlighted(
                          l.original.trim(), meaningStyle, scheme)),
                    ),
                  ],
                )
              else ...[
                Text.rich(_highlighted(l.original.trim(),
                    TextStyle(fontSize: 14, color: Colors.grey[600]), scheme)),
                if (widget.romanized != null)
                  Text.rich(_highlighted(
                      widget.romanized!.trim(),
                      TextStyle(
                          fontSize: 13,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey[600]),
                      scheme)),
                const SizedBox(height: 2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child:
                            Text(l.displayMeaning.trim(), style: meaningStyle)),
                    if (l.hasDetails)
                      Icon(
                        _expanded ? Icons.expand_less : Icons.info_outline,
                        size: 16,
                        color: Colors.grey[500],
                      ),
                  ],
                ),
              ],
              if (_selected != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: scheme.tertiaryContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text.rich(TextSpan(
                    style: TextStyle(
                        fontSize: 13, color: scheme.onTertiaryContainer),
                    children: [
                      TextSpan(
                          text: '${_selected!.label}: ',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: _selected!.meaning),
                    ],
                  )),
                ),
              if (_expanded) ...[
                if (l.literal != null &&
                    l.literal!.isNotEmpty &&
                    l.literal != l.meaning)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('Literally: ${l.literal}',
                        style: TextStyle(
                            fontSize: 13,
                            fontStyle: FontStyle.italic,
                            color: Colors.grey[700])),
                  ),
                if (l.note != null && l.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(l.note!,
                        style:
                            TextStyle(fontSize: 13, color: Colors.grey[700])),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
