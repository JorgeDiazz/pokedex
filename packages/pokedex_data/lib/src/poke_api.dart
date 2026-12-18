/// Root of the read-only PokéAPI v2 that every request is resolved against.
///
/// It ends with a slash so that relative paths are appended to it instead of
/// replacing its last segment.
final Uri pokeApiBaseUrl = Uri.parse('https://pokeapi.co/api/v2/');
