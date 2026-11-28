import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../data/saved_search_store.dart';
import '../domain/saved_search.dart';
import '../domain/teacher_search_filters.dart';
import 'teacher_search_controller.dart';

final savedSearchStoreProvider = Provider<SavedSearchStore>(
  (ref) => SharedPreferencesSavedSearchStore(),
);

final savedSearchesProvider =
    NotifierProvider<SavedSearchesController, List<SavedSearch>>(
      SavedSearchesController.new,
    );

/// Buscas salvas e aviso de novos professores compatíveis.
///
/// Plano Spark (sem servidor): a verificação roda com o app aberto, ao abrir
/// a busca, no máximo a cada [checkInterval] por busca salva — uma consulta
/// da primeira página por busca. Não há aviso com o app fechado.
class SavedSearchesController extends Notifier<List<SavedSearch>> {
  static const checkInterval = Duration(hours: 6);

  @override
  List<SavedSearch> build() {
    ref.read(savedSearchStoreProvider).load().then((list) {
      if (!ref.mounted) return;
      // Junta com o que foi salvo enquanto carregava (nada se perde).
      final loaded = {for (final s in list) s.id};
      state = [
        ...list,
        for (final s in state)
          if (!loaded.contains(s.id)) s,
      ];
      checkForNewTeachers();
    });
    return const [];
  }

  void _set(List<SavedSearch> next) {
    state = next;
    ref.read(savedSearchStoreProvider).save(next);
  }

  int get totalNew => state.fold(0, (sum, s) => sum + s.newTeacherIds.length);

  /// Salva [filters]; os professores já exibidos não contam como novos.
  void save(
    String name,
    TeacherSearchFilters filters, {
    Iterable<String> currentTeacherIds = const [],
  }) {
    final clean = name.trim();
    if (clean.isEmpty || state.length >= SavedSearch.maxSaved) return;
    _set([
      ...state,
      SavedSearch(
        id: ref.read(clockProvider)().microsecondsSinceEpoch.toString(),
        name: clean,
        filters: filters,
        knownTeacherIds: {...currentTeacherIds},
        checkedAt: ref.read(clockProvider)(),
      ),
    ]);
  }

  void rename(String id, String name) {
    if (name.trim().isEmpty) return;
    _set([
      for (final s in state) s.id == id ? s.copyWith(name: name.trim()) : s,
    ]);
  }

  /// Troca os filtros pelos da busca atual (editar a busca salva).
  void updateFilters(
    String id,
    TeacherSearchFilters filters, {
    Iterable<String> currentTeacherIds = const [],
  }) => _set([
    for (final s in state)
      s.id == id
          ? s.copyWith(
              filters: filters,
              knownTeacherIds: {...currentTeacherIds},
              newTeacherIds: const {},
            )
          : s,
  ]);

  void delete(String id) => _set([
    for (final s in state)
      if (s.id != id) s,
  ]);

  /// Ao aplicar a busca: os resultados atuais passam a ser conhecidos.
  void markSeen(String id, Iterable<String> teacherIds) => _set([
    for (final s in state)
      s.id == id
          ? s.copyWith(
              knownTeacherIds: {...s.knownTeacherIds, ...teacherIds},
              newTeacherIds: const {},
            )
          : s,
  ]);

  /// Procura professores novos nas buscas salvas (somente com o app aberto).
  Future<void> checkForNewTeachers() async {
    final now = ref.read(clockProvider)();
    final repo = ref.read(teacherSearchRepositoryProvider);
    for (final saved in [...state]) {
      final last = saved.checkedAt;
      if (last != null && now.difference(last) < checkInterval) continue;
      try {
        final page = await repo.search(saved.filters);
        if (!ref.mounted) return;
        final fresh = {
          for (final t in page.teachers)
            if (!saved.knownTeacherIds.contains(t.userId)) t.userId,
        };
        _set([
          for (final s in state)
            s.id == saved.id
                ? s.copyWith(
                    newTeacherIds: {...s.newTeacherIds, ...fresh},
                    checkedAt: now,
                  )
                : s,
        ]);
      } on Object {
        // Sem conexão: tenta na próxima abertura.
      }
    }
  }
}
