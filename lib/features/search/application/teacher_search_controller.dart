import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../profile/domain/teacher_profile.dart';
import '../data/teacher_search_repository.dart';
import '../domain/teacher_search_filters.dart';

final teacherSearchRepositoryProvider = Provider<TeacherSearchRepository>(
  (ref) => FirestoreTeacherSearchRepository(FirebaseBootstrap.firestore),
);

enum SearchStatus { idle, loading, ready, error }

/// Professores que dão aula online e são de fora da região buscada
/// (seção complementar dos resultados).
class OnlineResults {
  const OnlineResults({
    this.teachers = const [],
    this.status = SearchStatus.idle,
    this.hasMore = false,
    this.loadingMore = false,
    this.cursor,
    this.error,
  });
  final List<TeacherProfile> teachers;
  final SearchStatus status;
  final bool hasMore, loadingMore;
  final Object? cursor;
  final String? error;

  static const none = OnlineResults();

  OnlineResults copyWith({
    List<TeacherProfile>? teachers,
    SearchStatus? status,
    bool? hasMore,
    bool? loadingMore,
    Object? cursor,
    String? error,
  }) => OnlineResults(
    teachers: teachers ?? this.teachers,
    status: status ?? this.status,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    cursor: cursor ?? this.cursor,
    error: error,
  );
}

class TeacherSearchState {
  const TeacherSearchState({
    this.filters,
    this.teachers = const [],
    this.status = SearchStatus.idle,
    this.hasMore = false,
    this.loadingMore = false,
    this.error,
    this.loadMoreError,
    this.cursor,
    this.online = OnlineResults.none,
  });

  final TeacherSearchFilters? filters;
  final List<TeacherProfile> teachers;
  final SearchStatus status;
  final bool hasMore, loadingMore;
  final String? error, loadMoreError;
  final Object? cursor;
  final OnlineResults online;

  TeacherSearchState copyWith({
    List<TeacherProfile>? teachers,
    SearchStatus? status,
    bool? hasMore,
    bool? loadingMore,
    String? loadMoreError,
    Object? cursor,
    OnlineResults? online,
  }) => TeacherSearchState(
    filters: filters,
    teachers: teachers ?? this.teachers,
    status: status ?? this.status,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    error: error,
    loadMoreError: loadMoreError,
    cursor: cursor ?? this.cursor,
    online: online ?? this.online,
  );
}

final teacherSearchProvider =
    NotifierProvider.autoDispose<TeacherSearchController, TeacherSearchState>(
      TeacherSearchController.new,
    );

class TeacherSearchController extends Notifier<TeacherSearchState> {
  // Respostas de buscas anteriores são descartadas quando os filtros mudam.
  int _generation = 0;

  @override
  TeacherSearchState build() => const TeacherSearchState();

  TeacherSearchRepository get _repository =>
      ref.read(teacherSearchRepositoryProvider);

  Future<void> search(TeacherSearchFilters filters) async {
    final generation = ++_generation;
    final online = filters.onlineElsewhere;
    state = TeacherSearchState(
      filters: filters,
      status: SearchStatus.loading,
      online: online == null
          ? OnlineResults.none
          : const OnlineResults(status: SearchStatus.loading),
    );
    // As duas consultas rodam em paralelo; a seção online é independente.
    final localFuture = _repository.search(filters);
    final onlineFuture = online == null ? null : _searchOnline(online, null);
    try {
      final page = await localFuture;
      if (!ref.mounted || generation != _generation) return;
      state = TeacherSearchState(
        filters: filters,
        teachers: page.teachers,
        status: SearchStatus.ready,
        hasMore: page.hasMore,
        cursor: page.cursor,
        online: state.online,
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = TeacherSearchState(
        filters: filters,
        status: SearchStatus.error,
        error: friendlyError(error),
        online: state.online,
      );
    }
    if (onlineFuture != null) {
      final result = await onlineFuture;
      if (!ref.mounted || generation != _generation) return;
      state = state.copyWith(online: result);
    }
  }

  /// Busca no Brasil todo os professores que atendem online (inclusive
  /// "presencial e online"), sem repetir os da região já listada.
  Future<OnlineResults> _searchOnline(
    TeacherSearchFilters online,
    OnlineResults? previous,
  ) async {
    final filters = state.filters!;
    try {
      final page = await _repository.search(online, cursor: previous?.cursor);
      final known = {for (final t in previous?.teachers ?? const []) t.userId};
      final fresh = page.teachers.where(
        (t) => !filters.covers(t) && known.add(t.userId),
      );
      return OnlineResults(
        teachers: [...?previous?.teachers, ...fresh],
        status: SearchStatus.ready,
        hasMore: page.hasMore,
        cursor: page.cursor,
      );
    } catch (error) {
      return (previous ?? const OnlineResults()).copyWith(
        status: previous == null ? SearchStatus.error : SearchStatus.ready,
        loadingMore: false,
        error: friendlyError(error),
      );
    }
  }

  Future<void> loadMoreOnline() async {
    final current = state;
    final online = current.filters?.onlineElsewhere;
    if (online == null ||
        current.online.status != SearchStatus.ready ||
        !current.online.hasMore ||
        current.online.loadingMore) {
      return;
    }
    final generation = _generation;
    state = current.copyWith(
      online: current.online.copyWith(loadingMore: true),
    );
    final result = await _searchOnline(online, current.online);
    if (!ref.mounted || generation != _generation) return;
    state = state.copyWith(online: result);
  }

  Future<void> retry() async {
    final filters = state.filters;
    if (filters != null) await search(filters);
  }

  Future<void> loadMore() async {
    final current = state;
    final filters = current.filters;
    if (filters == null ||
        current.status != SearchStatus.ready ||
        !current.hasMore ||
        current.loadingMore) {
      return;
    }
    final generation = _generation;
    state = current.copyWith(loadingMore: true);
    try {
      final page = await _repository.search(filters, cursor: current.cursor);
      if (!ref.mounted || generation != _generation) return;
      final known = {for (final t in current.teachers) t.userId};
      state = current.copyWith(
        teachers: [
          ...current.teachers,
          ...page.teachers.where((t) => known.add(t.userId)),
        ],
        hasMore: page.hasMore,
        loadingMore: false,
        cursor: page.cursor,
      );
    } catch (error) {
      if (!ref.mounted || generation != _generation) return;
      state = current.copyWith(
        loadingMore: false,
        loadMoreError: friendlyError(error),
      );
    }
  }
}
