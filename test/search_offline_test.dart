import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/lessons/application/lessons_providers.dart';
import 'package:perto_prof/features/lessons/data/agenda_cache.dart';
import 'package:perto_prof/features/lessons/presentation/lesson_widgets.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/search/application/saved_searches_controller.dart';
import 'package:perto_prof/features/search/application/teacher_search_controller.dart';
import 'package:perto_prof/features/search/data/saved_search_store.dart';
import 'package:perto_prof/features/search/domain/price_band.dart';
import 'package:perto_prof/features/search/domain/saved_search.dart';
import 'package:perto_prof/features/search/domain/teacher_search_filters.dart';
import 'support/etapa_c.dart';
import 'support/fakes.dart';
import 'support/interactions.dart';
import 'support/lessons.dart';

const filters = TeacherSearchFilters(
  state: 'BA',
  city: 'Salvador',
  subject: 'Matemática',
  mode: ModeFilter.online,
  priceBands: {PriceBand.upTo50},
  sort: SearchSort.priceAsc,
);

void main() {
  group('buscas salvas', () {
    test('salvas no aparelho e lidas de volta (dados inválidos ignorados)', () {
      final saved = SavedSearch(
        id: '1',
        name: 'Matemática online',
        filters: filters,
        knownTeacherIds: const {'a'},
        newTeacherIds: const {'b'},
        checkedAt: DateTime(2026, 11, 28, 10),
      );
      final back = SavedSearch.tryParse(saved.toJson())!;
      expect(back.filters, filters);
      expect(back.name, 'Matemática online');
      expect(back.knownTeacherIds, {'a'});
      expect(back.newTeacherIds, {'b'});
      expect(back.checkedAt, DateTime(2026, 11, 28, 10));
      expect(SavedSearch.tryParse({'id': 1}), isNull);
      expect(
        SavedSearch.suggestedName(filters),
        'Matemática · Online · Salvador · BA',
      );
    });

    test(
      'aviso de novos professores, sem repetir a consulta antes de 6 h',
      () async {
        var now = DateTime(2026, 11, 28, 10);
        final search = FakeTeacherSearchRepository([
          sampleTeacher(
            'marina',
            subjects: ['Matemática'],
            mode: TeachingMode.online,
          ),
        ]);
        final store = MemorySavedSearchStore();
        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(() => now),
            savedSearchStoreProvider.overrideWithValue(store),
            teacherSearchRepositoryProvider.overrideWithValue(search),
          ],
        );
        addTearDown(container.dispose);
        final sub = container.listen(savedSearchesProvider, (_, _) {});
        addTearDown(sub.close);
        await Future<void>.delayed(Duration.zero);
        final controller = container.read(savedSearchesProvider.notifier);
        const f = TeacherSearchFilters(state: 'BA', city: 'Salvador');
        controller.save('Salvador', f, currentTeacherIds: ['marina']);
        expect(store.saved.single.knownTeacherIds, {'marina'});

        // Novo professor compatível surge depois.
        search.teachers.add(sampleTeacher('novo', name: 'Novo Prof'));
        final before = search.requests.length;
        await controller.checkForNewTeachers();
        expect(
          search.requests.length,
          before,
          reason: 'verificou há menos de 6 h',
        );
        now = now.add(const Duration(hours: 7));
        await controller.checkForNewTeachers();
        final s = container.read(savedSearchesProvider).single;
        expect(s.newTeacherIds, {'novo'});
        expect(controller.totalNew, 1);

        // Ao abrir a busca, os novos passam a ser conhecidos.
        controller.markSeen(s.id, s.newTeacherIds);
        expect(
          container.read(savedSearchesProvider).single.newTeacherIds,
          isEmpty,
        );
        controller.rename(s.id, 'Perto de casa');
        expect(store.saved.single.name, 'Perto de casa');
        controller.updateFilters(s.id, filters);
        expect(store.saved.single.filters, filters);
        controller.delete(s.id);
        expect(store.saved, isEmpty);
      },
    );

    testWidgets('salvar a busca atual e aplicá-la pela lista', (tester) async {
      final store = MemorySavedSearchStore();
      final session = await studentSession();
      await tester.pumpWidget(
        testApp(
          auth: session.auth,
          profiles: session.profiles,
          search: session.search,
          directory: session.directory,
          savedSearches: store,
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('buscas-salvas')));
      expect(find.text('Nenhuma busca salva ainda.'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('salvar-busca')));
      // Nome sugerido a partir da busca atual (editável).
      expect(find.text('Salvador · BA'), findsWidgets);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Salvar'),
        ),
      );
      expect(store.saved, hasLength(1));
      expect(
        find.byKey(ValueKey('busca-salva-${store.saved.single.id}')),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.byKey(ValueKey('busca-salva-${store.saved.single.id}')),
      );
      expect(
        find.text('Buscas salvas'),
        findsOneWidget,
      ); // botão, folha fechada
    });
  });

  group('uso offline da agenda', () {
    test('agenda salva e lida de volta', () {
      final agenda = CachedAgenda(
        lessons: [
          ScheduleProposal(
            id: 'a1',
            contractId: 'c1',
            studentId: 'ana',
            teacherId: 'tina',
            proposedBy: 'tina',
            startAt: DateTime(2026, 12, 1, 14),
            endAt: DateTime(2026, 12, 1, 15),
            status: ProposalStatus.accepted,
            version: 1,
            meetingUrl: 'https://meet.example.com/x',
          ),
        ],
        contracts: {
          'c1': const Contract(
            id: 'c1',
            studentId: 'ana',
            teacherId: 'tina',
            status: ContractStatus.accepted,
            student: StudentSnapshot(name: 'Ana', city: 'X', state: 'BA'),
            teacher: TeacherSnapshot(
              publicName: 'Tina',
              city: 'X',
              state: 'BA',
            ),
          ),
        },
        savedAt: DateTime(2026, 11, 28, 9),
      );
      final back = decodeAgenda(encodeAgenda(agenda))!;
      expect(back.lessons.single.startAt, DateTime(2026, 12, 1, 14));
      expect(back.lessons.single.meetingUrl, 'https://meet.example.com/x');
      expect(back.contracts['c1']!.student.name, 'Ana');
      // A cópia guarda só o necessário: sem cidade nem apresentação.
      expect(back.contracts['c1']!.student.city, '');
      expect(decodeAgenda('lixo'), isNull);
    });

    testWidgets(
      'sem conexão: mostra a última agenda marcada como desatualizada',
      (tester) async {
        final db = await seededFirestore();
        final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
        final cache = MemoryAgendaCacheStore();
        final clock = TestClock(DateTime.now());
        // Online: a agenda é salva no aparelho.
        await openApp(
          tester,
          sessionApp(
            db,
            asTeacher: true,
            agendaCache: cache,
            extra: [clockProvider.overrideWithValue(clock.call)],
          ),
        );
        expect(cache.data[teacherUid], isNotNull);

        // Offline: a consulta em tempo real não responde.
        final live = StreamController<List<ScheduleProposal>>();
        addTearDown(live.close);
        await openApp(
          tester,
          sessionApp(
            db,
            asTeacher: true,
            agendaCache: cache,
            extra: [
              clockProvider.overrideWithValue(clock.call),
              myLessonsProvider.overrideWith((ref) => live.stream),
            ],
          ),
        );
        await tapVisible(tester, find.text('Agenda').last);
        await tester.pump(offlineFallbackDelay + const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('agenda-offline')), findsOneWidget);
        expect(
          find.byKey(ValueKey('aula-${seeded.lesson.id}')),
          findsOneWidget,
        );

        // Conexão volta: dados ao vivo substituem a cópia e o aviso some.
        live.add([seeded.lesson]);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('agenda-offline')), findsNothing);
        expect(find.byType(LessonTile), findsOneWidget);
      },
    );

    testWidgets('sair da conta apaga a agenda salva no aparelho', (
      tester,
    ) async {
      final cache = MemoryAgendaCacheStore()..data['uid-1'] = 'x';
      final session = await studentSession();
      await tester.pumpWidget(
        testApp(
          auth: session.auth,
          profiles: session.profiles,
          search: session.search,
          directory: session.directory,
          agendaCache: cache,
        ),
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Perfil').last);
      await tapVisible(tester, find.text('Sair da conta'));
      expect(cache.data, isEmpty);
    });
  });
}
