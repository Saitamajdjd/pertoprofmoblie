import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'support/etapa_c.dart';
import 'support/interactions.dart';
import 'support/lessons.dart';

/// Agenda de um dos lados: aba Agenda (professora) ou "Minhas aulas" (aluna).
Future<void> openAgenda(WidgetTester tester, {required bool asTeacher}) async {
  if (asTeacher) {
    await tapVisible(tester, find.text('Agenda').last);
  } else {
    await tapVisible(tester, find.text('Perfil').last);
    await tapVisible(tester, find.text('Minhas aulas'));
  }
}

Future<Map<String, dynamic>> lessonDoc(
  WidgetTester tester,
  FirebaseFirestore db,
  String contractId,
  String id,
) async => (await real(
  tester,
  () => db.doc('contracts/$contractId/proposals/$id').get(),
)).data()!;

/// Notificações de [uid] por tipo.
Future<List<String>> notificationTypes(
  WidgetTester tester,
  FirebaseFirestore db,
  String uid,
) async {
  final s = await real(
    tester,
    () => db.collection('users/$uid/notifications').get(),
  );
  return [for (final d in s.docs) d['type'] as String];
}

void main() {
  testWidgets(
    'aluna cancela: some das próximas aulas da aluna e da professora, fica no histórico',
    (tester) async {
      final db = await seededFirestore();
      final start = hoursAhead(30);
      final seeded = await confirmedLesson(tester, db, start: start);
      final clock = TestClock(DateTime.now());

      // Antes: a aula está nas próximas da professora.
      await openApp(tester, app(db, clock, asTeacher: true));
      await openAgenda(tester, asTeacher: true);
      expect(find.text('Próximas (1)'), findsOneWidget);

      // A aluna cancela pelos detalhes da aula.
      await openApp(tester, app(db, clock, asTeacher: false));
      await openAgenda(tester, asTeacher: false);
      await tapVisible(
        tester,
        find.byKey(ValueKey('aula-${seeded.lesson.id}')),
      );
      await tapVisible(
        tester,
        find.byKey(ValueKey('cancelar-aula-${seeded.lesson.id}')),
      );
      await confirmCancel(tester, reason: 'Viagem');
      await tapVisible(tester, find.byTooltip('Voltar'));
      expect(find.text('Próximas (0)'), findsOneWidget);
      expect(find.text('Nenhuma aula agendada'), findsOneWidget);
      // Sem link de reunião como aula disponível.
      expect(find.textContaining(meetUrl), findsNothing);

      // Firestore: um único registro, cancelado, com autor e data.
      final data = await lessonDoc(
        tester,
        db,
        seeded.contractId,
        seeded.lesson.id,
      );
      expect(data['status'], 'cancelled');
      expect(data['cancelledBy'], studentUid);
      expect(data['cancelledAt'], isNotNull);

      // Professora: notificada, sem a aula nas próximas, com ela no histórico.
      expect(
        await notificationTypes(tester, db, teacherUid),
        contains('proposalCancelled'),
      );
      await openApp(tester, app(db, clock, asTeacher: true));
      await openAgenda(tester, asTeacher: true);
      expect(find.text('Próximas (0)'), findsOneWidget);
      expect(find.byKey(ValueKey('aula-${seeded.lesson.id}')), findsNothing);
      await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
      expect(find.text('Cancelada'), findsOneWidget);
      expect(find.text('Cancelada por Ana Silva'), findsOneWidget);
      // Lembretes futuros não aparecem para a aula cancelada.
      await advanceTo(
        tester,
        clock,
        start.subtract(const Duration(minutes: 5)),
      );
      expect(banner, findsNothing);
    },
  );

  testWidgets(
    'professora cancela com a agenda da aluna aberta: atualiza em tempo real',
    (tester) async {
      final db = await seededFirestore();
      final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
      final clock = TestClock(DateTime.now());
      await openApp(tester, app(db, clock, asTeacher: false));
      await openAgenda(tester, asTeacher: false);
      expect(find.text('Próximas (1)'), findsOneWidget);
      await real(tester, () async {
        final repo = ContractsRepository(db);
        final c = (await repo.watchContract(seeded.contractId).first)!;
        await repo.cancelLesson(c, teacherUid, seeded.lesson, 'Doente');
      });
      await tester.pumpAndSettle();
      expect(find.text('Próximas (0)'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
      expect(find.text('Cancelada por Tina Costa'), findsOneWidget);
      expect(
        await notificationTypes(tester, db, studentUid),
        contains('proposalCancelled'),
      );
    },
  );

  testWidgets(
    'aluna encerra a contratação: aulas futuras canceladas nas duas agendas',
    (tester) async {
      final db = await seededFirestore();
      final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
      final clock = TestClock(DateTime.now());
      // A professora pede o encerramento; a aluna confirma pela tela.
      await real(
        tester,
        () => ContractsRepository(db).requestEnd(seeded.contractId, teacherUid),
      );
      await openApp(tester, app(db, clock, asTeacher: false));
      await tapVisible(tester, find.text('Contratações').last);
      await tapVisible(tester, find.text('Tina Costa'));
      await tapVisible(tester, find.text('Confirmar encerramento'));
      // O diálogo avisa quantas aulas serão canceladas.
      expect(
        find.textContaining('1 aula futura confirmada será cancelada'),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Confirmar'),
        ),
      );
      expect(
        find.text('Contratação concluída. 1 aula futura foi cancelada.'),
        findsOneWidget,
      );
      final data = await lessonDoc(
        tester,
        db,
        seeded.contractId,
        seeded.lesson.id,
      );
      expect(data['status'], 'cancelled');
      expect(data['cancelledBy'], studentUid);
      expect(data['responseNote'], contractEndedReason);
      expect(
        await notificationTypes(tester, db, teacherUid),
        containsAll(['contractCompleted', 'proposalCancelled']),
      );

      // Professora: nada nas próximas, aula preservada no histórico.
      await openApp(tester, app(db, clock, asTeacher: true));
      await openAgenda(tester, asTeacher: true);
      expect(find.text('Próximas (0)'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
      expect(find.text('Cancelada'), findsOneWidget);
    },
  );

  testWidgets(
    'dados antigos: aula futura em contratação já encerrada é corrigida ao abrir',
    (tester) async {
      final db = await seededFirestore();
      final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
      // Como ficou em produção antes desta versão: contratação concluída
      // sem cancelar a aula confirmada.
      await real(
        tester,
        () => db.doc('contracts/${seeded.contractId}').update({
          'status': 'completed',
          'completedAt': Timestamp.now(),
        }),
      );
      final clock = TestClock(DateTime.now());
      await openApp(tester, app(db, clock, asTeacher: true));
      await openAgenda(tester, asTeacher: true);
      expect(find.text('Próximas (0)'), findsOneWidget);
      final data = await lessonDoc(
        tester,
        db,
        seeded.contractId,
        seeded.lesson.id,
      );
      expect(data['status'], 'cancelled');
      expect(data['cancelledBy'], teacherUid);
      expect(data['responseNote'], contractEndedReason);
      expect(
        await notificationTypes(tester, db, studentUid),
        contains('proposalCancelled'),
      );
    },
  );

  group('repositório', () {
    test(
      'encerrar cancela só as aulas futuras; passadas e propostas ficam',
      () async {
        final db = await seededFirestore();
        final repo = ContractsRepository(db);
        final id = await requestAndAccept(repo);
        final c = (await repo.watchContract(id).first)!;
        Future<String> lesson(DateTime start, {bool accept = true}) async {
          await repo.createProposal(
            c,
            teacherUid,
            ProposalInput(
              startAt: start,
              endAt: start.add(const Duration(hours: 1)),
            ),
          );
          final p = (await repo.watchProposals(id).first).values.firstWhere(
            (p) => p.startAt == start,
          );
          if (accept) {
            await repo.respondProposal(
              c,
              studentUid,
              p,
              ProposalStatus.accepted,
            );
          }
          return p.id;
        }

        final past = await lesson(hoursAhead(30));
        final pending = await lesson(hoursAhead(60), accept: false);
        final future = await lesson(hoursAhead(90));
        await repo.requestEnd(id, teacherUid);
        // No relógio do repositório, a primeira aula já aconteceu.
        final later = ContractsRepository(db, clock: () => hoursAhead(32));
        expect(await later.confirmEnd(id, studentUid), 1);
        final all = await repo.watchProposals(id).first;
        expect(all[future]!.status, ProposalStatus.cancelled);
        expect(all[pending]!.status, ProposalStatus.pending);
        expect(all[past]!.status, ProposalStatus.accepted);
        // Repetir a correção não grava de novo.
        final ended = (await repo.watchContract(id).first)!;
        expect(ended.status, ContractStatus.completed);
        expect(await later.cancelLessonsOfEndedContract(ended, studentUid), 0);
      },
    );

    test(
      'terceiros não cancelam aulas nem corrigem contratações alheias',
      () async {
        final db = await seededFirestore();
        final repo = ContractsRepository(db);
        final id = await requestAndAccept(repo);
        final c = (await repo.watchContract(id).first)!;
        final start = hoursAhead(30);
        await repo.createProposal(
          c,
          teacherUid,
          ProposalInput(
            startAt: start,
            endAt: start.add(const Duration(hours: 1)),
          ),
        );
        final p = (await repo.watchProposals(id).first).values.single;
        await repo.respondProposal(c, studentUid, p, ProposalStatus.accepted);
        final lesson = (await repo.watchProposals(id).first).values.single;
        await expectLater(
          repo.cancelLesson(c, 'bruno', lesson, ''),
          throwsA(isA<AppFailure>()),
        );
        expect(await repo.cancelLessonsOfEndedContract(c, 'bruno'), 0);
        expect(
          (await repo.watchProposals(id).first).values.single.status,
          ProposalStatus.accepted,
        );
      },
    );
  });
}
