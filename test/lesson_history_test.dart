import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/contracts/application/contracts_providers.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/lessons/application/lessons_providers.dart';
import 'package:perto_prof/features/lessons/presentation/lesson_widgets.dart';
import 'package:perto_prof/features/profile/domain/user_role.dart';
import 'support/etapa_c.dart';
import 'support/interactions.dart';
import 'support/lessons.dart';

final now = DateTime(2026, 11, 28, 12);

/// [count] aulas passadas (uma por dia), alternando concluída e cancelada,
/// mais algumas propostas que não são aulas.
Future<List<String>> seedHistory(
  FirebaseFirestore db,
  String contractId, {
  required int count,
  DateTime? from,
}) async {
  final base = from ?? now;
  final ids = <String>[];
  for (var i = 0; i < count; i++) {
    final start = base.subtract(Duration(days: i + 1));
    final id = 'aula-${i.toString().padLeft(3, '0')}';
    ids.add(id);
    await db.doc('contracts/$contractId/proposals/$id').set({
      'studentId': studentUid,
      'teacherId': teacherUid,
      'proposedBy': teacherUid,
      'startAt': Timestamp.fromDate(start),
      'endAt': Timestamp.fromDate(start.add(const Duration(hours: 1))),
      'status': i.isEven ? 'accepted' : 'cancelled',
      if (i.isOdd) 'cancelledBy': studentUid,
      'version': 1,
      'meetingUrl': null,
      'note': '',
      'responseNote': null,
      'createdAt': Timestamp.fromDate(start),
    });
  }
  for (var i = 0; i < 3; i++) {
    final start = base.subtract(Duration(days: i + 1, hours: 3));
    await db.doc('contracts/$contractId/proposals/proposta-$i').set({
      'studentId': studentUid,
      'teacherId': teacherUid,
      'proposedBy': studentUid,
      'startAt': Timestamp.fromDate(start),
      'endAt': Timestamp.fromDate(start.add(const Duration(hours: 1))),
      'status': 'declined',
      'version': 1,
      'createdAt': Timestamp.fromDate(start),
    });
  }
  return ids;
}

/// Repositório cujo histórico pode falhar ou ficar pendente (testes).
class ControlledHistoryRepository extends ContractsRepository {
  ControlledHistoryRepository(super.db, {super.clock});
  bool fail = false;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<LessonPage> fetchLessonHistory(
    String uid, {
    required bool asTeacher,
    required DateTime before,
    DocumentSnapshot<Map<String, dynamic>>? after,
    int pageSize = lessonHistoryPageSize,
  }) async {
    calls++;
    await gate?.future;
    if (fail) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    }
    return super.fetchLessonHistory(
      uid,
      asTeacher: asTeacher,
      before: before,
      after: after,
      pageSize: pageSize,
    );
  }
}

void main() {
  test(
    'mais de 200 aulas: páginas reais, sem repetição e mais recentes primeiro',
    () async {
      final db = await seededFirestore();
      final ids = await seedHistory(db, 'c1', count: 230);
      final repo = ContractsRepository(db);
      final seen = <String>[];
      DocumentSnapshot<Map<String, dynamic>>? cursor;
      var pages = 0;
      var hasMore = true;
      DateTime? previous;
      while (hasMore) {
        final page = await repo.fetchLessonHistory(
          teacherUid,
          asTeacher: true,
          before: now.subtract(const Duration(hours: 12)),
          after: cursor,
        );
        pages++;
        expect(page.lessons.length, lessThanOrEqualTo(50));
        for (final p in page.lessons) {
          if (previous != null) {
            expect(p.startAt.isAfter(previous), isFalse, reason: p.id);
          }
          previous = p.startAt;
          seen.add(p.id);
        }
        cursor = page.cursor;
        hasMore = page.hasMore;
      }
      // 230 aulas + 3 propostas recusadas, em 5 páginas de até 50.
      expect(pages, 5);
      expect(seen.toSet().length, seen.length, reason: 'sem repetição');
      expect(seen.where(ids.contains).length, 230);
      expect(seen.first, 'aula-000');
      expect(seen.last, 'aula-229');
    },
  );

  test('pedir a próxima página duas vezes não duplica a consulta', () async {
    final db = await seededFirestore();
    await seedHistory(db, 'c1', count: 10);
    final repo = ControlledHistoryRepository(db)..gate = Completer<void>();
    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        currentUidProvider.overrideWithValue(teacherUid),
        currentRoleProvider.overrideWithValue(UserRole.teacher),
        contractsRepositoryProvider.overrideWithValue(repo),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(lessonHistoryProvider, (_, _) {});
    addTearDown(sub.close);
    final controller = container.read(lessonHistoryProvider.notifier);
    final first = controller.loadMore();
    final second = controller.loadMore(); // enquanto a primeira carrega
    repo.gate!.complete();
    await Future.wait([first, second]);
    expect(repo.calls, 1);
    final state = container.read(lessonHistoryProvider);
    expect(state.older, hasLength(13));
    expect(state.hasMore, isFalse);
    // Sem mais registros: novos pedidos não consultam o banco.
    await controller.loadMore();
    expect(repo.calls, 1);
  });

  testWidgets(
    'histórico paginado na tela: carregar mais, fim da lista e estados distintos',
    (tester) async {
      final db = await seededFirestore();
      final repo = ContractsRepository(db);
      final contractId = await real(tester, () => requestAndAccept(repo));
      final clock = TestClock(DateTime.now());
      await real(
        tester,
        () => seedHistory(db, contractId, count: 60, from: clock.now),
      );
      await openApp(
        tester,
        sessionApp(
          db,
          asTeacher: true,
          extra: [
            clockProvider.overrideWithValue(clock.call),
            lessonHistoryPageSizeProvider.overrideWithValue(25),
          ],
        ),
      );
      await tapVisible(tester, find.text('Agenda').last);
      await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
      // 25 documentos na primeira página, dos quais 3 são propostas recusadas
      // (não são aulas e não aparecem na agenda).
      expect(find.byType(LessonTile), findsNWidgets(22));
      expect(find.text('Histórico (22+)'), findsOneWidget);
      // Estados distintos: concluída × cancelada.
      expect(find.text('Concluída'), findsWidgets);
      expect(find.text('Cancelada'), findsWidgets);
      // Mais recente primeiro.
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('aula-aula-000'))).dy,
        lessThan(
          tester.getTopLeft(find.byKey(const ValueKey('aula-aula-001'))).dy,
        ),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey('historico-carregar-mais')),
      );
      expect(find.byType(LessonTile), findsNWidgets(47));
      await tapVisible(
        tester,
        find.byKey(const ValueKey('historico-carregar-mais')),
      );
      expect(find.byType(LessonTile), findsNWidgets(60));
      expect(find.text('Histórico (60)'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('historico-carregar-mais')),
        findsNothing,
      );
      expect(find.text('Não há mais aulas no histórico.'), findsOneWidget);
    },
  );

  testWidgets('erro no histórico: mensagem e "Tentar novamente" funcional', (
    tester,
  ) async {
    final db = await seededFirestore();
    final setup = ContractsRepository(db);
    final contractId = await real(tester, () => requestAndAccept(setup));
    final clock = TestClock(DateTime.now());
    await real(
      tester,
      () => seedHistory(db, contractId, count: 5, from: clock.now),
    );
    final repo = ControlledHistoryRepository(db, clock: clock.call)
      ..fail = true;
    await openApp(
      tester,
      sessionApp(
        db,
        asTeacher: true,
        extra: [
          clockProvider.overrideWithValue(clock.call),
          contractsRepositoryProvider.overrideWithValue(repo),
        ],
      ),
    );
    await tapVisible(tester, find.text('Agenda').last);
    await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
    expect(
      find.text('Não foi possível carregar mais aulas do histórico.'),
      findsOneWidget,
    );
    expect(
      find.text(
        'Não foi possível conectar. Confira sua internet e tente novamente.',
      ),
      findsOneWidget,
    );
    expect(find.byType(LessonTile), findsNothing);
    repo.fail = false;
    await tapVisible(
      tester,
      find.byKey(const ValueKey('historico-tentar-novamente')),
    );
    expect(find.byType(LessonTile), findsNWidgets(5));
    expect(repo.calls, 2);
  });
}
