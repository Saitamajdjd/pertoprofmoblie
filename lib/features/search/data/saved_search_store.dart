import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/saved_search.dart';

/// Buscas salvas ficam no aparelho (não vão para o Firestore): sem custo de
/// leitura/gravação no plano Spark e sem regras novas.
abstract interface class SavedSearchStore {
  Future<List<SavedSearch>> load();
  Future<void> save(List<SavedSearch> searches);
}

class SharedPreferencesSavedSearchStore implements SavedSearchStore {
  static const _key = 'search.saved';

  @override
  Future<List<SavedSearch>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return const [];
      return [
        for (final item in jsonDecode(raw) as List) ?SavedSearch.tryParse(item),
      ];
    } on Object {
      return const [];
    }
  }

  @override
  Future<void> save(List<SavedSearch> searches) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final s in searches) s.toJson()]),
      );
    } on Object {
      // Sem armazenamento: as buscas valem nesta sessão.
    }
  }
}

class MemorySavedSearchStore implements SavedSearchStore {
  List<SavedSearch> saved = [];

  @override
  Future<List<SavedSearch>> load() async => [...saved];

  @override
  Future<void> save(List<SavedSearch> searches) async => saved = [...searches];
}
