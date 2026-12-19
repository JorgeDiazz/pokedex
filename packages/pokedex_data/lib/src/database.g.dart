// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $PokedexPagesTable extends PokedexPages
    with TableInfo<$PokedexPagesTable, SavedPage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PokedexPagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _firstPositionMeta = const VerificationMeta(
    'firstPosition',
  );
  @override
  late final GeneratedColumn<int> firstPosition = GeneratedColumn<int>(
    'first_position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> savedAt =
      GeneratedColumn<int>(
        'saved_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PokedexPagesTable.$convertersavedAt);
  static const VerificationMeta _hasNextMeta = const VerificationMeta(
    'hasNext',
  );
  @override
  late final GeneratedColumn<bool> hasNext = GeneratedColumn<bool>(
    'has_next',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_next" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [firstPosition, savedAt, hasNext];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pokedex_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedPage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('first_position')) {
      context.handle(
        _firstPositionMeta,
        firstPosition.isAcceptableOrUnknown(
          data['first_position']!,
          _firstPositionMeta,
        ),
      );
    }
    if (data.containsKey('has_next')) {
      context.handle(
        _hasNextMeta,
        hasNext.isAcceptableOrUnknown(data['has_next']!, _hasNextMeta),
      );
    } else if (isInserting) {
      context.missing(_hasNextMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {firstPosition};
  @override
  SavedPage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedPage(
      firstPosition: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_position'],
      )!,
      savedAt: $PokedexPagesTable.$convertersavedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}saved_at'],
        )!,
      ),
      hasNext: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_next'],
      )!,
    );
  }

  @override
  $PokedexPagesTable createAlias(String alias) {
    return $PokedexPagesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertersavedAt =
      const EpochMilliseconds();
}

class SavedPage extends DataClass implements Insertable<SavedPage> {
  /// The position of the first entry of the page, which is its offset in
  /// PokéAPI: 0, 20, 40 and so on.
  final int firstPosition;

  /// When the page was saved, which decides whether it is fresh or stale.
  ///
  /// A refresh moves it back to the beginning of time, which makes the page
  /// stale whatever its age.
  final DateTime savedAt;

  /// Whether PokéAPI has a page after this one.
  final bool hasNext;
  const SavedPage({
    required this.firstPosition,
    required this.savedAt,
    required this.hasNext,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['first_position'] = Variable<int>(firstPosition);
    {
      map['saved_at'] = Variable<int>(
        $PokedexPagesTable.$convertersavedAt.toSql(savedAt),
      );
    }
    map['has_next'] = Variable<bool>(hasNext);
    return map;
  }

  PokedexPagesCompanion toCompanion(bool nullToAbsent) {
    return PokedexPagesCompanion(
      firstPosition: Value(firstPosition),
      savedAt: Value(savedAt),
      hasNext: Value(hasNext),
    );
  }

  factory SavedPage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedPage(
      firstPosition: serializer.fromJson<int>(json['firstPosition']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
      hasNext: serializer.fromJson<bool>(json['hasNext']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'firstPosition': serializer.toJson<int>(firstPosition),
      'savedAt': serializer.toJson<DateTime>(savedAt),
      'hasNext': serializer.toJson<bool>(hasNext),
    };
  }

  SavedPage copyWith({int? firstPosition, DateTime? savedAt, bool? hasNext}) =>
      SavedPage(
        firstPosition: firstPosition ?? this.firstPosition,
        savedAt: savedAt ?? this.savedAt,
        hasNext: hasNext ?? this.hasNext,
      );
  SavedPage copyWithCompanion(PokedexPagesCompanion data) {
    return SavedPage(
      firstPosition: data.firstPosition.present
          ? data.firstPosition.value
          : this.firstPosition,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
      hasNext: data.hasNext.present ? data.hasNext.value : this.hasNext,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedPage(')
          ..write('firstPosition: $firstPosition, ')
          ..write('savedAt: $savedAt, ')
          ..write('hasNext: $hasNext')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(firstPosition, savedAt, hasNext);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedPage &&
          other.firstPosition == this.firstPosition &&
          other.savedAt == this.savedAt &&
          other.hasNext == this.hasNext);
}

class PokedexPagesCompanion extends UpdateCompanion<SavedPage> {
  final Value<int> firstPosition;
  final Value<DateTime> savedAt;
  final Value<bool> hasNext;
  const PokedexPagesCompanion({
    this.firstPosition = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.hasNext = const Value.absent(),
  });
  PokedexPagesCompanion.insert({
    this.firstPosition = const Value.absent(),
    required DateTime savedAt,
    required bool hasNext,
  }) : savedAt = Value(savedAt),
       hasNext = Value(hasNext);
  static Insertable<SavedPage> custom({
    Expression<int>? firstPosition,
    Expression<int>? savedAt,
    Expression<bool>? hasNext,
  }) {
    return RawValuesInsertable({
      if (firstPosition != null) 'first_position': firstPosition,
      if (savedAt != null) 'saved_at': savedAt,
      if (hasNext != null) 'has_next': hasNext,
    });
  }

  PokedexPagesCompanion copyWith({
    Value<int>? firstPosition,
    Value<DateTime>? savedAt,
    Value<bool>? hasNext,
  }) {
    return PokedexPagesCompanion(
      firstPosition: firstPosition ?? this.firstPosition,
      savedAt: savedAt ?? this.savedAt,
      hasNext: hasNext ?? this.hasNext,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (firstPosition.present) {
      map['first_position'] = Variable<int>(firstPosition.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(
        $PokedexPagesTable.$convertersavedAt.toSql(savedAt.value),
      );
    }
    if (hasNext.present) {
      map['has_next'] = Variable<bool>(hasNext.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PokedexPagesCompanion(')
          ..write('firstPosition: $firstPosition, ')
          ..write('savedAt: $savedAt, ')
          ..write('hasNext: $hasNext')
          ..write(')'))
        .toString();
  }
}

class $PokedexTotalTable extends PokedexTotal
    with TableInfo<$PokedexTotalTable, SavedTotal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PokedexTotalTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalCountMeta = const VerificationMeta(
    'totalCount',
  );
  @override
  late final GeneratedColumn<int> totalCount = GeneratedColumn<int>(
    'total_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, totalCount];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pokedex_total';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedTotal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('total_count')) {
      context.handle(
        _totalCountMeta,
        totalCount.isAcceptableOrUnknown(data['total_count']!, _totalCountMeta),
      );
    } else if (isInserting) {
      context.missing(_totalCountMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedTotal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedTotal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      totalCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_count'],
      )!,
    );
  }

  @override
  $PokedexTotalTable createAlias(String alias) {
    return $PokedexTotalTable(attachedDatabase, alias);
  }
}

class SavedTotal extends DataClass implements Insertable<SavedTotal> {
  /// The key of the only row, which is always 0.
  final int id;

  /// The total that the last page written brought.
  final int totalCount;
  const SavedTotal({required this.id, required this.totalCount});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['total_count'] = Variable<int>(totalCount);
    return map;
  }

  PokedexTotalCompanion toCompanion(bool nullToAbsent) {
    return PokedexTotalCompanion(id: Value(id), totalCount: Value(totalCount));
  }

  factory SavedTotal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedTotal(
      id: serializer.fromJson<int>(json['id']),
      totalCount: serializer.fromJson<int>(json['totalCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'totalCount': serializer.toJson<int>(totalCount),
    };
  }

  SavedTotal copyWith({int? id, int? totalCount}) =>
      SavedTotal(id: id ?? this.id, totalCount: totalCount ?? this.totalCount);
  SavedTotal copyWithCompanion(PokedexTotalCompanion data) {
    return SavedTotal(
      id: data.id.present ? data.id.value : this.id,
      totalCount: data.totalCount.present
          ? data.totalCount.value
          : this.totalCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedTotal(')
          ..write('id: $id, ')
          ..write('totalCount: $totalCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, totalCount);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedTotal &&
          other.id == this.id &&
          other.totalCount == this.totalCount);
}

class PokedexTotalCompanion extends UpdateCompanion<SavedTotal> {
  final Value<int> id;
  final Value<int> totalCount;
  const PokedexTotalCompanion({
    this.id = const Value.absent(),
    this.totalCount = const Value.absent(),
  });
  PokedexTotalCompanion.insert({
    this.id = const Value.absent(),
    required int totalCount,
  }) : totalCount = Value(totalCount);
  static Insertable<SavedTotal> custom({
    Expression<int>? id,
    Expression<int>? totalCount,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (totalCount != null) 'total_count': totalCount,
    });
  }

  PokedexTotalCompanion copyWith({Value<int>? id, Value<int>? totalCount}) {
    return PokedexTotalCompanion(
      id: id ?? this.id,
      totalCount: totalCount ?? this.totalCount,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (totalCount.present) {
      map['total_count'] = Variable<int>(totalCount.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PokedexTotalCompanion(')
          ..write('id: $id, ')
          ..write('totalCount: $totalCount')
          ..write(')'))
        .toString();
  }
}

class $PokedexEntriesTable extends PokedexEntries
    with TableInfo<$PokedexEntriesTable, SavedEntry> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PokedexEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pokemonIdMeta = const VerificationMeta(
    'pokemonId',
  );
  @override
  late final GeneratedColumn<int> pokemonId = GeneratedColumn<int>(
    'pokemon_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [position, pokemonId, name];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pokedex_entries';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedEntry> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    }
    if (data.containsKey('pokemon_id')) {
      context.handle(
        _pokemonIdMeta,
        pokemonId.isAcceptableOrUnknown(data['pokemon_id']!, _pokemonIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pokemonIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {position};
  @override
  SavedEntry map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedEntry(
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      pokemonId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pokemon_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
    );
  }

  @override
  $PokedexEntriesTable createAlias(String alias) {
    return $PokedexEntriesTable(attachedDatabase, alias);
  }
}

class SavedEntry extends DataClass implements Insertable<SavedEntry> {
  /// The position in the listing of PokéAPI, from 0.
  final int position;

  /// The id of the Pokémon, which is not its position.
  final int pokemonId;

  /// The name as PokéAPI gives it.
  final String name;
  const SavedEntry({
    required this.position,
    required this.pokemonId,
    required this.name,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['position'] = Variable<int>(position);
    map['pokemon_id'] = Variable<int>(pokemonId);
    map['name'] = Variable<String>(name);
    return map;
  }

  PokedexEntriesCompanion toCompanion(bool nullToAbsent) {
    return PokedexEntriesCompanion(
      position: Value(position),
      pokemonId: Value(pokemonId),
      name: Value(name),
    );
  }

  factory SavedEntry.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedEntry(
      position: serializer.fromJson<int>(json['position']),
      pokemonId: serializer.fromJson<int>(json['pokemonId']),
      name: serializer.fromJson<String>(json['name']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'position': serializer.toJson<int>(position),
      'pokemonId': serializer.toJson<int>(pokemonId),
      'name': serializer.toJson<String>(name),
    };
  }

  SavedEntry copyWith({int? position, int? pokemonId, String? name}) =>
      SavedEntry(
        position: position ?? this.position,
        pokemonId: pokemonId ?? this.pokemonId,
        name: name ?? this.name,
      );
  SavedEntry copyWithCompanion(PokedexEntriesCompanion data) {
    return SavedEntry(
      position: data.position.present ? data.position.value : this.position,
      pokemonId: data.pokemonId.present ? data.pokemonId.value : this.pokemonId,
      name: data.name.present ? data.name.value : this.name,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedEntry(')
          ..write('position: $position, ')
          ..write('pokemonId: $pokemonId, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(position, pokemonId, name);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedEntry &&
          other.position == this.position &&
          other.pokemonId == this.pokemonId &&
          other.name == this.name);
}

class PokedexEntriesCompanion extends UpdateCompanion<SavedEntry> {
  final Value<int> position;
  final Value<int> pokemonId;
  final Value<String> name;
  const PokedexEntriesCompanion({
    this.position = const Value.absent(),
    this.pokemonId = const Value.absent(),
    this.name = const Value.absent(),
  });
  PokedexEntriesCompanion.insert({
    this.position = const Value.absent(),
    required int pokemonId,
    required String name,
  }) : pokemonId = Value(pokemonId),
       name = Value(name);
  static Insertable<SavedEntry> custom({
    Expression<int>? position,
    Expression<int>? pokemonId,
    Expression<String>? name,
  }) {
    return RawValuesInsertable({
      if (position != null) 'position': position,
      if (pokemonId != null) 'pokemon_id': pokemonId,
      if (name != null) 'name': name,
    });
  }

  PokedexEntriesCompanion copyWith({
    Value<int>? position,
    Value<int>? pokemonId,
    Value<String>? name,
  }) {
    return PokedexEntriesCompanion(
      position: position ?? this.position,
      pokemonId: pokemonId ?? this.pokemonId,
      name: name ?? this.name,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (pokemonId.present) {
      map['pokemon_id'] = Variable<int>(pokemonId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PokedexEntriesCompanion(')
          ..write('position: $position, ')
          ..write('pokemonId: $pokemonId, ')
          ..write('name: $name')
          ..write(')'))
        .toString();
  }
}

class $PokemonDetailsTable extends PokemonDetails
    with TableInfo<$PokemonDetailsTable, SavedDetail> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PokemonDetailsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _artworkUrlMeta = const VerificationMeta(
    'artworkUrl',
  );
  @override
  late final GeneratedColumn<String> artworkUrl = GeneratedColumn<String>(
    'artwork_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PokemonType, String> primaryType =
      GeneratedColumn<String>(
        'primary_type',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PokemonType>($PokemonDetailsTable.$converterprimaryType);
  @override
  late final GeneratedColumnWithTypeConverter<PokemonType?, String>
  secondaryType = GeneratedColumn<String>(
    'secondary_type',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<PokemonType?>($PokemonDetailsTable.$convertersecondaryTypen);
  static const VerificationMeta _heightMetersMeta = const VerificationMeta(
    'heightMeters',
  );
  @override
  late final GeneratedColumn<double> heightMeters = GeneratedColumn<double>(
    'height_meters',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weightKilogramsMeta = const VerificationMeta(
    'weightKilograms',
  );
  @override
  late final GeneratedColumn<double> weightKilograms = GeneratedColumn<double>(
    'weight_kilograms',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _abilitiesMeta = const VerificationMeta(
    'abilities',
  );
  @override
  late final GeneratedColumn<String> abilities = GeneratedColumn<String>(
    'abilities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hiddenAbilitiesMeta = const VerificationMeta(
    'hiddenAbilities',
  );
  @override
  late final GeneratedColumn<String> hiddenAbilities = GeneratedColumn<String>(
    'hidden_abilities',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _hpMeta = const VerificationMeta('hp');
  @override
  late final GeneratedColumn<int> hp = GeneratedColumn<int>(
    'hp',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attackMeta = const VerificationMeta('attack');
  @override
  late final GeneratedColumn<int> attack = GeneratedColumn<int>(
    'attack',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _defenseMeta = const VerificationMeta(
    'defense',
  );
  @override
  late final GeneratedColumn<int> defense = GeneratedColumn<int>(
    'defense',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _specialAttackMeta = const VerificationMeta(
    'specialAttack',
  );
  @override
  late final GeneratedColumn<int> specialAttack = GeneratedColumn<int>(
    'special_attack',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _specialDefenseMeta = const VerificationMeta(
    'specialDefense',
  );
  @override
  late final GeneratedColumn<int> specialDefense = GeneratedColumn<int>(
    'special_defense',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedMeta = const VerificationMeta('speed');
  @override
  late final GeneratedColumn<int> speed = GeneratedColumn<int>(
    'speed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> savedAt =
      GeneratedColumn<int>(
        'saved_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($PokemonDetailsTable.$convertersavedAt);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    artworkUrl,
    primaryType,
    secondaryType,
    heightMeters,
    weightKilograms,
    abilities,
    hiddenAbilities,
    hp,
    attack,
    defense,
    specialAttack,
    specialDefense,
    speed,
    savedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pokemon_details';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedDetail> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('artwork_url')) {
      context.handle(
        _artworkUrlMeta,
        artworkUrl.isAcceptableOrUnknown(data['artwork_url']!, _artworkUrlMeta),
      );
    }
    if (data.containsKey('height_meters')) {
      context.handle(
        _heightMetersMeta,
        heightMeters.isAcceptableOrUnknown(
          data['height_meters']!,
          _heightMetersMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_heightMetersMeta);
    }
    if (data.containsKey('weight_kilograms')) {
      context.handle(
        _weightKilogramsMeta,
        weightKilograms.isAcceptableOrUnknown(
          data['weight_kilograms']!,
          _weightKilogramsMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_weightKilogramsMeta);
    }
    if (data.containsKey('abilities')) {
      context.handle(
        _abilitiesMeta,
        abilities.isAcceptableOrUnknown(data['abilities']!, _abilitiesMeta),
      );
    } else if (isInserting) {
      context.missing(_abilitiesMeta);
    }
    if (data.containsKey('hidden_abilities')) {
      context.handle(
        _hiddenAbilitiesMeta,
        hiddenAbilities.isAcceptableOrUnknown(
          data['hidden_abilities']!,
          _hiddenAbilitiesMeta,
        ),
      );
    }
    if (data.containsKey('hp')) {
      context.handle(_hpMeta, hp.isAcceptableOrUnknown(data['hp']!, _hpMeta));
    } else if (isInserting) {
      context.missing(_hpMeta);
    }
    if (data.containsKey('attack')) {
      context.handle(
        _attackMeta,
        attack.isAcceptableOrUnknown(data['attack']!, _attackMeta),
      );
    } else if (isInserting) {
      context.missing(_attackMeta);
    }
    if (data.containsKey('defense')) {
      context.handle(
        _defenseMeta,
        defense.isAcceptableOrUnknown(data['defense']!, _defenseMeta),
      );
    } else if (isInserting) {
      context.missing(_defenseMeta);
    }
    if (data.containsKey('special_attack')) {
      context.handle(
        _specialAttackMeta,
        specialAttack.isAcceptableOrUnknown(
          data['special_attack']!,
          _specialAttackMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_specialAttackMeta);
    }
    if (data.containsKey('special_defense')) {
      context.handle(
        _specialDefenseMeta,
        specialDefense.isAcceptableOrUnknown(
          data['special_defense']!,
          _specialDefenseMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_specialDefenseMeta);
    }
    if (data.containsKey('speed')) {
      context.handle(
        _speedMeta,
        speed.isAcceptableOrUnknown(data['speed']!, _speedMeta),
      );
    } else if (isInserting) {
      context.missing(_speedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SavedDetail map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedDetail(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      artworkUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}artwork_url'],
      ),
      primaryType: $PokemonDetailsTable.$converterprimaryType.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}primary_type'],
        )!,
      ),
      secondaryType: $PokemonDetailsTable.$convertersecondaryTypen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}secondary_type'],
        ),
      ),
      heightMeters: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}height_meters'],
      )!,
      weightKilograms: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}weight_kilograms'],
      )!,
      abilities: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}abilities'],
      )!,
      hiddenAbilities: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}hidden_abilities'],
      )!,
      hp: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hp'],
      )!,
      attack: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attack'],
      )!,
      defense: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}defense'],
      )!,
      specialAttack: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}special_attack'],
      )!,
      specialDefense: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}special_defense'],
      )!,
      speed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}speed'],
      )!,
      savedAt: $PokemonDetailsTable.$convertersavedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}saved_at'],
        )!,
      ),
    );
  }

  @override
  $PokemonDetailsTable createAlias(String alias) {
    return $PokemonDetailsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PokemonType, String, String> $converterprimaryType =
      const EnumNameConverter<PokemonType>(PokemonType.values);
  static JsonTypeConverter2<PokemonType, String, String>
  $convertersecondaryType = const EnumNameConverter<PokemonType>(
    PokemonType.values,
  );
  static JsonTypeConverter2<PokemonType?, String?, String?>
  $convertersecondaryTypen = JsonTypeConverter2.asNullable(
    $convertersecondaryType,
  );
  static TypeConverter<DateTime, int> $convertersavedAt =
      const EpochMilliseconds();
}

class SavedDetail extends DataClass implements Insertable<SavedDetail> {
  /// The id of the Pokémon.
  final int id;

  /// The name as PokéAPI gives it.
  final String name;

  /// The address of the official artwork, when PokéAPI has one.
  final String? artworkUrl;

  /// The first type, which is also the mark of an opened row of the listing.
  final PokemonType primaryType;

  /// The second type, when the Pokémon has two.
  final PokemonType? secondaryType;

  /// The height in meters.
  final double heightMeters;

  /// The weight in kilograms.
  final double weightKilograms;

  /// The names of the abilities, as a JSON list.
  final String abilities;

  /// The names of the abilities that are hidden, as a JSON list (AC-D8).
  ///
  /// The version 1 of the schema did not keep them: its details migrate with
  /// the list empty, and stale.
  final String hiddenAbilities;

  /// The base stat `hp`.
  final int hp;

  /// The base stat `attack`.
  final int attack;

  /// The base stat `defense`.
  final int defense;

  /// The base stat `special-attack`.
  final int specialAttack;

  /// The base stat `special-defense`.
  final int specialDefense;

  /// The base stat `speed`.
  final int speed;

  /// When the detail was saved, which decides whether it is fresh or stale.
  final DateTime savedAt;
  const SavedDetail({
    required this.id,
    required this.name,
    this.artworkUrl,
    required this.primaryType,
    this.secondaryType,
    required this.heightMeters,
    required this.weightKilograms,
    required this.abilities,
    required this.hiddenAbilities,
    required this.hp,
    required this.attack,
    required this.defense,
    required this.specialAttack,
    required this.specialDefense,
    required this.speed,
    required this.savedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || artworkUrl != null) {
      map['artwork_url'] = Variable<String>(artworkUrl);
    }
    {
      map['primary_type'] = Variable<String>(
        $PokemonDetailsTable.$converterprimaryType.toSql(primaryType),
      );
    }
    if (!nullToAbsent || secondaryType != null) {
      map['secondary_type'] = Variable<String>(
        $PokemonDetailsTable.$convertersecondaryTypen.toSql(secondaryType),
      );
    }
    map['height_meters'] = Variable<double>(heightMeters);
    map['weight_kilograms'] = Variable<double>(weightKilograms);
    map['abilities'] = Variable<String>(abilities);
    map['hidden_abilities'] = Variable<String>(hiddenAbilities);
    map['hp'] = Variable<int>(hp);
    map['attack'] = Variable<int>(attack);
    map['defense'] = Variable<int>(defense);
    map['special_attack'] = Variable<int>(specialAttack);
    map['special_defense'] = Variable<int>(specialDefense);
    map['speed'] = Variable<int>(speed);
    {
      map['saved_at'] = Variable<int>(
        $PokemonDetailsTable.$convertersavedAt.toSql(savedAt),
      );
    }
    return map;
  }

  PokemonDetailsCompanion toCompanion(bool nullToAbsent) {
    return PokemonDetailsCompanion(
      id: Value(id),
      name: Value(name),
      artworkUrl: artworkUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(artworkUrl),
      primaryType: Value(primaryType),
      secondaryType: secondaryType == null && nullToAbsent
          ? const Value.absent()
          : Value(secondaryType),
      heightMeters: Value(heightMeters),
      weightKilograms: Value(weightKilograms),
      abilities: Value(abilities),
      hiddenAbilities: Value(hiddenAbilities),
      hp: Value(hp),
      attack: Value(attack),
      defense: Value(defense),
      specialAttack: Value(specialAttack),
      specialDefense: Value(specialDefense),
      speed: Value(speed),
      savedAt: Value(savedAt),
    );
  }

  factory SavedDetail.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedDetail(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      artworkUrl: serializer.fromJson<String?>(json['artworkUrl']),
      primaryType: $PokemonDetailsTable.$converterprimaryType.fromJson(
        serializer.fromJson<String>(json['primaryType']),
      ),
      secondaryType: $PokemonDetailsTable.$convertersecondaryTypen.fromJson(
        serializer.fromJson<String?>(json['secondaryType']),
      ),
      heightMeters: serializer.fromJson<double>(json['heightMeters']),
      weightKilograms: serializer.fromJson<double>(json['weightKilograms']),
      abilities: serializer.fromJson<String>(json['abilities']),
      hiddenAbilities: serializer.fromJson<String>(json['hiddenAbilities']),
      hp: serializer.fromJson<int>(json['hp']),
      attack: serializer.fromJson<int>(json['attack']),
      defense: serializer.fromJson<int>(json['defense']),
      specialAttack: serializer.fromJson<int>(json['specialAttack']),
      specialDefense: serializer.fromJson<int>(json['specialDefense']),
      speed: serializer.fromJson<int>(json['speed']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'artworkUrl': serializer.toJson<String?>(artworkUrl),
      'primaryType': serializer.toJson<String>(
        $PokemonDetailsTable.$converterprimaryType.toJson(primaryType),
      ),
      'secondaryType': serializer.toJson<String?>(
        $PokemonDetailsTable.$convertersecondaryTypen.toJson(secondaryType),
      ),
      'heightMeters': serializer.toJson<double>(heightMeters),
      'weightKilograms': serializer.toJson<double>(weightKilograms),
      'abilities': serializer.toJson<String>(abilities),
      'hiddenAbilities': serializer.toJson<String>(hiddenAbilities),
      'hp': serializer.toJson<int>(hp),
      'attack': serializer.toJson<int>(attack),
      'defense': serializer.toJson<int>(defense),
      'specialAttack': serializer.toJson<int>(specialAttack),
      'specialDefense': serializer.toJson<int>(specialDefense),
      'speed': serializer.toJson<int>(speed),
      'savedAt': serializer.toJson<DateTime>(savedAt),
    };
  }

  SavedDetail copyWith({
    int? id,
    String? name,
    Value<String?> artworkUrl = const Value.absent(),
    PokemonType? primaryType,
    Value<PokemonType?> secondaryType = const Value.absent(),
    double? heightMeters,
    double? weightKilograms,
    String? abilities,
    String? hiddenAbilities,
    int? hp,
    int? attack,
    int? defense,
    int? specialAttack,
    int? specialDefense,
    int? speed,
    DateTime? savedAt,
  }) => SavedDetail(
    id: id ?? this.id,
    name: name ?? this.name,
    artworkUrl: artworkUrl.present ? artworkUrl.value : this.artworkUrl,
    primaryType: primaryType ?? this.primaryType,
    secondaryType: secondaryType.present
        ? secondaryType.value
        : this.secondaryType,
    heightMeters: heightMeters ?? this.heightMeters,
    weightKilograms: weightKilograms ?? this.weightKilograms,
    abilities: abilities ?? this.abilities,
    hiddenAbilities: hiddenAbilities ?? this.hiddenAbilities,
    hp: hp ?? this.hp,
    attack: attack ?? this.attack,
    defense: defense ?? this.defense,
    specialAttack: specialAttack ?? this.specialAttack,
    specialDefense: specialDefense ?? this.specialDefense,
    speed: speed ?? this.speed,
    savedAt: savedAt ?? this.savedAt,
  );
  SavedDetail copyWithCompanion(PokemonDetailsCompanion data) {
    return SavedDetail(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      artworkUrl: data.artworkUrl.present
          ? data.artworkUrl.value
          : this.artworkUrl,
      primaryType: data.primaryType.present
          ? data.primaryType.value
          : this.primaryType,
      secondaryType: data.secondaryType.present
          ? data.secondaryType.value
          : this.secondaryType,
      heightMeters: data.heightMeters.present
          ? data.heightMeters.value
          : this.heightMeters,
      weightKilograms: data.weightKilograms.present
          ? data.weightKilograms.value
          : this.weightKilograms,
      abilities: data.abilities.present ? data.abilities.value : this.abilities,
      hiddenAbilities: data.hiddenAbilities.present
          ? data.hiddenAbilities.value
          : this.hiddenAbilities,
      hp: data.hp.present ? data.hp.value : this.hp,
      attack: data.attack.present ? data.attack.value : this.attack,
      defense: data.defense.present ? data.defense.value : this.defense,
      specialAttack: data.specialAttack.present
          ? data.specialAttack.value
          : this.specialAttack,
      specialDefense: data.specialDefense.present
          ? data.specialDefense.value
          : this.specialDefense,
      speed: data.speed.present ? data.speed.value : this.speed,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedDetail(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('primaryType: $primaryType, ')
          ..write('secondaryType: $secondaryType, ')
          ..write('heightMeters: $heightMeters, ')
          ..write('weightKilograms: $weightKilograms, ')
          ..write('abilities: $abilities, ')
          ..write('hiddenAbilities: $hiddenAbilities, ')
          ..write('hp: $hp, ')
          ..write('attack: $attack, ')
          ..write('defense: $defense, ')
          ..write('specialAttack: $specialAttack, ')
          ..write('specialDefense: $specialDefense, ')
          ..write('speed: $speed, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    artworkUrl,
    primaryType,
    secondaryType,
    heightMeters,
    weightKilograms,
    abilities,
    hiddenAbilities,
    hp,
    attack,
    defense,
    specialAttack,
    specialDefense,
    speed,
    savedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedDetail &&
          other.id == this.id &&
          other.name == this.name &&
          other.artworkUrl == this.artworkUrl &&
          other.primaryType == this.primaryType &&
          other.secondaryType == this.secondaryType &&
          other.heightMeters == this.heightMeters &&
          other.weightKilograms == this.weightKilograms &&
          other.abilities == this.abilities &&
          other.hiddenAbilities == this.hiddenAbilities &&
          other.hp == this.hp &&
          other.attack == this.attack &&
          other.defense == this.defense &&
          other.specialAttack == this.specialAttack &&
          other.specialDefense == this.specialDefense &&
          other.speed == this.speed &&
          other.savedAt == this.savedAt);
}

class PokemonDetailsCompanion extends UpdateCompanion<SavedDetail> {
  final Value<int> id;
  final Value<String> name;
  final Value<String?> artworkUrl;
  final Value<PokemonType> primaryType;
  final Value<PokemonType?> secondaryType;
  final Value<double> heightMeters;
  final Value<double> weightKilograms;
  final Value<String> abilities;
  final Value<String> hiddenAbilities;
  final Value<int> hp;
  final Value<int> attack;
  final Value<int> defense;
  final Value<int> specialAttack;
  final Value<int> specialDefense;
  final Value<int> speed;
  final Value<DateTime> savedAt;
  const PokemonDetailsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.artworkUrl = const Value.absent(),
    this.primaryType = const Value.absent(),
    this.secondaryType = const Value.absent(),
    this.heightMeters = const Value.absent(),
    this.weightKilograms = const Value.absent(),
    this.abilities = const Value.absent(),
    this.hiddenAbilities = const Value.absent(),
    this.hp = const Value.absent(),
    this.attack = const Value.absent(),
    this.defense = const Value.absent(),
    this.specialAttack = const Value.absent(),
    this.specialDefense = const Value.absent(),
    this.speed = const Value.absent(),
    this.savedAt = const Value.absent(),
  });
  PokemonDetailsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.artworkUrl = const Value.absent(),
    required PokemonType primaryType,
    this.secondaryType = const Value.absent(),
    required double heightMeters,
    required double weightKilograms,
    required String abilities,
    this.hiddenAbilities = const Value.absent(),
    required int hp,
    required int attack,
    required int defense,
    required int specialAttack,
    required int specialDefense,
    required int speed,
    required DateTime savedAt,
  }) : name = Value(name),
       primaryType = Value(primaryType),
       heightMeters = Value(heightMeters),
       weightKilograms = Value(weightKilograms),
       abilities = Value(abilities),
       hp = Value(hp),
       attack = Value(attack),
       defense = Value(defense),
       specialAttack = Value(specialAttack),
       specialDefense = Value(specialDefense),
       speed = Value(speed),
       savedAt = Value(savedAt);
  static Insertable<SavedDetail> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? artworkUrl,
    Expression<String>? primaryType,
    Expression<String>? secondaryType,
    Expression<double>? heightMeters,
    Expression<double>? weightKilograms,
    Expression<String>? abilities,
    Expression<String>? hiddenAbilities,
    Expression<int>? hp,
    Expression<int>? attack,
    Expression<int>? defense,
    Expression<int>? specialAttack,
    Expression<int>? specialDefense,
    Expression<int>? speed,
    Expression<int>? savedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (artworkUrl != null) 'artwork_url': artworkUrl,
      if (primaryType != null) 'primary_type': primaryType,
      if (secondaryType != null) 'secondary_type': secondaryType,
      if (heightMeters != null) 'height_meters': heightMeters,
      if (weightKilograms != null) 'weight_kilograms': weightKilograms,
      if (abilities != null) 'abilities': abilities,
      if (hiddenAbilities != null) 'hidden_abilities': hiddenAbilities,
      if (hp != null) 'hp': hp,
      if (attack != null) 'attack': attack,
      if (defense != null) 'defense': defense,
      if (specialAttack != null) 'special_attack': specialAttack,
      if (specialDefense != null) 'special_defense': specialDefense,
      if (speed != null) 'speed': speed,
      if (savedAt != null) 'saved_at': savedAt,
    });
  }

  PokemonDetailsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String?>? artworkUrl,
    Value<PokemonType>? primaryType,
    Value<PokemonType?>? secondaryType,
    Value<double>? heightMeters,
    Value<double>? weightKilograms,
    Value<String>? abilities,
    Value<String>? hiddenAbilities,
    Value<int>? hp,
    Value<int>? attack,
    Value<int>? defense,
    Value<int>? specialAttack,
    Value<int>? specialDefense,
    Value<int>? speed,
    Value<DateTime>? savedAt,
  }) {
    return PokemonDetailsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      artworkUrl: artworkUrl ?? this.artworkUrl,
      primaryType: primaryType ?? this.primaryType,
      secondaryType: secondaryType ?? this.secondaryType,
      heightMeters: heightMeters ?? this.heightMeters,
      weightKilograms: weightKilograms ?? this.weightKilograms,
      abilities: abilities ?? this.abilities,
      hiddenAbilities: hiddenAbilities ?? this.hiddenAbilities,
      hp: hp ?? this.hp,
      attack: attack ?? this.attack,
      defense: defense ?? this.defense,
      specialAttack: specialAttack ?? this.specialAttack,
      specialDefense: specialDefense ?? this.specialDefense,
      speed: speed ?? this.speed,
      savedAt: savedAt ?? this.savedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (artworkUrl.present) {
      map['artwork_url'] = Variable<String>(artworkUrl.value);
    }
    if (primaryType.present) {
      map['primary_type'] = Variable<String>(
        $PokemonDetailsTable.$converterprimaryType.toSql(primaryType.value),
      );
    }
    if (secondaryType.present) {
      map['secondary_type'] = Variable<String>(
        $PokemonDetailsTable.$convertersecondaryTypen.toSql(
          secondaryType.value,
        ),
      );
    }
    if (heightMeters.present) {
      map['height_meters'] = Variable<double>(heightMeters.value);
    }
    if (weightKilograms.present) {
      map['weight_kilograms'] = Variable<double>(weightKilograms.value);
    }
    if (abilities.present) {
      map['abilities'] = Variable<String>(abilities.value);
    }
    if (hiddenAbilities.present) {
      map['hidden_abilities'] = Variable<String>(hiddenAbilities.value);
    }
    if (hp.present) {
      map['hp'] = Variable<int>(hp.value);
    }
    if (attack.present) {
      map['attack'] = Variable<int>(attack.value);
    }
    if (defense.present) {
      map['defense'] = Variable<int>(defense.value);
    }
    if (specialAttack.present) {
      map['special_attack'] = Variable<int>(specialAttack.value);
    }
    if (specialDefense.present) {
      map['special_defense'] = Variable<int>(specialDefense.value);
    }
    if (speed.present) {
      map['speed'] = Variable<int>(speed.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(
        $PokemonDetailsTable.$convertersavedAt.toSql(savedAt.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PokemonDetailsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('artworkUrl: $artworkUrl, ')
          ..write('primaryType: $primaryType, ')
          ..write('secondaryType: $secondaryType, ')
          ..write('heightMeters: $heightMeters, ')
          ..write('weightKilograms: $weightKilograms, ')
          ..write('abilities: $abilities, ')
          ..write('hiddenAbilities: $hiddenAbilities, ')
          ..write('hp: $hp, ')
          ..write('attack: $attack, ')
          ..write('defense: $defense, ')
          ..write('specialAttack: $specialAttack, ')
          ..write('specialDefense: $specialDefense, ')
          ..write('speed: $speed, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }
}

class $ImagesTable extends Images with TableInfo<$ImagesTable, SavedImage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ImagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> savedAt =
      GeneratedColumn<int>(
        'saved_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImagesTable.$convertersavedAt);
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> lastUsedAt =
      GeneratedColumn<int>(
        'last_used_at',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($ImagesTable.$converterlastUsedAt);
  @override
  List<GeneratedColumn> get $columns => [url, bytes, savedAt, lastUsedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'images';
  @override
  VerificationContext validateIntegrity(
    Insertable<SavedImage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  SavedImage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SavedImage(
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
      savedAt: $ImagesTable.$convertersavedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}saved_at'],
        )!,
      ),
      lastUsedAt: $ImagesTable.$converterlastUsedAt.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}last_used_at'],
        )!,
      ),
    );
  }

  @override
  $ImagesTable createAlias(String alias) {
    return $ImagesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertersavedAt =
      const EpochMilliseconds();
  static TypeConverter<DateTime, int> $converterlastUsedAt =
      const EpochMilliseconds();
}

class SavedImage extends DataClass implements Insertable<SavedImage> {
  /// The address of the image, which names its content.
  final String url;

  /// The file.
  final Uint8List bytes;

  /// When the image was downloaded.
  final DateTime savedAt;

  /// When the image was last returned. The ones returned longest ago leave
  /// first when the store is full (AC-O12).
  final DateTime lastUsedAt;
  const SavedImage({
    required this.url,
    required this.bytes,
    required this.savedAt,
    required this.lastUsedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    map['bytes'] = Variable<Uint8List>(bytes);
    {
      map['saved_at'] = Variable<int>(
        $ImagesTable.$convertersavedAt.toSql(savedAt),
      );
    }
    {
      map['last_used_at'] = Variable<int>(
        $ImagesTable.$converterlastUsedAt.toSql(lastUsedAt),
      );
    }
    return map;
  }

  ImagesCompanion toCompanion(bool nullToAbsent) {
    return ImagesCompanion(
      url: Value(url),
      bytes: Value(bytes),
      savedAt: Value(savedAt),
      lastUsedAt: Value(lastUsedAt),
    );
  }

  factory SavedImage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SavedImage(
      url: serializer.fromJson<String>(json['url']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
      lastUsedAt: serializer.fromJson<DateTime>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'bytes': serializer.toJson<Uint8List>(bytes),
      'savedAt': serializer.toJson<DateTime>(savedAt),
      'lastUsedAt': serializer.toJson<DateTime>(lastUsedAt),
    };
  }

  SavedImage copyWith({
    String? url,
    Uint8List? bytes,
    DateTime? savedAt,
    DateTime? lastUsedAt,
  }) => SavedImage(
    url: url ?? this.url,
    bytes: bytes ?? this.bytes,
    savedAt: savedAt ?? this.savedAt,
    lastUsedAt: lastUsedAt ?? this.lastUsedAt,
  );
  SavedImage copyWithCompanion(ImagesCompanion data) {
    return SavedImage(
      url: data.url.present ? data.url.value : this.url,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
      lastUsedAt: data.lastUsedAt.present
          ? data.lastUsedAt.value
          : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SavedImage(')
          ..write('url: $url, ')
          ..write('bytes: $bytes, ')
          ..write('savedAt: $savedAt, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(url, $driftBlobEquality.hash(bytes), savedAt, lastUsedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SavedImage &&
          other.url == this.url &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.savedAt == this.savedAt &&
          other.lastUsedAt == this.lastUsedAt);
}

class ImagesCompanion extends UpdateCompanion<SavedImage> {
  final Value<String> url;
  final Value<Uint8List> bytes;
  final Value<DateTime> savedAt;
  final Value<DateTime> lastUsedAt;
  final Value<int> rowid;
  const ImagesCompanion({
    this.url = const Value.absent(),
    this.bytes = const Value.absent(),
    this.savedAt = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ImagesCompanion.insert({
    required String url,
    required Uint8List bytes,
    required DateTime savedAt,
    required DateTime lastUsedAt,
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       bytes = Value(bytes),
       savedAt = Value(savedAt),
       lastUsedAt = Value(lastUsedAt);
  static Insertable<SavedImage> custom({
    Expression<String>? url,
    Expression<Uint8List>? bytes,
    Expression<int>? savedAt,
    Expression<int>? lastUsedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (bytes != null) 'bytes': bytes,
      if (savedAt != null) 'saved_at': savedAt,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ImagesCompanion copyWith({
    Value<String>? url,
    Value<Uint8List>? bytes,
    Value<DateTime>? savedAt,
    Value<DateTime>? lastUsedAt,
    Value<int>? rowid,
  }) {
    return ImagesCompanion(
      url: url ?? this.url,
      bytes: bytes ?? this.bytes,
      savedAt: savedAt ?? this.savedAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<int>(
        $ImagesTable.$convertersavedAt.toSql(savedAt.value),
      );
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<int>(
        $ImagesTable.$converterlastUsedAt.toSql(lastUsedAt.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ImagesCompanion(')
          ..write('url: $url, ')
          ..write('bytes: $bytes, ')
          ..write('savedAt: $savedAt, ')
          ..write('lastUsedAt: $lastUsedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MissingImagesTable extends MissingImages
    with TableInfo<$MissingImagesTable, MissingImage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MissingImagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _urlMeta = const VerificationMeta('url');
  @override
  late final GeneratedColumn<String> url = GeneratedColumn<String>(
    'url',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<DateTime, int> missingSince =
      GeneratedColumn<int>(
        'missing_since',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: true,
      ).withConverter<DateTime>($MissingImagesTable.$convertermissingSince);
  @override
  List<GeneratedColumn> get $columns => [url, missingSince];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'missing_images';
  @override
  VerificationContext validateIntegrity(
    Insertable<MissingImage> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('url')) {
      context.handle(
        _urlMeta,
        url.isAcceptableOrUnknown(data['url']!, _urlMeta),
      );
    } else if (isInserting) {
      context.missing(_urlMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {url};
  @override
  MissingImage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MissingImage(
      url: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}url'],
      )!,
      missingSince: $MissingImagesTable.$convertermissingSince.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.int,
          data['${effectivePrefix}missing_since'],
        )!,
      ),
    );
  }

  @override
  $MissingImagesTable createAlias(String alias) {
    return $MissingImagesTable(attachedDatabase, alias);
  }

  static TypeConverter<DateTime, int> $convertermissingSince =
      const EpochMilliseconds();
}

class MissingImage extends DataClass implements Insertable<MissingImage> {
  /// The address where there is no image.
  final String url;

  /// When the server last said so. It is asked again 24 hours later.
  final DateTime missingSince;
  const MissingImage({required this.url, required this.missingSince});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['url'] = Variable<String>(url);
    {
      map['missing_since'] = Variable<int>(
        $MissingImagesTable.$convertermissingSince.toSql(missingSince),
      );
    }
    return map;
  }

  MissingImagesCompanion toCompanion(bool nullToAbsent) {
    return MissingImagesCompanion(
      url: Value(url),
      missingSince: Value(missingSince),
    );
  }

  factory MissingImage.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MissingImage(
      url: serializer.fromJson<String>(json['url']),
      missingSince: serializer.fromJson<DateTime>(json['missingSince']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'url': serializer.toJson<String>(url),
      'missingSince': serializer.toJson<DateTime>(missingSince),
    };
  }

  MissingImage copyWith({String? url, DateTime? missingSince}) => MissingImage(
    url: url ?? this.url,
    missingSince: missingSince ?? this.missingSince,
  );
  MissingImage copyWithCompanion(MissingImagesCompanion data) {
    return MissingImage(
      url: data.url.present ? data.url.value : this.url,
      missingSince: data.missingSince.present
          ? data.missingSince.value
          : this.missingSince,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MissingImage(')
          ..write('url: $url, ')
          ..write('missingSince: $missingSince')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(url, missingSince);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MissingImage &&
          other.url == this.url &&
          other.missingSince == this.missingSince);
}

class MissingImagesCompanion extends UpdateCompanion<MissingImage> {
  final Value<String> url;
  final Value<DateTime> missingSince;
  final Value<int> rowid;
  const MissingImagesCompanion({
    this.url = const Value.absent(),
    this.missingSince = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MissingImagesCompanion.insert({
    required String url,
    required DateTime missingSince,
    this.rowid = const Value.absent(),
  }) : url = Value(url),
       missingSince = Value(missingSince);
  static Insertable<MissingImage> custom({
    Expression<String>? url,
    Expression<int>? missingSince,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (url != null) 'url': url,
      if (missingSince != null) 'missing_since': missingSince,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MissingImagesCompanion copyWith({
    Value<String>? url,
    Value<DateTime>? missingSince,
    Value<int>? rowid,
  }) {
    return MissingImagesCompanion(
      url: url ?? this.url,
      missingSince: missingSince ?? this.missingSince,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (url.present) {
      map['url'] = Variable<String>(url.value);
    }
    if (missingSince.present) {
      map['missing_since'] = Variable<int>(
        $MissingImagesTable.$convertermissingSince.toSql(missingSince.value),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MissingImagesCompanion(')
          ..write('url: $url, ')
          ..write('missingSince: $missingSince, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$PokedexDatabase extends GeneratedDatabase {
  _$PokedexDatabase(QueryExecutor e) : super(e);
  $PokedexDatabaseManager get managers => $PokedexDatabaseManager(this);
  late final $PokedexPagesTable pokedexPages = $PokedexPagesTable(this);
  late final $PokedexTotalTable pokedexTotal = $PokedexTotalTable(this);
  late final $PokedexEntriesTable pokedexEntries = $PokedexEntriesTable(this);
  late final $PokemonDetailsTable pokemonDetails = $PokemonDetailsTable(this);
  late final $ImagesTable images = $ImagesTable(this);
  late final $MissingImagesTable missingImages = $MissingImagesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    pokedexPages,
    pokedexTotal,
    pokedexEntries,
    pokemonDetails,
    images,
    missingImages,
  ];
}

typedef $$PokedexPagesTableCreateCompanionBuilder =
    PokedexPagesCompanion Function({
      Value<int> firstPosition,
      required DateTime savedAt,
      required bool hasNext,
    });
typedef $$PokedexPagesTableUpdateCompanionBuilder =
    PokedexPagesCompanion Function({
      Value<int> firstPosition,
      Value<DateTime> savedAt,
      Value<bool> hasNext,
    });

class $$PokedexPagesTableFilterComposer
    extends Composer<_$PokedexDatabase, $PokedexPagesTable> {
  $$PokedexPagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get firstPosition => $composableBuilder(
    column: $table.firstPosition,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get savedAt =>
      $composableBuilder(
        column: $table.savedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get hasNext => $composableBuilder(
    column: $table.hasNext,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PokedexPagesTableOrderingComposer
    extends Composer<_$PokedexDatabase, $PokedexPagesTable> {
  $$PokedexPagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get firstPosition => $composableBuilder(
    column: $table.firstPosition,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasNext => $composableBuilder(
    column: $table.hasNext,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PokedexPagesTableAnnotationComposer
    extends Composer<_$PokedexDatabase, $PokedexPagesTable> {
  $$PokedexPagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get firstPosition => $composableBuilder(
    column: $table.firstPosition,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<DateTime, int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  GeneratedColumn<bool> get hasNext =>
      $composableBuilder(column: $table.hasNext, builder: (column) => column);
}

class $$PokedexPagesTableTableManager
    extends
        RootTableManager<
          _$PokedexDatabase,
          $PokedexPagesTable,
          SavedPage,
          $$PokedexPagesTableFilterComposer,
          $$PokedexPagesTableOrderingComposer,
          $$PokedexPagesTableAnnotationComposer,
          $$PokedexPagesTableCreateCompanionBuilder,
          $$PokedexPagesTableUpdateCompanionBuilder,
          (
            SavedPage,
            BaseReferences<_$PokedexDatabase, $PokedexPagesTable, SavedPage>,
          ),
          SavedPage,
          PrefetchHooks Function()
        > {
  $$PokedexPagesTableTableManager(
    _$PokedexDatabase db,
    $PokedexPagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PokedexPagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PokedexPagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PokedexPagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> firstPosition = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
                Value<bool> hasNext = const Value.absent(),
              }) => PokedexPagesCompanion(
                firstPosition: firstPosition,
                savedAt: savedAt,
                hasNext: hasNext,
              ),
          createCompanionCallback:
              ({
                Value<int> firstPosition = const Value.absent(),
                required DateTime savedAt,
                required bool hasNext,
              }) => PokedexPagesCompanion.insert(
                firstPosition: firstPosition,
                savedAt: savedAt,
                hasNext: hasNext,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PokedexPagesTable, SavedPage>(table),
                  BaseReferences<
                    _$PokedexDatabase,
                    $PokedexPagesTable,
                    SavedPage
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PokedexPagesTableProcessedTableManager =
    ProcessedTableManager<
      _$PokedexDatabase,
      $PokedexPagesTable,
      SavedPage,
      $$PokedexPagesTableFilterComposer,
      $$PokedexPagesTableOrderingComposer,
      $$PokedexPagesTableAnnotationComposer,
      $$PokedexPagesTableCreateCompanionBuilder,
      $$PokedexPagesTableUpdateCompanionBuilder,
      (
        SavedPage,
        BaseReferences<_$PokedexDatabase, $PokedexPagesTable, SavedPage>,
      ),
      SavedPage,
      PrefetchHooks Function()
    >;
typedef $$PokedexTotalTableCreateCompanionBuilder =
    PokedexTotalCompanion Function({Value<int> id, required int totalCount});
typedef $$PokedexTotalTableUpdateCompanionBuilder =
    PokedexTotalCompanion Function({Value<int> id, Value<int> totalCount});

class $$PokedexTotalTableFilterComposer
    extends Composer<_$PokedexDatabase, $PokedexTotalTable> {
  $$PokedexTotalTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PokedexTotalTableOrderingComposer
    extends Composer<_$PokedexDatabase, $PokedexTotalTable> {
  $$PokedexTotalTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PokedexTotalTableAnnotationComposer
    extends Composer<_$PokedexDatabase, $PokedexTotalTable> {
  $$PokedexTotalTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get totalCount => $composableBuilder(
    column: $table.totalCount,
    builder: (column) => column,
  );
}

class $$PokedexTotalTableTableManager
    extends
        RootTableManager<
          _$PokedexDatabase,
          $PokedexTotalTable,
          SavedTotal,
          $$PokedexTotalTableFilterComposer,
          $$PokedexTotalTableOrderingComposer,
          $$PokedexTotalTableAnnotationComposer,
          $$PokedexTotalTableCreateCompanionBuilder,
          $$PokedexTotalTableUpdateCompanionBuilder,
          (
            SavedTotal,
            BaseReferences<_$PokedexDatabase, $PokedexTotalTable, SavedTotal>,
          ),
          SavedTotal,
          PrefetchHooks Function()
        > {
  $$PokedexTotalTableTableManager(
    _$PokedexDatabase db,
    $PokedexTotalTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PokedexTotalTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PokedexTotalTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PokedexTotalTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<int> totalCount = const Value.absent(),
          }) => PokedexTotalCompanion(id: id, totalCount: totalCount),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required int totalCount,
          }) => PokedexTotalCompanion.insert(id: id, totalCount: totalCount),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PokedexTotalTable, SavedTotal>(table),
                  BaseReferences<
                    _$PokedexDatabase,
                    $PokedexTotalTable,
                    SavedTotal
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PokedexTotalTableProcessedTableManager =
    ProcessedTableManager<
      _$PokedexDatabase,
      $PokedexTotalTable,
      SavedTotal,
      $$PokedexTotalTableFilterComposer,
      $$PokedexTotalTableOrderingComposer,
      $$PokedexTotalTableAnnotationComposer,
      $$PokedexTotalTableCreateCompanionBuilder,
      $$PokedexTotalTableUpdateCompanionBuilder,
      (
        SavedTotal,
        BaseReferences<_$PokedexDatabase, $PokedexTotalTable, SavedTotal>,
      ),
      SavedTotal,
      PrefetchHooks Function()
    >;
typedef $$PokedexEntriesTableCreateCompanionBuilder =
    PokedexEntriesCompanion Function({
      Value<int> position,
      required int pokemonId,
      required String name,
    });
typedef $$PokedexEntriesTableUpdateCompanionBuilder =
    PokedexEntriesCompanion Function({
      Value<int> position,
      Value<int> pokemonId,
      Value<String> name,
    });

class $$PokedexEntriesTableFilterComposer
    extends Composer<_$PokedexDatabase, $PokedexEntriesTable> {
  $$PokedexEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pokemonId => $composableBuilder(
    column: $table.pokemonId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PokedexEntriesTableOrderingComposer
    extends Composer<_$PokedexDatabase, $PokedexEntriesTable> {
  $$PokedexEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pokemonId => $composableBuilder(
    column: $table.pokemonId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PokedexEntriesTableAnnotationComposer
    extends Composer<_$PokedexDatabase, $PokedexEntriesTable> {
  $$PokedexEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get pokemonId =>
      $composableBuilder(column: $table.pokemonId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);
}

class $$PokedexEntriesTableTableManager
    extends
        RootTableManager<
          _$PokedexDatabase,
          $PokedexEntriesTable,
          SavedEntry,
          $$PokedexEntriesTableFilterComposer,
          $$PokedexEntriesTableOrderingComposer,
          $$PokedexEntriesTableAnnotationComposer,
          $$PokedexEntriesTableCreateCompanionBuilder,
          $$PokedexEntriesTableUpdateCompanionBuilder,
          (
            SavedEntry,
            BaseReferences<_$PokedexDatabase, $PokedexEntriesTable, SavedEntry>,
          ),
          SavedEntry,
          PrefetchHooks Function()
        > {
  $$PokedexEntriesTableTableManager(
    _$PokedexDatabase db,
    $PokedexEntriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PokedexEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PokedexEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PokedexEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                Value<int> pokemonId = const Value.absent(),
                Value<String> name = const Value.absent(),
              }) => PokedexEntriesCompanion(
                position: position,
                pokemonId: pokemonId,
                name: name,
              ),
          createCompanionCallback:
              ({
                Value<int> position = const Value.absent(),
                required int pokemonId,
                required String name,
              }) => PokedexEntriesCompanion.insert(
                position: position,
                pokemonId: pokemonId,
                name: name,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PokedexEntriesTable, SavedEntry>(table),
                  BaseReferences<
                    _$PokedexDatabase,
                    $PokedexEntriesTable,
                    SavedEntry
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PokedexEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$PokedexDatabase,
      $PokedexEntriesTable,
      SavedEntry,
      $$PokedexEntriesTableFilterComposer,
      $$PokedexEntriesTableOrderingComposer,
      $$PokedexEntriesTableAnnotationComposer,
      $$PokedexEntriesTableCreateCompanionBuilder,
      $$PokedexEntriesTableUpdateCompanionBuilder,
      (
        SavedEntry,
        BaseReferences<_$PokedexDatabase, $PokedexEntriesTable, SavedEntry>,
      ),
      SavedEntry,
      PrefetchHooks Function()
    >;
typedef $$PokemonDetailsTableCreateCompanionBuilder =
    PokemonDetailsCompanion Function({
      Value<int> id,
      required String name,
      Value<String?> artworkUrl,
      required PokemonType primaryType,
      Value<PokemonType?> secondaryType,
      required double heightMeters,
      required double weightKilograms,
      required String abilities,
      Value<String> hiddenAbilities,
      required int hp,
      required int attack,
      required int defense,
      required int specialAttack,
      required int specialDefense,
      required int speed,
      required DateTime savedAt,
    });
typedef $$PokemonDetailsTableUpdateCompanionBuilder =
    PokemonDetailsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String?> artworkUrl,
      Value<PokemonType> primaryType,
      Value<PokemonType?> secondaryType,
      Value<double> heightMeters,
      Value<double> weightKilograms,
      Value<String> abilities,
      Value<String> hiddenAbilities,
      Value<int> hp,
      Value<int> attack,
      Value<int> defense,
      Value<int> specialAttack,
      Value<int> specialDefense,
      Value<int> speed,
      Value<DateTime> savedAt,
    });

class $$PokemonDetailsTableFilterComposer
    extends Composer<_$PokedexDatabase, $PokemonDetailsTable> {
  $$PokemonDetailsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PokemonType, PokemonType, String>
  get primaryType => $composableBuilder(
    column: $table.primaryType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<PokemonType?, PokemonType, String>
  get secondaryType => $composableBuilder(
    column: $table.secondaryType,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<double> get heightMeters => $composableBuilder(
    column: $table.heightMeters,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get weightKilograms => $composableBuilder(
    column: $table.weightKilograms,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get abilities => $composableBuilder(
    column: $table.abilities,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hiddenAbilities => $composableBuilder(
    column: $table.hiddenAbilities,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hp => $composableBuilder(
    column: $table.hp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attack => $composableBuilder(
    column: $table.attack,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get defense => $composableBuilder(
    column: $table.defense,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get specialAttack => $composableBuilder(
    column: $table.specialAttack,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get specialDefense => $composableBuilder(
    column: $table.specialDefense,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get savedAt =>
      $composableBuilder(
        column: $table.savedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$PokemonDetailsTableOrderingComposer
    extends Composer<_$PokedexDatabase, $PokemonDetailsTable> {
  $$PokemonDetailsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get primaryType => $composableBuilder(
    column: $table.primaryType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secondaryType => $composableBuilder(
    column: $table.secondaryType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get heightMeters => $composableBuilder(
    column: $table.heightMeters,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get weightKilograms => $composableBuilder(
    column: $table.weightKilograms,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get abilities => $composableBuilder(
    column: $table.abilities,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hiddenAbilities => $composableBuilder(
    column: $table.hiddenAbilities,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hp => $composableBuilder(
    column: $table.hp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attack => $composableBuilder(
    column: $table.attack,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get defense => $composableBuilder(
    column: $table.defense,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get specialAttack => $composableBuilder(
    column: $table.specialAttack,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get specialDefense => $composableBuilder(
    column: $table.specialDefense,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get speed => $composableBuilder(
    column: $table.speed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PokemonDetailsTableAnnotationComposer
    extends Composer<_$PokedexDatabase, $PokemonDetailsTable> {
  $$PokemonDetailsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get artworkUrl => $composableBuilder(
    column: $table.artworkUrl,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PokemonType, String> get primaryType =>
      $composableBuilder(
        column: $table.primaryType,
        builder: (column) => column,
      );

  GeneratedColumnWithTypeConverter<PokemonType?, String> get secondaryType =>
      $composableBuilder(
        column: $table.secondaryType,
        builder: (column) => column,
      );

  GeneratedColumn<double> get heightMeters => $composableBuilder(
    column: $table.heightMeters,
    builder: (column) => column,
  );

  GeneratedColumn<double> get weightKilograms => $composableBuilder(
    column: $table.weightKilograms,
    builder: (column) => column,
  );

  GeneratedColumn<String> get abilities =>
      $composableBuilder(column: $table.abilities, builder: (column) => column);

  GeneratedColumn<String> get hiddenAbilities => $composableBuilder(
    column: $table.hiddenAbilities,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hp =>
      $composableBuilder(column: $table.hp, builder: (column) => column);

  GeneratedColumn<int> get attack =>
      $composableBuilder(column: $table.attack, builder: (column) => column);

  GeneratedColumn<int> get defense =>
      $composableBuilder(column: $table.defense, builder: (column) => column);

  GeneratedColumn<int> get specialAttack => $composableBuilder(
    column: $table.specialAttack,
    builder: (column) => column,
  );

  GeneratedColumn<int> get specialDefense => $composableBuilder(
    column: $table.specialDefense,
    builder: (column) => column,
  );

  GeneratedColumn<int> get speed =>
      $composableBuilder(column: $table.speed, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);
}

class $$PokemonDetailsTableTableManager
    extends
        RootTableManager<
          _$PokedexDatabase,
          $PokemonDetailsTable,
          SavedDetail,
          $$PokemonDetailsTableFilterComposer,
          $$PokemonDetailsTableOrderingComposer,
          $$PokemonDetailsTableAnnotationComposer,
          $$PokemonDetailsTableCreateCompanionBuilder,
          $$PokemonDetailsTableUpdateCompanionBuilder,
          (
            SavedDetail,
            BaseReferences<
              _$PokedexDatabase,
              $PokemonDetailsTable,
              SavedDetail
            >,
          ),
          SavedDetail,
          PrefetchHooks Function()
        > {
  $$PokemonDetailsTableTableManager(
    _$PokedexDatabase db,
    $PokemonDetailsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PokemonDetailsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PokemonDetailsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PokemonDetailsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> artworkUrl = const Value.absent(),
                Value<PokemonType> primaryType = const Value.absent(),
                Value<PokemonType?> secondaryType = const Value.absent(),
                Value<double> heightMeters = const Value.absent(),
                Value<double> weightKilograms = const Value.absent(),
                Value<String> abilities = const Value.absent(),
                Value<String> hiddenAbilities = const Value.absent(),
                Value<int> hp = const Value.absent(),
                Value<int> attack = const Value.absent(),
                Value<int> defense = const Value.absent(),
                Value<int> specialAttack = const Value.absent(),
                Value<int> specialDefense = const Value.absent(),
                Value<int> speed = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
              }) => PokemonDetailsCompanion(
                id: id,
                name: name,
                artworkUrl: artworkUrl,
                primaryType: primaryType,
                secondaryType: secondaryType,
                heightMeters: heightMeters,
                weightKilograms: weightKilograms,
                abilities: abilities,
                hiddenAbilities: hiddenAbilities,
                hp: hp,
                attack: attack,
                defense: defense,
                specialAttack: specialAttack,
                specialDefense: specialDefense,
                speed: speed,
                savedAt: savedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                Value<String?> artworkUrl = const Value.absent(),
                required PokemonType primaryType,
                Value<PokemonType?> secondaryType = const Value.absent(),
                required double heightMeters,
                required double weightKilograms,
                required String abilities,
                Value<String> hiddenAbilities = const Value.absent(),
                required int hp,
                required int attack,
                required int defense,
                required int specialAttack,
                required int specialDefense,
                required int speed,
                required DateTime savedAt,
              }) => PokemonDetailsCompanion.insert(
                id: id,
                name: name,
                artworkUrl: artworkUrl,
                primaryType: primaryType,
                secondaryType: secondaryType,
                heightMeters: heightMeters,
                weightKilograms: weightKilograms,
                abilities: abilities,
                hiddenAbilities: hiddenAbilities,
                hp: hp,
                attack: attack,
                defense: defense,
                specialAttack: specialAttack,
                specialDefense: specialDefense,
                speed: speed,
                savedAt: savedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PokemonDetailsTable, SavedDetail>(table),
                  BaseReferences<
                    _$PokedexDatabase,
                    $PokemonDetailsTable,
                    SavedDetail
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PokemonDetailsTableProcessedTableManager =
    ProcessedTableManager<
      _$PokedexDatabase,
      $PokemonDetailsTable,
      SavedDetail,
      $$PokemonDetailsTableFilterComposer,
      $$PokemonDetailsTableOrderingComposer,
      $$PokemonDetailsTableAnnotationComposer,
      $$PokemonDetailsTableCreateCompanionBuilder,
      $$PokemonDetailsTableUpdateCompanionBuilder,
      (
        SavedDetail,
        BaseReferences<_$PokedexDatabase, $PokemonDetailsTable, SavedDetail>,
      ),
      SavedDetail,
      PrefetchHooks Function()
    >;
typedef $$ImagesTableCreateCompanionBuilder = ImagesCompanion Function({
  required String url,
  required Uint8List bytes,
  required DateTime savedAt,
  required DateTime lastUsedAt,
  Value<int> rowid,
});
typedef $$ImagesTableUpdateCompanionBuilder = ImagesCompanion Function({
  Value<String> url,
  Value<Uint8List> bytes,
  Value<DateTime> savedAt,
  Value<DateTime> lastUsedAt,
  Value<int> rowid,
});

class $$ImagesTableFilterComposer
    extends Composer<_$PokedexDatabase, $ImagesTable> {
  $$ImagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get savedAt =>
      $composableBuilder(
        column: $table.savedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get lastUsedAt =>
      $composableBuilder(
        column: $table.lastUsedAt,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$ImagesTableOrderingComposer
    extends Composer<_$PokedexDatabase, $ImagesTable> {
  $$ImagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ImagesTableAnnotationComposer
    extends Composer<_$PokedexDatabase, $ImagesTable> {
  $$ImagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get lastUsedAt =>
      $composableBuilder(
        column: $table.lastUsedAt,
        builder: (column) => column,
      );
}

class $$ImagesTableTableManager
    extends
        RootTableManager<
          _$PokedexDatabase,
          $ImagesTable,
          SavedImage,
          $$ImagesTableFilterComposer,
          $$ImagesTableOrderingComposer,
          $$ImagesTableAnnotationComposer,
          $$ImagesTableCreateCompanionBuilder,
          $$ImagesTableUpdateCompanionBuilder,
          (
            SavedImage,
            BaseReferences<_$PokedexDatabase, $ImagesTable, SavedImage>,
          ),
          SavedImage,
          PrefetchHooks Function()
        > {
  $$ImagesTableTableManager(_$PokedexDatabase db, $ImagesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ImagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ImagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ImagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> url = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
                Value<DateTime> lastUsedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ImagesCompanion(
                url: url,
                bytes: bytes,
                savedAt: savedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String url,
                required Uint8List bytes,
                required DateTime savedAt,
                required DateTime lastUsedAt,
                Value<int> rowid = const Value.absent(),
              }) => ImagesCompanion.insert(
                url: url,
                bytes: bytes,
                savedAt: savedAt,
                lastUsedAt: lastUsedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ImagesTable, SavedImage>(table),
                  BaseReferences<_$PokedexDatabase, $ImagesTable, SavedImage>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ImagesTableProcessedTableManager =
    ProcessedTableManager<
      _$PokedexDatabase,
      $ImagesTable,
      SavedImage,
      $$ImagesTableFilterComposer,
      $$ImagesTableOrderingComposer,
      $$ImagesTableAnnotationComposer,
      $$ImagesTableCreateCompanionBuilder,
      $$ImagesTableUpdateCompanionBuilder,
      (SavedImage, BaseReferences<_$PokedexDatabase, $ImagesTable, SavedImage>),
      SavedImage,
      PrefetchHooks Function()
    >;
typedef $$MissingImagesTableCreateCompanionBuilder =
    MissingImagesCompanion Function({
      required String url,
      required DateTime missingSince,
      Value<int> rowid,
    });
typedef $$MissingImagesTableUpdateCompanionBuilder =
    MissingImagesCompanion Function({
      Value<String> url,
      Value<DateTime> missingSince,
      Value<int> rowid,
    });

class $$MissingImagesTableFilterComposer
    extends Composer<_$PokedexDatabase, $MissingImagesTable> {
  $$MissingImagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<DateTime, DateTime, int> get missingSince =>
      $composableBuilder(
        column: $table.missingSince,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$MissingImagesTableOrderingComposer
    extends Composer<_$PokedexDatabase, $MissingImagesTable> {
  $$MissingImagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get url => $composableBuilder(
    column: $table.url,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get missingSince => $composableBuilder(
    column: $table.missingSince,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$MissingImagesTableAnnotationComposer
    extends Composer<_$PokedexDatabase, $MissingImagesTable> {
  $$MissingImagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get url =>
      $composableBuilder(column: $table.url, builder: (column) => column);

  GeneratedColumnWithTypeConverter<DateTime, int> get missingSince =>
      $composableBuilder(
        column: $table.missingSince,
        builder: (column) => column,
      );
}

class $$MissingImagesTableTableManager
    extends
        RootTableManager<
          _$PokedexDatabase,
          $MissingImagesTable,
          MissingImage,
          $$MissingImagesTableFilterComposer,
          $$MissingImagesTableOrderingComposer,
          $$MissingImagesTableAnnotationComposer,
          $$MissingImagesTableCreateCompanionBuilder,
          $$MissingImagesTableUpdateCompanionBuilder,
          (
            MissingImage,
            BaseReferences<
              _$PokedexDatabase,
              $MissingImagesTable,
              MissingImage
            >,
          ),
          MissingImage,
          PrefetchHooks Function()
        > {
  $$MissingImagesTableTableManager(
    _$PokedexDatabase db,
    $MissingImagesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MissingImagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MissingImagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MissingImagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> url = const Value.absent(),
                Value<DateTime> missingSince = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MissingImagesCompanion(
                url: url,
                missingSince: missingSince,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String url,
                required DateTime missingSince,
                Value<int> rowid = const Value.absent(),
              }) => MissingImagesCompanion.insert(
                url: url,
                missingSince: missingSince,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MissingImagesTable, MissingImage>(table),
                  BaseReferences<
                    _$PokedexDatabase,
                    $MissingImagesTable,
                    MissingImage
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MissingImagesTableProcessedTableManager =
    ProcessedTableManager<
      _$PokedexDatabase,
      $MissingImagesTable,
      MissingImage,
      $$MissingImagesTableFilterComposer,
      $$MissingImagesTableOrderingComposer,
      $$MissingImagesTableAnnotationComposer,
      $$MissingImagesTableCreateCompanionBuilder,
      $$MissingImagesTableUpdateCompanionBuilder,
      (
        MissingImage,
        BaseReferences<_$PokedexDatabase, $MissingImagesTable, MissingImage>,
      ),
      MissingImage,
      PrefetchHooks Function()
    >;

class $PokedexDatabaseManager {
  final _$PokedexDatabase _db;
  $PokedexDatabaseManager(this._db);
  $$PokedexPagesTableTableManager get pokedexPages =>
      $$PokedexPagesTableTableManager(_db, _db.pokedexPages);
  $$PokedexTotalTableTableManager get pokedexTotal =>
      $$PokedexTotalTableTableManager(_db, _db.pokedexTotal);
  $$PokedexEntriesTableTableManager get pokedexEntries =>
      $$PokedexEntriesTableTableManager(_db, _db.pokedexEntries);
  $$PokemonDetailsTableTableManager get pokemonDetails =>
      $$PokemonDetailsTableTableManager(_db, _db.pokemonDetails);
  $$ImagesTableTableManager get images =>
      $$ImagesTableTableManager(_db, _db.images);
  $$MissingImagesTableTableManager get missingImages =>
      $$MissingImagesTableTableManager(_db, _db.missingImages);
}
