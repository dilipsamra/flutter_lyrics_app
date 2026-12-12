import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'translation_database.g.dart';

/// Table for caching translations permanently
class TranslationCache extends Table {
  // Primary key
  IntColumn get id => integer().autoIncrement()();
  
  // Original and normalized text
  TextColumn get originalText => text()();
  TextColumn get normalizedText => text().unique()();
  
  // Three translation styles
  TextColumn get literalTranslation => text()();
  TextColumn get naturalTranslation => text()();
  TextColumn get poeticTranslation => text()();
  
  // Metadata
  TextColumn get culturalNotes => text().nullable()();
  TextColumn get source => text()(); // 'glossary', 'gpt', 'phrase-rule', 'manual'
  
  // Usage tracking
  IntColumn get timesUsed => integer().withDefault(const Constant(1))();
  DateTimeColumn get lastUsedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  
  // Cost tracking
  RealColumn get apiCost => real().withDefault(const Constant(0.0))();
  IntColumn get userRating => integer().nullable()(); // 1-5 stars
  
  // Song context (optional)
  TextColumn get firstSongId => text().nullable()();
  IntColumn get songCount => integer().withDefault(const Constant(1))();
}

/// Translation statistics
class TranslationStats extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get statKey => text().unique()();
  TextColumn get statValue => text()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Whole-song translations (summary + per-line meaning), keyed by Spotify id.
@DataClassName('SongTranslationRow')
class SongTranslations extends Table {
  TextColumn get songId => text()();
  // JSON-encoded SongTranslation
  TextColumn get payload => text()();
  TextColumn get source => text()();
  // Hash of the lyrics the translation was made from; if Genius lyrics
  // change, the cached translation is ignored.
  TextColumn get lyricsHash => text()();
  // JSON-encoded Song, for the saved-translations library (v3+).
  TextColumn get songJson => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {songId};
}

@DriftDatabase(tables: [TranslationCache, TranslationStats, SongTranslations])
class TranslationDatabase extends _$TranslationDatabase {
  TranslationDatabase() : super(_openConnection());

  /// For tests: e.g. `TranslationDatabase.forTesting(NativeDatabase.memory())`.
  TranslationDatabase.forTesting(super.executor);

  /// Single shared connection; multiple instances on one sqlite file cause
  /// drift warnings and lock contention.
  static TranslationDatabase? _shared;
  static TranslationDatabase get shared => _shared ??= TranslationDatabase();

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(songTranslations);
            // v1 cached failed/low-quality line translations and then served
            // them as authoritative. Purge them so they get redone.
            await (delete(translationCache)
                  ..where((t) => t.source.isIn([
                        'glossary',
                        'glossary-incomplete',
                        'glossary-with-gpt-error',
                        'gpt-fallback-error',
                      ])))
                .go();
          }
          if (from == 2) {
            await m.addColumn(songTranslations, songTranslations.songJson);
          }
        },
      );

  // ---- Song-level translations ----

  Future<SongTranslationRow?> getSongTranslation(String songId) {
    return (select(songTranslations)..where((t) => t.songId.equals(songId)))
        .getSingleOrNull();
  }

  Future<void> saveSongTranslation(SongTranslationsCompanion entry) {
    return into(songTranslations).insertOnConflictUpdate(entry);
  }

  /// Saved song translations, newest first (only rows with song metadata).
  Future<List<SongTranslationRow>> getSavedSongTranslations() {
    return (select(songTranslations)
          ..where((t) => t.songJson.isNotNull())
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<int> deleteSongTranslation(String songId) {
    return (delete(songTranslations)..where((t) => t.songId.equals(songId)))
        .go();
  }

  // Get translation by normalized text
  Future<TranslationCacheData?> getTranslation(String normalizedText) async {
    return (select(translationCache)
          ..where((t) => t.normalizedText.equals(normalizedText)))
        .getSingleOrNull();
  }

  // Save or update translation
  Future<int> saveTranslation(TranslationCacheCompanion entry) async {
    return into(translationCache).insertOnConflictUpdate(entry);
  }

  // Update usage statistics
  Future<void> updateUsageStats(String normalizedText) async {
    final existing = await getTranslation(normalizedText);
    if (existing != null) {
      await (update(translationCache)
            ..where((t) => t.id.equals(existing.id)))
          .write(TranslationCacheCompanion(
        timesUsed: Value(existing.timesUsed + 1),
        lastUsedAt: Value(DateTime.now()),
      ));
    }
  }

  // Get all translations (for browsing)
  Future<List<TranslationCacheData>> getAllTranslations({
    int? limit,
    String? orderBy,
  }) async {
    final query = select(translationCache);
    
    if (orderBy == 'popular') {
      query.orderBy([(t) => OrderingTerm.desc(t.timesUsed)]);
    } else if (orderBy == 'recent') {
      query.orderBy([(t) => OrderingTerm.desc(t.lastUsedAt)]);
    } else {
      query.orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    }
    
    if (limit != null) {
      query.limit(limit);
    }
    
    return query.get();
  }

  // Search translations
  Future<List<TranslationCacheData>> searchTranslations(String searchTerm) async {
    final term = '%${searchTerm.toLowerCase()}%';
    return (select(translationCache)
          ..where((t) =>
              t.originalText.lower().like(term) |
              t.naturalTranslation.lower().like(term)))
        .get();
  }

  // Get statistics
  Future<Map<String, dynamic>> getStatistics() async {
    final count = await _getCount();
    final totalCost = await _getTotalCost();
    final cacheHitRate = await _getCacheHitRate();
    final mostPopular = await _getMostPopular();
    
    return {
      'totalTranslations': count,
      'totalCostSaved': totalCost,
      'cacheHitRate': cacheHitRate,
      'mostPopular': mostPopular,
      'lastUpdated': DateTime.now().toIso8601String(),
    };
  }

  Future<int> _getCount() async {
    final query = selectOnly(translationCache)..addColumns([translationCache.id.count()]);
    final result = await query.getSingle();
    return result.read(translationCache.id.count()) ?? 0;
  }

  Future<double> _getTotalCost() async {
    final query = selectOnly(translationCache)..addColumns([translationCache.apiCost.sum()]);
    final result = await query.getSingle();
    return result.read(translationCache.apiCost.sum()) ?? 0.0;
  }

  Future<double> _getCacheHitRate() async {
    // This would need additional tracking - simplified for now
    final query = selectOnly(translationCache)..addColumns([translationCache.timesUsed.avg()]);
    final result = await query.getSingle();
    final avgUses = result.read(translationCache.timesUsed.avg()) ?? 0.0;
    return avgUses > 1 ? ((avgUses - 1) / avgUses) * 100 : 0.0;
  }

  Future<String?> _getMostPopular() async {
    final result = await (select(translationCache)
          ..orderBy([(t) => OrderingTerm.desc(t.timesUsed)])
          ..limit(1))
        .getSingleOrNull();
    return result?.originalText;
  }

  // Clear all cache
  Future<int> clearCache() async {
    return delete(translationCache).go();
  }

  // Delete old/unused translations
  Future<int> cleanupOldTranslations({int daysOld = 90, int maxUnused = 2}) async {
    final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));
    return (delete(translationCache)
          ..where((t) =>
              t.lastUsedAt.isSmallerThanValue(cutoffDate) &
              t.timesUsed.isSmallerOrEqualValue(maxUnused)))
        .go();
  }

  // Export database as JSON
  Future<Map<String, dynamic>> exportToJson() async {
    final translations = await getAllTranslations();
    return {
      'version': schemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'count': translations.length,
      'translations': translations.map((t) => {
            'originalText': t.originalText,
            'normalizedText': t.normalizedText,
            'literalTranslation': t.literalTranslation,
            'naturalTranslation': t.naturalTranslation,
            'poeticTranslation': t.poeticTranslation,
            'culturalNotes': t.culturalNotes,
            'source': t.source,
            'timesUsed': t.timesUsed,
            'apiCost': t.apiCost,
            'userRating': t.userRating,
          }).toList(),
    };
  }

  // Import from JSON
  Future<int> importFromJson(Map<String, dynamic> data) async {
    final translations = data['translations'] as List;
    int imported = 0;
    
    for (final trans in translations) {
      try {
        await saveTranslation(TranslationCacheCompanion.insert(
          originalText: trans['originalText'],
          normalizedText: trans['normalizedText'],
          literalTranslation: trans['literalTranslation'],
          naturalTranslation: trans['naturalTranslation'],
          poeticTranslation: trans['poeticTranslation'],
          culturalNotes: Value(trans['culturalNotes']),
          source: trans['source'],
          timesUsed: Value(trans['timesUsed'] ?? 1),
          apiCost: Value((trans['apiCost'] ?? 0.0).toDouble()),
          userRating: Value(trans['userRating']),
        ));
        imported++;
      } catch (e) {
        // Skip duplicates or invalid entries
        continue;
      }
    }
    
    return imported;
  }
}

QueryExecutor _openConnection() {
  return driftDatabase(name: 'translation_cache');
}
