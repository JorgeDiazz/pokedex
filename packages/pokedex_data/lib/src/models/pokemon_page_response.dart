import 'package:json_annotation/json_annotation.dart';

part 'pokemon_page_response.g.dart';

/// A page of `GET /pokemon?limit={n}&offset={m}`, with the fields in use.
@JsonSerializable()
class PokemonPageResponse {
  /// Creates a page of the list endpoint.
  const new({required this.count, required this.next, required this.results});

  /// Reads a page from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonPageResponseFromJson(json);

  /// How many Pokémon PokéAPI has in all.
  final int count;

  /// The address of the page that follows, or `null` on the last page.
  ///
  /// The field has to be there: a page without it would pass for the last.
  @JsonKey(required: true)
  final String? next;

  /// The Pokémon of the page, in the order of PokéAPI.
  final List<PokemonPageResult> results;
}

/// One Pokémon of a page: its name and the address of its resource.
@JsonSerializable()
class PokemonPageResult {
  /// Creates a result of the list endpoint.
  const new({required this.name, required this.url});

  /// Reads a result from the JSON of PokéAPI.
  factory fromJson(Map<String, dynamic> json) =>
      _$PokemonPageResultFromJson(json);

  /// The name, in lower case and with hyphens.
  final String name;

  /// The address of the detail, which ends with the id of the Pokémon.
  final String url;
}
