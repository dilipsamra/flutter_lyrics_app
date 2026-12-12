// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'translation_database.dart';

// ignore_for_file: type=lint
class $TranslationCacheTable extends TranslationCache
    with TableInfo<$TranslationCacheTable, TranslationCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TranslationCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _originalTextMeta =
      const VerificationMeta('originalText');
  @override
  late final GeneratedColumn<String> originalText = GeneratedColumn<String>(
      'original_text', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _normalizedTextMeta =
      const VerificationMeta('normalizedText');
  @override
  late final GeneratedColumn<String> normalizedText = GeneratedColumn<String>(
      'normalized_text', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _literalTranslationMeta =
      const VerificationMeta('literalTranslation');
  @override
  late final GeneratedColumn<String> literalTranslation =
      GeneratedColumn<String>('literal_translation', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _naturalTranslationMeta =
      const VerificationMeta('naturalTranslation');
  @override
  late final GeneratedColumn<String> naturalTranslation =
      GeneratedColumn<String>('natural_translation', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _poeticTranslationMeta =
      const VerificationMeta('poeticTranslation');
  @override
  late final GeneratedColumn<String> poeticTranslation =
      GeneratedColumn<String>('poetic_translation', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _culturalNotesMeta =
      const VerificationMeta('culturalNotes');
  @override
  late final GeneratedColumn<String> culturalNotes = GeneratedColumn<String>(
      'cultural_notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _timesUsedMeta =
      const VerificationMeta('timesUsed');
  @override
  late final GeneratedColumn<int> timesUsed = GeneratedColumn<int>(
      'times_used', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _lastUsedAtMeta =
      const VerificationMeta('lastUsedAt');
  @override
  late final GeneratedColumn<DateTime> lastUsedAt = GeneratedColumn<DateTime>(
      'last_used_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _apiCostMeta =
      const VerificationMeta('apiCost');
  @override
  late final GeneratedColumn<double> apiCost = GeneratedColumn<double>(
      'api_cost', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _userRatingMeta =
      const VerificationMeta('userRating');
  @override
  late final GeneratedColumn<int> userRating = GeneratedColumn<int>(
      'user_rating', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _firstSongIdMeta =
      const VerificationMeta('firstSongId');
  @override
  late final GeneratedColumn<String> firstSongId = GeneratedColumn<String>(
      'first_song_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _songCountMeta =
      const VerificationMeta('songCount');
  @override
  late final GeneratedColumn<int> songCount = GeneratedColumn<int>(
      'song_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        originalText,
        normalizedText,
        literalTranslation,
        naturalTranslation,
        poeticTranslation,
        culturalNotes,
        source,
        timesUsed,
        lastUsedAt,
        createdAt,
        apiCost,
        userRating,
        firstSongId,
        songCount
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'translation_cache';
  @override
  VerificationContext validateIntegrity(
      Insertable<TranslationCacheData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('original_text')) {
      context.handle(
          _originalTextMeta,
          originalText.isAcceptableOrUnknown(
              data['original_text']!, _originalTextMeta));
    } else if (isInserting) {
      context.missing(_originalTextMeta);
    }
    if (data.containsKey('normalized_text')) {
      context.handle(
          _normalizedTextMeta,
          normalizedText.isAcceptableOrUnknown(
              data['normalized_text']!, _normalizedTextMeta));
    } else if (isInserting) {
      context.missing(_normalizedTextMeta);
    }
    if (data.containsKey('literal_translation')) {
      context.handle(
          _literalTranslationMeta,
          literalTranslation.isAcceptableOrUnknown(
              data['literal_translation']!, _literalTranslationMeta));
    } else if (isInserting) {
      context.missing(_literalTranslationMeta);
    }
    if (data.containsKey('natural_translation')) {
      context.handle(
          _naturalTranslationMeta,
          naturalTranslation.isAcceptableOrUnknown(
              data['natural_translation']!, _naturalTranslationMeta));
    } else if (isInserting) {
      context.missing(_naturalTranslationMeta);
    }
    if (data.containsKey('poetic_translation')) {
      context.handle(
          _poeticTranslationMeta,
          poeticTranslation.isAcceptableOrUnknown(
              data['poetic_translation']!, _poeticTranslationMeta));
    } else if (isInserting) {
      context.missing(_poeticTranslationMeta);
    }
    if (data.containsKey('cultural_notes')) {
      context.handle(
          _culturalNotesMeta,
          culturalNotes.isAcceptableOrUnknown(
              data['cultural_notes']!, _culturalNotesMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('times_used')) {
      context.handle(_timesUsedMeta,
          timesUsed.isAcceptableOrUnknown(data['times_used']!, _timesUsedMeta));
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
          _lastUsedAtMeta,
          lastUsedAt.isAcceptableOrUnknown(
              data['last_used_at']!, _lastUsedAtMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('api_cost')) {
      context.handle(_apiCostMeta,
          apiCost.isAcceptableOrUnknown(data['api_cost']!, _apiCostMeta));
    }
    if (data.containsKey('user_rating')) {
      context.handle(
          _userRatingMeta,
          userRating.isAcceptableOrUnknown(
              data['user_rating']!, _userRatingMeta));
    }
    if (data.containsKey('first_song_id')) {
      context.handle(
          _firstSongIdMeta,
          firstSongId.isAcceptableOrUnknown(
              data['first_song_id']!, _firstSongIdMeta));
    }
    if (data.containsKey('song_count')) {
      context.handle(_songCountMeta,
          songCount.isAcceptableOrUnknown(data['song_count']!, _songCountMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TranslationCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TranslationCacheData(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      originalText: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}original_text'])!,
      normalizedText: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}normalized_text'])!,
      literalTranslation: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}literal_translation'])!,
      naturalTranslation: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}natural_translation'])!,
      poeticTranslation: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}poetic_translation'])!,
      culturalNotes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cultural_notes']),
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      timesUsed: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}times_used'])!,
      lastUsedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}last_used_at'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      apiCost: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}api_cost'])!,
      userRating: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}user_rating']),
      firstSongId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}first_song_id']),
      songCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}song_count'])!,
    );
  }

  @override
  $TranslationCacheTable createAlias(String alias) {
    return $TranslationCacheTable(attachedDatabase, alias);
  }
}

class TranslationCacheData extends DataClass
    implements Insertable<TranslationCacheData> {
  final int id;
  final String originalText;
  final String normalizedText;
  final String literalTranslation;
  final String naturalTranslation;
  final String poeticTranslation;
  final String? culturalNotes;
  final String source;
  final int timesUsed;
  final DateTime lastUsedAt;
  final DateTime createdAt;
  final double apiCost;
  final int? userRating;
  final String? firstSongId;
  final int songCount;
  const TranslationCacheData(
      {required this.id,
      required this.originalText,
      required this.normalizedText,
      required this.literalTranslation,
      required this.naturalTranslation,
      required this.poeticTranslation,
      this.culturalNotes,
      required this.source,
      required this.timesUsed,
      required this.lastUsedAt,
      required this.createdAt,
      required this.apiCost,
      this.userRating,
      this.firstSongId,
      required this.songCount});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['original_text'] = Variable<String>(originalText);
    map['normalized_text'] = Variable<String>(normalizedText);
    map['literal_translation'] = Variable<String>(literalTranslation);
    map['natural_translation'] = Variable<String>(naturalTranslation);
    map['poetic_translation'] = Variable<String>(poeticTranslation);
    if (!nullToAbsent || culturalNotes != null) {
      map['cultural_notes'] = Variable<String>(culturalNotes);
    }
    map['source'] = Variable<String>(source);
    map['times_used'] = Variable<int>(timesUsed);
    map['last_used_at'] = Variable<DateTime>(lastUsedAt);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['api_cost'] = Variable<double>(apiCost);
    if (!nullToAbsent || userRating != null) {
      map['user_rating'] = Variable<int>(userRating);
    }
    if (!nullToAbsent || firstSongId != null) {
      map['first_song_id'] = Variable<String>(firstSongId);
    }
    map['song_count'] = Variable<int>(songCount);
    return map;
  }

  TranslationCacheCompanion toCompanion(bool nullToAbsent) {
    return TranslationCacheCompanion(
      id: Value(id),
      originalText: Value(originalText),
      normalizedText: Value(normalizedText),
      literalTranslation: Value(literalTranslation),
      naturalTranslation: Value(naturalTranslation),
      poeticTranslation: Value(poeticTranslation),
      culturalNotes: culturalNotes == null && nullToAbsent
          ? const Value.absent()
          : Value(culturalNotes),
      source: Value(source),
      timesUsed: Value(timesUsed),
      lastUsedAt: Value(lastUsedAt),
      createdAt: Value(createdAt),
      apiCost: Value(apiCost),
      userRating: userRating == null && nullToAbsent
          ? const Value.absent()
          : Value(userRating),
      firstSongId: firstSongId == null && nullToAbsent
          ? const Value.absent()
          : Value(firstSongId),
      songCount: Value(songCount),
    );
  }

  factory TranslationCacheData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TranslationCacheData(
      id: serializer.fromJson<int>(json['id']),
      originalText: serializer.fromJson<String>(json['originalText']),
      normalizedText: serializer.fromJson<String>(json['normalizedText']),
      literalTranslation:
          serializer.fromJson<String>(json['literalTranslation']),
      naturalTranslation:
          serializer.fromJson<String>(json['naturalTranslation']),
      poeticTranslation: serializer.fromJson<String>(json['poeticTranslation']),
      culturalNotes: serializer.fromJson<String?>(json['culturalNotes']),
      source: serializer.fromJson<String>(json['source']),
      timesUsed: serializer.fromJson<int>(json['timesUsed']),
      lastUsedAt: serializer.fromJson<DateTime>(json['lastUsedAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      apiCost: serializer.fromJson<double>(json['apiCost']),
      userRating: serializer.fromJson<int?>(json['userRating']),
      firstSongId: serializer.fromJson<String?>(json['firstSongId']),
      songCount: serializer.fromJson<int>(json['songCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'originalText': serializer.toJson<String>(originalText),
      'normalizedText': serializer.toJson<String>(normalizedText),
      'literalTranslation': serializer.toJson<String>(literalTranslation),
      'naturalTranslation': serializer.toJson<String>(naturalTranslation),
      'poeticTranslation': serializer.toJson<String>(poeticTranslation),
      'culturalNotes': serializer.toJson<String?>(culturalNotes),
      'source': serializer.toJson<String>(source),
      'timesUsed': serializer.toJson<int>(timesUsed),
      'lastUsedAt': serializer.toJson<DateTime>(lastUsedAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'apiCost': serializer.toJson<double>(apiCost),
      'userRating': serializer.toJson<int?>(userRating),
      'firstSongId': serializer.toJson<String?>(firstSongId),
      'songCount': serializer.toJson<int>(songCount),
    };
  }

  TranslationCacheData copyWith(
          {int? id,
          String? originalText,
          String? normalizedText,
          String? literalTranslation,
          String? naturalTranslation,
          String? poeticTranslation,
          Value<String?> culturalNotes = const Value.absent(),
          String? source,
          int? timesUsed,
          DateTime? lastUsedAt,
          DateTime? createdAt,
          double? apiCost,
          Value<int?> userRating = const Value.absent(),
          Value<String?> firstSongId = const Value.absent(),
          int? songCount}) =>
      TranslationCacheData(
        id: id ?? this.id,
        originalText: originalText ?? this.originalText,
        normalizedText: normalizedText ?? this.normalizedText,
        literalTranslation: literalTranslation ?? this.literalTranslation,
        naturalTranslation: naturalTranslation ?? this.naturalTranslation,
        poeticTranslation: poeticTranslation ?? this.poeticTranslation,
        culturalNotes:
            culturalNotes.present ? culturalNotes.value : this.culturalNotes,
        source: source ?? this.source,
        timesUsed: timesUsed ?? this.timesUsed,
        lastUsedAt: lastUsedAt ?? this.lastUsedAt,
        createdAt: createdAt ?? this.createdAt,
        apiCost: apiCost ?? this.apiCost,
        userRating: userRating.present ? userRating.value : this.userRating,
        firstSongId: firstSongId.present ? firstSongId.value : this.firstSongId,
        songCount: songCount ?? this.songCount,
      );
  TranslationCacheData copyWithCompanion(TranslationCacheCompanion data) {
    return TranslationCacheData(
      id: data.id.present ? data.id.value : this.id,
      originalText: data.originalText.present
          ? data.originalText.value
          : this.originalText,
      normalizedText: data.normalizedText.present
          ? data.normalizedText.value
          : this.normalizedText,
      literalTranslation: data.literalTranslation.present
          ? data.literalTranslation.value
          : this.literalTranslation,
      naturalTranslation: data.naturalTranslation.present
          ? data.naturalTranslation.value
          : this.naturalTranslation,
      poeticTranslation: data.poeticTranslation.present
          ? data.poeticTranslation.value
          : this.poeticTranslation,
      culturalNotes: data.culturalNotes.present
          ? data.culturalNotes.value
          : this.culturalNotes,
      source: data.source.present ? data.source.value : this.source,
      timesUsed: data.timesUsed.present ? data.timesUsed.value : this.timesUsed,
      lastUsedAt:
          data.lastUsedAt.present ? data.lastUsedAt.value : this.lastUsedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      apiCost: data.apiCost.present ? data.apiCost.value : this.apiCost,
      userRating:
          data.userRating.present ? data.userRating.value : this.userRating,
      firstSongId:
          data.firstSongId.present ? data.firstSongId.value : this.firstSongId,
      songCount: data.songCount.present ? data.songCount.value : this.songCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TranslationCacheData(')
          ..write('id: $id, ')
          ..write('originalText: $originalText, ')
          ..write('normalizedText: $normalizedText, ')
          ..write('literalTranslation: $literalTranslation, ')
          ..write('naturalTranslation: $naturalTranslation, ')
          ..write('poeticTranslation: $poeticTranslation, ')
          ..write('culturalNotes: $culturalNotes, ')
          ..write('source: $source, ')
          ..write('timesUsed: $timesUsed, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('apiCost: $apiCost, ')
          ..write('userRating: $userRating, ')
          ..write('firstSongId: $firstSongId, ')
          ..write('songCount: $songCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      originalText,
      normalizedText,
      literalTranslation,
      naturalTranslation,
      poeticTranslation,
      culturalNotes,
      source,
      timesUsed,
      lastUsedAt,
      createdAt,
      apiCost,
      userRating,
      firstSongId,
      songCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TranslationCacheData &&
          other.id == this.id &&
          other.originalText == this.originalText &&
          other.normalizedText == this.normalizedText &&
          other.literalTranslation == this.literalTranslation &&
          other.naturalTranslation == this.naturalTranslation &&
          other.poeticTranslation == this.poeticTranslation &&
          other.culturalNotes == this.culturalNotes &&
          other.source == this.source &&
          other.timesUsed == this.timesUsed &&
          other.lastUsedAt == this.lastUsedAt &&
          other.createdAt == this.createdAt &&
          other.apiCost == this.apiCost &&
          other.userRating == this.userRating &&
          other.firstSongId == this.firstSongId &&
          other.songCount == this.songCount);
}

class TranslationCacheCompanion extends UpdateCompanion<TranslationCacheData> {
  final Value<int> id;
  final Value<String> originalText;
  final Value<String> normalizedText;
  final Value<String> literalTranslation;
  final Value<String> naturalTranslation;
  final Value<String> poeticTranslation;
  final Value<String?> culturalNotes;
  final Value<String> source;
  final Value<int> timesUsed;
  final Value<DateTime> lastUsedAt;
  final Value<DateTime> createdAt;
  final Value<double> apiCost;
  final Value<int?> userRating;
  final Value<String?> firstSongId;
  final Value<int> songCount;
  const TranslationCacheCompanion({
    this.id = const Value.absent(),
    this.originalText = const Value.absent(),
    this.normalizedText = const Value.absent(),
    this.literalTranslation = const Value.absent(),
    this.naturalTranslation = const Value.absent(),
    this.poeticTranslation = const Value.absent(),
    this.culturalNotes = const Value.absent(),
    this.source = const Value.absent(),
    this.timesUsed = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.apiCost = const Value.absent(),
    this.userRating = const Value.absent(),
    this.firstSongId = const Value.absent(),
    this.songCount = const Value.absent(),
  });
  TranslationCacheCompanion.insert({
    this.id = const Value.absent(),
    required String originalText,
    required String normalizedText,
    required String literalTranslation,
    required String naturalTranslation,
    required String poeticTranslation,
    this.culturalNotes = const Value.absent(),
    required String source,
    this.timesUsed = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.apiCost = const Value.absent(),
    this.userRating = const Value.absent(),
    this.firstSongId = const Value.absent(),
    this.songCount = const Value.absent(),
  })  : originalText = Value(originalText),
        normalizedText = Value(normalizedText),
        literalTranslation = Value(literalTranslation),
        naturalTranslation = Value(naturalTranslation),
        poeticTranslation = Value(poeticTranslation),
        source = Value(source);
  static Insertable<TranslationCacheData> custom({
    Expression<int>? id,
    Expression<String>? originalText,
    Expression<String>? normalizedText,
    Expression<String>? literalTranslation,
    Expression<String>? naturalTranslation,
    Expression<String>? poeticTranslation,
    Expression<String>? culturalNotes,
    Expression<String>? source,
    Expression<int>? timesUsed,
    Expression<DateTime>? lastUsedAt,
    Expression<DateTime>? createdAt,
    Expression<double>? apiCost,
    Expression<int>? userRating,
    Expression<String>? firstSongId,
    Expression<int>? songCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (originalText != null) 'original_text': originalText,
      if (normalizedText != null) 'normalized_text': normalizedText,
      if (literalTranslation != null) 'literal_translation': literalTranslation,
      if (naturalTranslation != null) 'natural_translation': naturalTranslation,
      if (poeticTranslation != null) 'poetic_translation': poeticTranslation,
      if (culturalNotes != null) 'cultural_notes': culturalNotes,
      if (source != null) 'source': source,
      if (timesUsed != null) 'times_used': timesUsed,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (apiCost != null) 'api_cost': apiCost,
      if (userRating != null) 'user_rating': userRating,
      if (firstSongId != null) 'first_song_id': firstSongId,
      if (songCount != null) 'song_count': songCount,
    });
  }

  TranslationCacheCompanion copyWith(
      {Value<int>? id,
      Value<String>? originalText,
      Value<String>? normalizedText,
      Value<String>? literalTranslation,
      Value<String>? naturalTranslation,
      Value<String>? poeticTranslation,
      Value<String?>? culturalNotes,
      Value<String>? source,
      Value<int>? timesUsed,
      Value<DateTime>? lastUsedAt,
      Value<DateTime>? createdAt,
      Value<double>? apiCost,
      Value<int?>? userRating,
      Value<String?>? firstSongId,
      Value<int>? songCount}) {
    return TranslationCacheCompanion(
      id: id ?? this.id,
      originalText: originalText ?? this.originalText,
      normalizedText: normalizedText ?? this.normalizedText,
      literalTranslation: literalTranslation ?? this.literalTranslation,
      naturalTranslation: naturalTranslation ?? this.naturalTranslation,
      poeticTranslation: poeticTranslation ?? this.poeticTranslation,
      culturalNotes: culturalNotes ?? this.culturalNotes,
      source: source ?? this.source,
      timesUsed: timesUsed ?? this.timesUsed,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      createdAt: createdAt ?? this.createdAt,
      apiCost: apiCost ?? this.apiCost,
      userRating: userRating ?? this.userRating,
      firstSongId: firstSongId ?? this.firstSongId,
      songCount: songCount ?? this.songCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (originalText.present) {
      map['original_text'] = Variable<String>(originalText.value);
    }
    if (normalizedText.present) {
      map['normalized_text'] = Variable<String>(normalizedText.value);
    }
    if (literalTranslation.present) {
      map['literal_translation'] = Variable<String>(literalTranslation.value);
    }
    if (naturalTranslation.present) {
      map['natural_translation'] = Variable<String>(naturalTranslation.value);
    }
    if (poeticTranslation.present) {
      map['poetic_translation'] = Variable<String>(poeticTranslation.value);
    }
    if (culturalNotes.present) {
      map['cultural_notes'] = Variable<String>(culturalNotes.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (timesUsed.present) {
      map['times_used'] = Variable<int>(timesUsed.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<DateTime>(lastUsedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (apiCost.present) {
      map['api_cost'] = Variable<double>(apiCost.value);
    }
    if (userRating.present) {
      map['user_rating'] = Variable<int>(userRating.value);
    }
    if (firstSongId.present) {
      map['first_song_id'] = Variable<String>(firstSongId.value);
    }
    if (songCount.present) {
      map['song_count'] = Variable<int>(songCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranslationCacheCompanion(')
          ..write('id: $id, ')
          ..write('originalText: $originalText, ')
          ..write('normalizedText: $normalizedText, ')
          ..write('literalTranslation: $literalTranslation, ')
          ..write('naturalTranslation: $naturalTranslation, ')
          ..write('poeticTranslation: $poeticTranslation, ')
          ..write('culturalNotes: $culturalNotes, ')
          ..write('source: $source, ')
          ..write('timesUsed: $timesUsed, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('apiCost: $apiCost, ')
          ..write('userRating: $userRating, ')
          ..write('firstSongId: $firstSongId, ')
          ..write('songCount: $songCount')
          ..write(')'))
        .toString();
  }
}

class $TranslationStatsTable extends TranslationStats
    with TableInfo<$TranslationStatsTable, TranslationStat> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TranslationStatsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _statKeyMeta =
      const VerificationMeta('statKey');
  @override
  late final GeneratedColumn<String> statKey = GeneratedColumn<String>(
      'stat_key', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'));
  static const VerificationMeta _statValueMeta =
      const VerificationMeta('statValue');
  @override
  late final GeneratedColumn<String> statValue = GeneratedColumn<String>(
      'stat_value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [id, statKey, statValue, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'translation_stats';
  @override
  VerificationContext validateIntegrity(Insertable<TranslationStat> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('stat_key')) {
      context.handle(_statKeyMeta,
          statKey.isAcceptableOrUnknown(data['stat_key']!, _statKeyMeta));
    } else if (isInserting) {
      context.missing(_statKeyMeta);
    }
    if (data.containsKey('stat_value')) {
      context.handle(_statValueMeta,
          statValue.isAcceptableOrUnknown(data['stat_value']!, _statValueMeta));
    } else if (isInserting) {
      context.missing(_statValueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TranslationStat map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TranslationStat(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      statKey: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stat_key'])!,
      statValue: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}stat_value'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $TranslationStatsTable createAlias(String alias) {
    return $TranslationStatsTable(attachedDatabase, alias);
  }
}

class TranslationStat extends DataClass implements Insertable<TranslationStat> {
  final int id;
  final String statKey;
  final String statValue;
  final DateTime updatedAt;
  const TranslationStat(
      {required this.id,
      required this.statKey,
      required this.statValue,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['stat_key'] = Variable<String>(statKey);
    map['stat_value'] = Variable<String>(statValue);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  TranslationStatsCompanion toCompanion(bool nullToAbsent) {
    return TranslationStatsCompanion(
      id: Value(id),
      statKey: Value(statKey),
      statValue: Value(statValue),
      updatedAt: Value(updatedAt),
    );
  }

  factory TranslationStat.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TranslationStat(
      id: serializer.fromJson<int>(json['id']),
      statKey: serializer.fromJson<String>(json['statKey']),
      statValue: serializer.fromJson<String>(json['statValue']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'statKey': serializer.toJson<String>(statKey),
      'statValue': serializer.toJson<String>(statValue),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  TranslationStat copyWith(
          {int? id, String? statKey, String? statValue, DateTime? updatedAt}) =>
      TranslationStat(
        id: id ?? this.id,
        statKey: statKey ?? this.statKey,
        statValue: statValue ?? this.statValue,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  TranslationStat copyWithCompanion(TranslationStatsCompanion data) {
    return TranslationStat(
      id: data.id.present ? data.id.value : this.id,
      statKey: data.statKey.present ? data.statKey.value : this.statKey,
      statValue: data.statValue.present ? data.statValue.value : this.statValue,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TranslationStat(')
          ..write('id: $id, ')
          ..write('statKey: $statKey, ')
          ..write('statValue: $statValue, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, statKey, statValue, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TranslationStat &&
          other.id == this.id &&
          other.statKey == this.statKey &&
          other.statValue == this.statValue &&
          other.updatedAt == this.updatedAt);
}

class TranslationStatsCompanion extends UpdateCompanion<TranslationStat> {
  final Value<int> id;
  final Value<String> statKey;
  final Value<String> statValue;
  final Value<DateTime> updatedAt;
  const TranslationStatsCompanion({
    this.id = const Value.absent(),
    this.statKey = const Value.absent(),
    this.statValue = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  TranslationStatsCompanion.insert({
    this.id = const Value.absent(),
    required String statKey,
    required String statValue,
    this.updatedAt = const Value.absent(),
  })  : statKey = Value(statKey),
        statValue = Value(statValue);
  static Insertable<TranslationStat> custom({
    Expression<int>? id,
    Expression<String>? statKey,
    Expression<String>? statValue,
    Expression<DateTime>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (statKey != null) 'stat_key': statKey,
      if (statValue != null) 'stat_value': statValue,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  TranslationStatsCompanion copyWith(
      {Value<int>? id,
      Value<String>? statKey,
      Value<String>? statValue,
      Value<DateTime>? updatedAt}) {
    return TranslationStatsCompanion(
      id: id ?? this.id,
      statKey: statKey ?? this.statKey,
      statValue: statValue ?? this.statValue,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (statKey.present) {
      map['stat_key'] = Variable<String>(statKey.value);
    }
    if (statValue.present) {
      map['stat_value'] = Variable<String>(statValue.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TranslationStatsCompanion(')
          ..write('id: $id, ')
          ..write('statKey: $statKey, ')
          ..write('statValue: $statValue, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

class $SongTranslationsTable extends SongTranslations
    with TableInfo<$SongTranslationsTable, SongTranslationRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SongTranslationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _songIdMeta = const VerificationMeta('songId');
  @override
  late final GeneratedColumn<String> songId = GeneratedColumn<String>(
      'song_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadMeta =
      const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
      'payload', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _lyricsHashMeta =
      const VerificationMeta('lyricsHash');
  @override
  late final GeneratedColumn<String> lyricsHash = GeneratedColumn<String>(
      'lyrics_hash', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _songJsonMeta =
      const VerificationMeta('songJson');
  @override
  late final GeneratedColumn<String> songJson = GeneratedColumn<String>(
      'song_json', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns =>
      [songId, payload, source, lyricsHash, songJson, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'song_translations';
  @override
  VerificationContext validateIntegrity(Insertable<SongTranslationRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('song_id')) {
      context.handle(_songIdMeta,
          songId.isAcceptableOrUnknown(data['song_id']!, _songIdMeta));
    } else if (isInserting) {
      context.missing(_songIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta,
          payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    } else if (isInserting) {
      context.missing(_sourceMeta);
    }
    if (data.containsKey('lyrics_hash')) {
      context.handle(
          _lyricsHashMeta,
          lyricsHash.isAcceptableOrUnknown(
              data['lyrics_hash']!, _lyricsHashMeta));
    } else if (isInserting) {
      context.missing(_lyricsHashMeta);
    }
    if (data.containsKey('song_json')) {
      context.handle(_songJsonMeta,
          songJson.isAcceptableOrUnknown(data['song_json']!, _songJsonMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {songId};
  @override
  SongTranslationRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SongTranslationRow(
      songId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}song_id'])!,
      payload: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload'])!,
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      lyricsHash: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lyrics_hash'])!,
      songJson: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}song_json']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $SongTranslationsTable createAlias(String alias) {
    return $SongTranslationsTable(attachedDatabase, alias);
  }
}

class SongTranslationRow extends DataClass
    implements Insertable<SongTranslationRow> {
  final String songId;
  final String payload;
  final String source;
  final String lyricsHash;
  final String? songJson;
  final DateTime createdAt;
  const SongTranslationRow(
      {required this.songId,
      required this.payload,
      required this.source,
      required this.lyricsHash,
      this.songJson,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['song_id'] = Variable<String>(songId);
    map['payload'] = Variable<String>(payload);
    map['source'] = Variable<String>(source);
    map['lyrics_hash'] = Variable<String>(lyricsHash);
    if (!nullToAbsent || songJson != null) {
      map['song_json'] = Variable<String>(songJson);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  SongTranslationsCompanion toCompanion(bool nullToAbsent) {
    return SongTranslationsCompanion(
      songId: Value(songId),
      payload: Value(payload),
      source: Value(source),
      lyricsHash: Value(lyricsHash),
      songJson: songJson == null && nullToAbsent
          ? const Value.absent()
          : Value(songJson),
      createdAt: Value(createdAt),
    );
  }

  factory SongTranslationRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SongTranslationRow(
      songId: serializer.fromJson<String>(json['songId']),
      payload: serializer.fromJson<String>(json['payload']),
      source: serializer.fromJson<String>(json['source']),
      lyricsHash: serializer.fromJson<String>(json['lyricsHash']),
      songJson: serializer.fromJson<String?>(json['songJson']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'songId': serializer.toJson<String>(songId),
      'payload': serializer.toJson<String>(payload),
      'source': serializer.toJson<String>(source),
      'lyricsHash': serializer.toJson<String>(lyricsHash),
      'songJson': serializer.toJson<String?>(songJson),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  SongTranslationRow copyWith(
          {String? songId,
          String? payload,
          String? source,
          String? lyricsHash,
          Value<String?> songJson = const Value.absent(),
          DateTime? createdAt}) =>
      SongTranslationRow(
        songId: songId ?? this.songId,
        payload: payload ?? this.payload,
        source: source ?? this.source,
        lyricsHash: lyricsHash ?? this.lyricsHash,
        songJson: songJson.present ? songJson.value : this.songJson,
        createdAt: createdAt ?? this.createdAt,
      );
  SongTranslationRow copyWithCompanion(SongTranslationsCompanion data) {
    return SongTranslationRow(
      songId: data.songId.present ? data.songId.value : this.songId,
      payload: data.payload.present ? data.payload.value : this.payload,
      source: data.source.present ? data.source.value : this.source,
      lyricsHash:
          data.lyricsHash.present ? data.lyricsHash.value : this.lyricsHash,
      songJson: data.songJson.present ? data.songJson.value : this.songJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SongTranslationRow(')
          ..write('songId: $songId, ')
          ..write('payload: $payload, ')
          ..write('source: $source, ')
          ..write('lyricsHash: $lyricsHash, ')
          ..write('songJson: $songJson, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(songId, payload, source, lyricsHash, songJson, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SongTranslationRow &&
          other.songId == this.songId &&
          other.payload == this.payload &&
          other.source == this.source &&
          other.lyricsHash == this.lyricsHash &&
          other.songJson == this.songJson &&
          other.createdAt == this.createdAt);
}

class SongTranslationsCompanion extends UpdateCompanion<SongTranslationRow> {
  final Value<String> songId;
  final Value<String> payload;
  final Value<String> source;
  final Value<String> lyricsHash;
  final Value<String?> songJson;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const SongTranslationsCompanion({
    this.songId = const Value.absent(),
    this.payload = const Value.absent(),
    this.source = const Value.absent(),
    this.lyricsHash = const Value.absent(),
    this.songJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SongTranslationsCompanion.insert({
    required String songId,
    required String payload,
    required String source,
    required String lyricsHash,
    this.songJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : songId = Value(songId),
        payload = Value(payload),
        source = Value(source),
        lyricsHash = Value(lyricsHash);
  static Insertable<SongTranslationRow> custom({
    Expression<String>? songId,
    Expression<String>? payload,
    Expression<String>? source,
    Expression<String>? lyricsHash,
    Expression<String>? songJson,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (songId != null) 'song_id': songId,
      if (payload != null) 'payload': payload,
      if (source != null) 'source': source,
      if (lyricsHash != null) 'lyrics_hash': lyricsHash,
      if (songJson != null) 'song_json': songJson,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SongTranslationsCompanion copyWith(
      {Value<String>? songId,
      Value<String>? payload,
      Value<String>? source,
      Value<String>? lyricsHash,
      Value<String?>? songJson,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return SongTranslationsCompanion(
      songId: songId ?? this.songId,
      payload: payload ?? this.payload,
      source: source ?? this.source,
      lyricsHash: lyricsHash ?? this.lyricsHash,
      songJson: songJson ?? this.songJson,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (songId.present) {
      map['song_id'] = Variable<String>(songId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (lyricsHash.present) {
      map['lyrics_hash'] = Variable<String>(lyricsHash.value);
    }
    if (songJson.present) {
      map['song_json'] = Variable<String>(songJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SongTranslationsCompanion(')
          ..write('songId: $songId, ')
          ..write('payload: $payload, ')
          ..write('source: $source, ')
          ..write('lyricsHash: $lyricsHash, ')
          ..write('songJson: $songJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$TranslationDatabase extends GeneratedDatabase {
  _$TranslationDatabase(QueryExecutor e) : super(e);
  $TranslationDatabaseManager get managers => $TranslationDatabaseManager(this);
  late final $TranslationCacheTable translationCache =
      $TranslationCacheTable(this);
  late final $TranslationStatsTable translationStats =
      $TranslationStatsTable(this);
  late final $SongTranslationsTable songTranslations =
      $SongTranslationsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [translationCache, translationStats, songTranslations];
}

typedef $$TranslationCacheTableCreateCompanionBuilder
    = TranslationCacheCompanion Function({
  Value<int> id,
  required String originalText,
  required String normalizedText,
  required String literalTranslation,
  required String naturalTranslation,
  required String poeticTranslation,
  Value<String?> culturalNotes,
  required String source,
  Value<int> timesUsed,
  Value<DateTime> lastUsedAt,
  Value<DateTime> createdAt,
  Value<double> apiCost,
  Value<int?> userRating,
  Value<String?> firstSongId,
  Value<int> songCount,
});
typedef $$TranslationCacheTableUpdateCompanionBuilder
    = TranslationCacheCompanion Function({
  Value<int> id,
  Value<String> originalText,
  Value<String> normalizedText,
  Value<String> literalTranslation,
  Value<String> naturalTranslation,
  Value<String> poeticTranslation,
  Value<String?> culturalNotes,
  Value<String> source,
  Value<int> timesUsed,
  Value<DateTime> lastUsedAt,
  Value<DateTime> createdAt,
  Value<double> apiCost,
  Value<int?> userRating,
  Value<String?> firstSongId,
  Value<int> songCount,
});

class $$TranslationCacheTableFilterComposer
    extends Composer<_$TranslationDatabase, $TranslationCacheTable> {
  $$TranslationCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get originalText => $composableBuilder(
      column: $table.originalText, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get normalizedText => $composableBuilder(
      column: $table.normalizedText,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get literalTranslation => $composableBuilder(
      column: $table.literalTranslation,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get naturalTranslation => $composableBuilder(
      column: $table.naturalTranslation,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get poeticTranslation => $composableBuilder(
      column: $table.poeticTranslation,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get culturalNotes => $composableBuilder(
      column: $table.culturalNotes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timesUsed => $composableBuilder(
      column: $table.timesUsed, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastUsedAt => $composableBuilder(
      column: $table.lastUsedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get apiCost => $composableBuilder(
      column: $table.apiCost, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get userRating => $composableBuilder(
      column: $table.userRating, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get firstSongId => $composableBuilder(
      column: $table.firstSongId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get songCount => $composableBuilder(
      column: $table.songCount, builder: (column) => ColumnFilters(column));
}

class $$TranslationCacheTableOrderingComposer
    extends Composer<_$TranslationDatabase, $TranslationCacheTable> {
  $$TranslationCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get originalText => $composableBuilder(
      column: $table.originalText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get normalizedText => $composableBuilder(
      column: $table.normalizedText,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get literalTranslation => $composableBuilder(
      column: $table.literalTranslation,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get naturalTranslation => $composableBuilder(
      column: $table.naturalTranslation,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get poeticTranslation => $composableBuilder(
      column: $table.poeticTranslation,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get culturalNotes => $composableBuilder(
      column: $table.culturalNotes,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timesUsed => $composableBuilder(
      column: $table.timesUsed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastUsedAt => $composableBuilder(
      column: $table.lastUsedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get apiCost => $composableBuilder(
      column: $table.apiCost, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get userRating => $composableBuilder(
      column: $table.userRating, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get firstSongId => $composableBuilder(
      column: $table.firstSongId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get songCount => $composableBuilder(
      column: $table.songCount, builder: (column) => ColumnOrderings(column));
}

class $$TranslationCacheTableAnnotationComposer
    extends Composer<_$TranslationDatabase, $TranslationCacheTable> {
  $$TranslationCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get originalText => $composableBuilder(
      column: $table.originalText, builder: (column) => column);

  GeneratedColumn<String> get normalizedText => $composableBuilder(
      column: $table.normalizedText, builder: (column) => column);

  GeneratedColumn<String> get literalTranslation => $composableBuilder(
      column: $table.literalTranslation, builder: (column) => column);

  GeneratedColumn<String> get naturalTranslation => $composableBuilder(
      column: $table.naturalTranslation, builder: (column) => column);

  GeneratedColumn<String> get poeticTranslation => $composableBuilder(
      column: $table.poeticTranslation, builder: (column) => column);

  GeneratedColumn<String> get culturalNotes => $composableBuilder(
      column: $table.culturalNotes, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get timesUsed =>
      $composableBuilder(column: $table.timesUsed, builder: (column) => column);

  GeneratedColumn<DateTime> get lastUsedAt => $composableBuilder(
      column: $table.lastUsedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<double> get apiCost =>
      $composableBuilder(column: $table.apiCost, builder: (column) => column);

  GeneratedColumn<int> get userRating => $composableBuilder(
      column: $table.userRating, builder: (column) => column);

  GeneratedColumn<String> get firstSongId => $composableBuilder(
      column: $table.firstSongId, builder: (column) => column);

  GeneratedColumn<int> get songCount =>
      $composableBuilder(column: $table.songCount, builder: (column) => column);
}

class $$TranslationCacheTableTableManager extends RootTableManager<
    _$TranslationDatabase,
    $TranslationCacheTable,
    TranslationCacheData,
    $$TranslationCacheTableFilterComposer,
    $$TranslationCacheTableOrderingComposer,
    $$TranslationCacheTableAnnotationComposer,
    $$TranslationCacheTableCreateCompanionBuilder,
    $$TranslationCacheTableUpdateCompanionBuilder,
    (
      TranslationCacheData,
      BaseReferences<_$TranslationDatabase, $TranslationCacheTable,
          TranslationCacheData>
    ),
    TranslationCacheData,
    PrefetchHooks Function()> {
  $$TranslationCacheTableTableManager(
      _$TranslationDatabase db, $TranslationCacheTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TranslationCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TranslationCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TranslationCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> originalText = const Value.absent(),
            Value<String> normalizedText = const Value.absent(),
            Value<String> literalTranslation = const Value.absent(),
            Value<String> naturalTranslation = const Value.absent(),
            Value<String> poeticTranslation = const Value.absent(),
            Value<String?> culturalNotes = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> timesUsed = const Value.absent(),
            Value<DateTime> lastUsedAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<double> apiCost = const Value.absent(),
            Value<int?> userRating = const Value.absent(),
            Value<String?> firstSongId = const Value.absent(),
            Value<int> songCount = const Value.absent(),
          }) =>
              TranslationCacheCompanion(
            id: id,
            originalText: originalText,
            normalizedText: normalizedText,
            literalTranslation: literalTranslation,
            naturalTranslation: naturalTranslation,
            poeticTranslation: poeticTranslation,
            culturalNotes: culturalNotes,
            source: source,
            timesUsed: timesUsed,
            lastUsedAt: lastUsedAt,
            createdAt: createdAt,
            apiCost: apiCost,
            userRating: userRating,
            firstSongId: firstSongId,
            songCount: songCount,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String originalText,
            required String normalizedText,
            required String literalTranslation,
            required String naturalTranslation,
            required String poeticTranslation,
            Value<String?> culturalNotes = const Value.absent(),
            required String source,
            Value<int> timesUsed = const Value.absent(),
            Value<DateTime> lastUsedAt = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<double> apiCost = const Value.absent(),
            Value<int?> userRating = const Value.absent(),
            Value<String?> firstSongId = const Value.absent(),
            Value<int> songCount = const Value.absent(),
          }) =>
              TranslationCacheCompanion.insert(
            id: id,
            originalText: originalText,
            normalizedText: normalizedText,
            literalTranslation: literalTranslation,
            naturalTranslation: naturalTranslation,
            poeticTranslation: poeticTranslation,
            culturalNotes: culturalNotes,
            source: source,
            timesUsed: timesUsed,
            lastUsedAt: lastUsedAt,
            createdAt: createdAt,
            apiCost: apiCost,
            userRating: userRating,
            firstSongId: firstSongId,
            songCount: songCount,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TranslationCacheTableProcessedTableManager = ProcessedTableManager<
    _$TranslationDatabase,
    $TranslationCacheTable,
    TranslationCacheData,
    $$TranslationCacheTableFilterComposer,
    $$TranslationCacheTableOrderingComposer,
    $$TranslationCacheTableAnnotationComposer,
    $$TranslationCacheTableCreateCompanionBuilder,
    $$TranslationCacheTableUpdateCompanionBuilder,
    (
      TranslationCacheData,
      BaseReferences<_$TranslationDatabase, $TranslationCacheTable,
          TranslationCacheData>
    ),
    TranslationCacheData,
    PrefetchHooks Function()>;
typedef $$TranslationStatsTableCreateCompanionBuilder
    = TranslationStatsCompanion Function({
  Value<int> id,
  required String statKey,
  required String statValue,
  Value<DateTime> updatedAt,
});
typedef $$TranslationStatsTableUpdateCompanionBuilder
    = TranslationStatsCompanion Function({
  Value<int> id,
  Value<String> statKey,
  Value<String> statValue,
  Value<DateTime> updatedAt,
});

class $$TranslationStatsTableFilterComposer
    extends Composer<_$TranslationDatabase, $TranslationStatsTable> {
  $$TranslationStatsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get statKey => $composableBuilder(
      column: $table.statKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get statValue => $composableBuilder(
      column: $table.statValue, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$TranslationStatsTableOrderingComposer
    extends Composer<_$TranslationDatabase, $TranslationStatsTable> {
  $$TranslationStatsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get statKey => $composableBuilder(
      column: $table.statKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get statValue => $composableBuilder(
      column: $table.statValue, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$TranslationStatsTableAnnotationComposer
    extends Composer<_$TranslationDatabase, $TranslationStatsTable> {
  $$TranslationStatsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get statKey =>
      $composableBuilder(column: $table.statKey, builder: (column) => column);

  GeneratedColumn<String> get statValue =>
      $composableBuilder(column: $table.statValue, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$TranslationStatsTableTableManager extends RootTableManager<
    _$TranslationDatabase,
    $TranslationStatsTable,
    TranslationStat,
    $$TranslationStatsTableFilterComposer,
    $$TranslationStatsTableOrderingComposer,
    $$TranslationStatsTableAnnotationComposer,
    $$TranslationStatsTableCreateCompanionBuilder,
    $$TranslationStatsTableUpdateCompanionBuilder,
    (
      TranslationStat,
      BaseReferences<_$TranslationDatabase, $TranslationStatsTable,
          TranslationStat>
    ),
    TranslationStat,
    PrefetchHooks Function()> {
  $$TranslationStatsTableTableManager(
      _$TranslationDatabase db, $TranslationStatsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TranslationStatsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TranslationStatsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TranslationStatsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> statKey = const Value.absent(),
            Value<String> statValue = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              TranslationStatsCompanion(
            id: id,
            statKey: statKey,
            statValue: statValue,
            updatedAt: updatedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String statKey,
            required String statValue,
            Value<DateTime> updatedAt = const Value.absent(),
          }) =>
              TranslationStatsCompanion.insert(
            id: id,
            statKey: statKey,
            statValue: statValue,
            updatedAt: updatedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$TranslationStatsTableProcessedTableManager = ProcessedTableManager<
    _$TranslationDatabase,
    $TranslationStatsTable,
    TranslationStat,
    $$TranslationStatsTableFilterComposer,
    $$TranslationStatsTableOrderingComposer,
    $$TranslationStatsTableAnnotationComposer,
    $$TranslationStatsTableCreateCompanionBuilder,
    $$TranslationStatsTableUpdateCompanionBuilder,
    (
      TranslationStat,
      BaseReferences<_$TranslationDatabase, $TranslationStatsTable,
          TranslationStat>
    ),
    TranslationStat,
    PrefetchHooks Function()>;
typedef $$SongTranslationsTableCreateCompanionBuilder
    = SongTranslationsCompanion Function({
  required String songId,
  required String payload,
  required String source,
  required String lyricsHash,
  Value<String?> songJson,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$SongTranslationsTableUpdateCompanionBuilder
    = SongTranslationsCompanion Function({
  Value<String> songId,
  Value<String> payload,
  Value<String> source,
  Value<String> lyricsHash,
  Value<String?> songJson,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

class $$SongTranslationsTableFilterComposer
    extends Composer<_$TranslationDatabase, $SongTranslationsTable> {
  $$SongTranslationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get songId => $composableBuilder(
      column: $table.songId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lyricsHash => $composableBuilder(
      column: $table.lyricsHash, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get songJson => $composableBuilder(
      column: $table.songJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));
}

class $$SongTranslationsTableOrderingComposer
    extends Composer<_$TranslationDatabase, $SongTranslationsTable> {
  $$SongTranslationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get songId => $composableBuilder(
      column: $table.songId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lyricsHash => $composableBuilder(
      column: $table.lyricsHash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get songJson => $composableBuilder(
      column: $table.songJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));
}

class $$SongTranslationsTableAnnotationComposer
    extends Composer<_$TranslationDatabase, $SongTranslationsTable> {
  $$SongTranslationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get songId =>
      $composableBuilder(column: $table.songId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<String> get lyricsHash => $composableBuilder(
      column: $table.lyricsHash, builder: (column) => column);

  GeneratedColumn<String> get songJson =>
      $composableBuilder(column: $table.songJson, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$SongTranslationsTableTableManager extends RootTableManager<
    _$TranslationDatabase,
    $SongTranslationsTable,
    SongTranslationRow,
    $$SongTranslationsTableFilterComposer,
    $$SongTranslationsTableOrderingComposer,
    $$SongTranslationsTableAnnotationComposer,
    $$SongTranslationsTableCreateCompanionBuilder,
    $$SongTranslationsTableUpdateCompanionBuilder,
    (
      SongTranslationRow,
      BaseReferences<_$TranslationDatabase, $SongTranslationsTable,
          SongTranslationRow>
    ),
    SongTranslationRow,
    PrefetchHooks Function()> {
  $$SongTranslationsTableTableManager(
      _$TranslationDatabase db, $SongTranslationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SongTranslationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SongTranslationsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SongTranslationsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> songId = const Value.absent(),
            Value<String> payload = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<String> lyricsHash = const Value.absent(),
            Value<String?> songJson = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SongTranslationsCompanion(
            songId: songId,
            payload: payload,
            source: source,
            lyricsHash: lyricsHash,
            songJson: songJson,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String songId,
            required String payload,
            required String source,
            required String lyricsHash,
            Value<String?> songJson = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SongTranslationsCompanion.insert(
            songId: songId,
            payload: payload,
            source: source,
            lyricsHash: lyricsHash,
            songJson: songJson,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SongTranslationsTableProcessedTableManager = ProcessedTableManager<
    _$TranslationDatabase,
    $SongTranslationsTable,
    SongTranslationRow,
    $$SongTranslationsTableFilterComposer,
    $$SongTranslationsTableOrderingComposer,
    $$SongTranslationsTableAnnotationComposer,
    $$SongTranslationsTableCreateCompanionBuilder,
    $$SongTranslationsTableUpdateCompanionBuilder,
    (
      SongTranslationRow,
      BaseReferences<_$TranslationDatabase, $SongTranslationsTable,
          SongTranslationRow>
    ),
    SongTranslationRow,
    PrefetchHooks Function()>;

class $TranslationDatabaseManager {
  final _$TranslationDatabase _db;
  $TranslationDatabaseManager(this._db);
  $$TranslationCacheTableTableManager get translationCache =>
      $$TranslationCacheTableTableManager(_db, _db.translationCache);
  $$TranslationStatsTableTableManager get translationStats =>
      $$TranslationStatsTableTableManager(_db, _db.translationStats);
  $$SongTranslationsTableTableManager get songTranslations =>
      $$SongTranslationsTableTableManager(_db, _db.songTranslations);
}
