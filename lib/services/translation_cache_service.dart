import 'package:flutter/foundation.dart';
import '../database/translation_database.dart';
import '../models/translation_result.dart';
import '../services/punjabi_translation/romanization_normalizer.dart';
import 'package:drift/drift.dart' as drift;

/// Service for managing translation cache with persistent storage
/// 
/// Provides a clean API for caching translations across app sessions,
/// reducing API costs and improving performance.
class TranslationCacheService {
  final TranslationDatabase _database;
  final RomanizationNormalizer _normalizer;
  
  TranslationCacheService()
      : _database = TranslationDatabase.shared,
        _normalizer = RomanizationNormalizer();

  /// Get cached translation if it exists
  Future<TranslationResult?> getTranslation(String originalText) async {
    try {
      final normalized = _normalizer.normalizeLine(originalText);
      final cached = await _database.getTranslation(normalized);
      
      if (cached != null) {
        // Update usage statistics
        await _database.updateUsageStats(normalized);
        
        // Convert database model to TranslationResult
        return TranslationResult(
          originalText: cached.originalText,
          literalTranslation: cached.literalTranslation,
          naturalTranslation: cached.naturalTranslation,
          poeticTranslation: cached.poeticTranslation,
          culturalNotes: cached.culturalNotes,
          source: 'cache', // Mark as coming from cache
          confidence: 1.0, // Cached translations are complete
          wordsTranslated: originalText.split(RegExp(r'\s+')).length,
          totalWords: originalText.split(RegExp(r'\s+')).length,
        );
      }
      
      return null;
    } catch (e) {
      // If cache fails, return null to trigger fresh translation
      debugPrint('Cache lookup error: $e');
      return null;
    }
  }

  /// Save translation to cache
  Future<void> saveTranslation(
    TranslationResult result, {
    double apiCost = 0.0,
    String? songId,
  }) async {
    try {
      final normalized = _normalizer.normalizeLine(result.originalText);
      
      await _database.saveTranslation(
        TranslationCacheCompanion.insert(
          originalText: result.originalText,
          normalizedText: normalized,
          literalTranslation: result.literalTranslation,
          naturalTranslation: result.naturalTranslation,
          poeticTranslation: result.poeticTranslation,
          culturalNotes: drift.Value(result.culturalNotes),
          source: result.source,
          apiCost: drift.Value(apiCost),
          firstSongId: drift.Value(songId),
        ),
      );
    } catch (e) {
      // Log but don't throw - cache failures shouldn't break translations
      debugPrint('Cache save error: $e');
    }
  }

  /// Get all cached translations (for UI browsing)
  Future<List<TranslationCacheData>> getAllTranslations({
    int? limit,
    String orderBy = 'recent',
  }) async {
    return _database.getAllTranslations(limit: limit, orderBy: orderBy);
  }

  /// Search cached translations
  Future<List<TranslationCacheData>> searchTranslations(String query) async {
    return _database.searchTranslations(query);
  }

  /// Get cache statistics
  Future<Map<String, dynamic>> getStatistics() async {
    return _database.getStatistics();
  }

  /// Get cache size (number of entries)
  Future<int> getCacheSize() async {
    final stats = await _database.getStatistics();
    return stats['totalTranslations'] as int;
  }

  /// Get total cost saved by using cache
  Future<double> getCostSaved() async {
    final stats = await _database.getStatistics();
    return stats['totalCostSaved'] as double;
  }

  /// Get cache hit rate percentage
  Future<double> getCacheHitRate() async {
    final stats = await _database.getStatistics();
    return stats['cacheHitRate'] as double;
  }

  /// Clear all cache entries
  Future<void> clearCache() async {
    await _database.clearCache();
  }

  /// Clean up old/unused translations
  Future<int> cleanupOldEntries({
    int daysOld = 90,
    int maxUnused = 2,
  }) async {
    return _database.cleanupOldTranslations(
      daysOld: daysOld,
      maxUnused: maxUnused,
    );
  }

  /// Export cache to JSON format
  Future<Map<String, dynamic>> exportCache() async {
    return _database.exportToJson();
  }

  /// Import cache from JSON format
  Future<int> importCache(Map<String, dynamic> data) async {
    return _database.importFromJson(data);
  }

  /// Check if a translation exists in cache
  Future<bool> hasTranslation(String originalText) async {
    final result = await getTranslation(originalText);
    return result != null;
  }

  /// Update user rating for a translation
  Future<void> updateRating(String originalText, int rating) async {
    if (rating < 1 || rating > 5) {
      throw ArgumentError('Rating must be between 1 and 5');
    }
    
    final normalized = _normalizer.normalizeLine(originalText);
    final existing = await _database.getTranslation(normalized);
    
    if (existing != null) {
      await (_database.update(_database.translationCache)
            ..where((t) => t.id.equals(existing.id)))
          .write(TranslationCacheCompanion(
        userRating: drift.Value(rating),
      ));
    }
  }

  /// Get most popular translations (by usage)
  Future<List<TranslationCacheData>> getMostPopular({int limit = 10}) async {
    return _database.getAllTranslations(
      limit: limit,
      orderBy: 'popular',
    );
  }

  /// Get recently used translations
  Future<List<TranslationCacheData>> getRecentlyUsed({int limit = 10}) async {
    return _database.getAllTranslations(
      limit: limit,
      orderBy: 'recent',
    );
  }

  /// Close database connection
  Future<void> close() async {
    await _database.close();
  }
}
