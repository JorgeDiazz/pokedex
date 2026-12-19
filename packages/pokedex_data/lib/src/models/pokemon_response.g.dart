// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pokemon_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PokemonResponse _$PokemonResponseFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonResponse', json, ($checkedConvert) {
      final val = PokemonResponse(
        id: $checkedConvert('id', (v) => (v as num).toInt()),
        name: $checkedConvert('name', (v) => v as String),
        height: $checkedConvert('height', (v) => (v as num).toInt()),
        weight: $checkedConvert('weight', (v) => (v as num).toInt()),
        types: $checkedConvert(
          'types',
          (v) => (v as List<dynamic>)
              .map((e) => PokemonTypeSlot.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        abilities: $checkedConvert(
          'abilities',
          (v) => (v as List<dynamic>)
              .map(
                (e) => PokemonAbilitySlot.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
        ),
        stats: $checkedConvert(
          'stats',
          (v) => (v as List<dynamic>)
              .map((e) => PokemonStatSlot.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
        sprites: $checkedConvert(
          'sprites',
          (v) => PokemonSprites.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    });

PokemonTypeSlot _$PokemonTypeSlotFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonTypeSlot', json, ($checkedConvert) {
      final val = PokemonTypeSlot(
        type: $checkedConvert(
          'type',
          (v) => NamedResource.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    });

PokemonAbilitySlot _$PokemonAbilitySlotFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonAbilitySlot', json, ($checkedConvert) {
      final val = PokemonAbilitySlot(
        ability: $checkedConvert(
          'ability',
          (v) => NamedResource.fromJson(v as Map<String, dynamic>),
        ),
        isHidden: $checkedConvert('is_hidden', (v) => v as bool),
      );
      return val;
    }, fieldKeyMap: const {'isHidden': 'is_hidden'});

PokemonStatSlot _$PokemonStatSlotFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonStatSlot', json, ($checkedConvert) {
      final val = PokemonStatSlot(
        baseStat: $checkedConvert('base_stat', (v) => (v as num).toInt()),
        stat: $checkedConvert(
          'stat',
          (v) => NamedResource.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    }, fieldKeyMap: const {'baseStat': 'base_stat'});

NamedResource _$NamedResourceFromJson(Map<String, dynamic> json) =>
    $checkedCreate('NamedResource', json, ($checkedConvert) {
      final val = NamedResource(
        name: $checkedConvert('name', (v) => v as String),
      );
      return val;
    });

PokemonSprites _$PokemonSpritesFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonSprites', json, ($checkedConvert) {
      final val = PokemonSprites(
        other: $checkedConvert(
          'other',
          (v) => v == null
              ? null
              : PokemonOtherSprites.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    });

PokemonOtherSprites _$PokemonOtherSpritesFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonOtherSprites', json, ($checkedConvert) {
      final val = PokemonOtherSprites(
        officialArtwork: $checkedConvert(
          'official-artwork',
          (v) => v == null
              ? null
              : PokemonArtwork.fromJson(v as Map<String, dynamic>),
        ),
      );
      return val;
    }, fieldKeyMap: const {'officialArtwork': 'official-artwork'});

PokemonArtwork _$PokemonArtworkFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonArtwork', json, ($checkedConvert) {
      final val = PokemonArtwork(
        frontDefault: $checkedConvert('front_default', (v) => v as String?),
      );
      return val;
    }, fieldKeyMap: const {'frontDefault': 'front_default'});
