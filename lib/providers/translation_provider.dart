import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/translation.dart';
import '../services/translation_service.dart';

/// Provider for TranslationService instance
final translationServiceProvider = Provider<TranslationService>((ref) {
  return TranslationService();
});

/// Provider for managing current translation state
final currentTranslationProvider = StateNotifierProvider<CurrentTranslationNotifier, AsyncValue<Translation?>>((ref) {
  return CurrentTranslationNotifier(ref.read(translationServiceProvider));
});

/// Notifier for managing current translation state
class CurrentTranslationNotifier extends StateNotifier<AsyncValue<Translation?>> {
  final TranslationService _translationService;
  
  CurrentTranslationNotifier(this._translationService) : super(const AsyncValue.data(null));

  /// Translate text to English
  Future<void> translateToEnglish(String text, {String? sourceLanguage}) async {
    if (text.trim().isEmpty) {
      state = const AsyncValue.data(null);
      return;
    }

    state = const AsyncValue.loading();
    
    try {
      final translation = await _translationService.translateToEnglish(
        text,
        sourceLanguage: sourceLanguage,
      );
      state = AsyncValue.data(translation);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Translate Punjabi lyrics to English
  Future<void> translatePunjabiLyrics(String lyrics) async {
    if (lyrics.trim().isEmpty) {
      state = const AsyncValue.data(null);
      return;
    }

    state = const AsyncValue.loading();
    
    try {
      final translation = await _translationService.translatePunjabiToEnglish(lyrics);
      state = AsyncValue.data(translation);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Clear current translation
  void clearTranslation() {
    state = const AsyncValue.data(null);
  }
}

/// Provider for translation view mode (original, translated, side-by-side)
enum TranslationViewMode { original, translated, sideBySide }

final translationViewModeProvider = StateProvider<TranslationViewMode>((ref) {
  return TranslationViewMode.original;
});
