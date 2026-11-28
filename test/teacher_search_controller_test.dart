import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/features/search/application/teacher_search_controller.dart';
import 'package:perto_prof/features/search/domain/teacher_search_filters.dart';
import 'support/fakes.dart';

void main() {
  const salvador = TeacherSearchFilters(state: 'BA', city: 'Salvador');
  late FakeTeacherSearchRepository repo;
  late ProviderContainer container;

  setUp(() {
    repo = FakeTeacherSearchRepository([
      for (var i = 0; i < 25; i++)
        sampleTeacher('t$i', rate: 40.0 + i, rating: i / 5),
    ]);
    container = ProviderContainer(
      overrides: [teacherSearchRepositoryProvider.overrideWithValue(repo)],
    );
    // Mantém o provider autoDispose vivo durante o teste.
    container.listen(teacherSearchProvider, (_, _) {});
  });
  tearDown(() => container.dispose());

  TeacherSearchController controller() =>
      container.read(teacherSearchProvider.notifier);
  TeacherSearchState state() => container.read(teacherSearchProvider);

  test('busca, pagina e não duplica resultados', () async {
    await controller().search(salvador);
    expect(state().status, SearchStatus.ready);
    expect(state().teachers, hasLength(20));
    expect(state().hasMore, isTrue);
    await controller().loadMore();
    expect(state().teachers, hasLength(25));
    expect(state().teachers.map((t) => t.userId).toSet(), hasLength(25));
    expect(state().hasMore, isFalse);
    await controller().loadMore();
    // Busca da região + busca online complementar + 1 página extra.
    expect(repo.requests, hasLength(3));
  });

  test('resposta antiga é descartada quando os filtros mudam', () async {
    final slow = Completer<void>();
    repo.gate = slow;
    final first = controller().search(salvador);
    repo.gate = null;
    await controller().search(salvador.copyWith(subject: 'Física'));
    expect(state().filters!.subject, 'Física');
    expect(state().teachers, isEmpty);
    slow.complete();
    await first;
    expect(state().filters!.subject, 'Física');
    expect(state().teachers, isEmpty);
  });

  test('erro é apresentado de forma amigável e pode ser repetido', () async {
    repo.error = const AppFailure('Sem conexão com o servidor.');
    await controller().search(salvador);
    expect(state().status, SearchStatus.error);
    expect(state().error, 'Sem conexão com o servidor.');
    repo.error = null;
    await controller().retry();
    expect(state().status, SearchStatus.ready);
    expect(state().teachers, isNotEmpty);
  });

  test('falha ao carregar mais preserva os resultados já exibidos', () async {
    await controller().search(salvador);
    repo.error = const AppFailure('Instabilidade.');
    await controller().loadMore();
    expect(state().teachers, hasLength(20));
    expect(state().loadMoreError, 'Instabilidade.');
    expect(state().loadingMore, isFalse);
    repo.error = null;
    await controller().loadMore();
    expect(state().teachers, hasLength(25));
    expect(state().loadMoreError, isNull);
  });
}
