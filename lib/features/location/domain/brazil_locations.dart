import '../../../core/text/search_normalizer.dart';

class BrazilState {
  const BrazilState({required this.uf, required this.name});
  final String uf, name;

  String get label => '$name ($uf)';
}

class BrazilLocations {
  BrazilLocations({
    required this.states,
    required Map<String, List<String>> cities,
  }) : _cities = cities,
       _index = {
         for (final entry in cities.entries)
           entry.key: {
             for (final city in entry.value) normalizeKey(city): city,
           },
       };

  final List<BrazilState> states;
  final Map<String, List<String>> _cities;
  final Map<String, Map<String, String>> _index;

  factory BrazilLocations.fromJson(Map<String, dynamic> json) {
    final states = [
      for (final raw in json['states'] as List)
        BrazilState(
          uf: (raw as Map)['uf'] as String,
          name: raw['name'] as String,
        ),
    ];
    final cities = {
      for (final entry in (json['cities'] as Map).entries)
        entry.key as String: List<String>.unmodifiable(entry.value as List),
    };
    if (states.length != 27 || cities.length != 27) {
      throw const FormatException('Base de municípios incompleta.');
    }
    return BrazilLocations(states: states, cities: cities);
  }

  BrazilState? stateOf(String? uf) {
    for (final state in states) {
      if (state.uf == uf) return state;
    }
    return null;
  }

  List<String> citiesOf(String? uf) => _cities[uf] ?? const [];

  /// Retorna o nome oficial do município ignorando acentos e caixa.
  String? canonicalCity(String? uf, String? city) {
    if (uf == null || city == null) return null;
    return _index[uf]?[normalizeKey(city)];
  }

  bool contains(String? uf, String? city) =>
      city != null && canonicalCity(uf, city) == city;

  List<String> search(String uf, String query) {
    final all = citiesOf(uf);
    final key = normalizeKey(query);
    if (key.isEmpty) return all;
    final starts = <String>[];
    final contains = <String>[];
    for (final city in all) {
      final normalized = normalizeKey(city);
      if (normalized.startsWith(key)) {
        starts.add(city);
      } else if (normalized.contains(key)) {
        contains.add(city);
      }
    }
    return [...starts, ...contains];
  }
}
