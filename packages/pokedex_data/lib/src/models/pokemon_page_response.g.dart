// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pokemon_page_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PokemonPageResponse _$PokemonPageResponseFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonPageResponse', json, ($checkedConvert) {
      $checkKeys(json, requiredKeys: const ['next']);
      final val = PokemonPageResponse(
        count: $checkedConvert('count', (v) => (v as num).toInt()),
        next: $checkedConvert('next', (v) => v as String?),
        results: $checkedConvert(
          'results',
          (v) => (v as List<dynamic>)
              .map((e) => PokemonPageResult.fromJson(e as Map<String, dynamic>))
              .toList(),
        ),
      );
      return val;
    });

PokemonPageResult _$PokemonPageResultFromJson(Map<String, dynamic> json) =>
    $checkedCreate('PokemonPageResult', json, ($checkedConvert) {
      final val = PokemonPageResult(
        name: $checkedConvert('name', (v) => v as String),
        url: $checkedConvert('url', (v) => v as String),
      );
      return val;
    });
