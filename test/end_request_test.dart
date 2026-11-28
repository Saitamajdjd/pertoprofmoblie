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

Future<List<String>> noticeTypes(FirebaseFirestore db, String uid) async => [
  for (final d in (await db.collection('users/$uid/notifications').get()).docs)
    d['type'] as String,
];

/// Aula confirmada em [start] na contratação [id] (proposta pela professora).
Future<String> lesson(
  ContractsRepository repo,
  String id,
  DateTime start,
) async {
  final c = (await repo.watchContract(id).first)!;
  await repo.createProposal(
    c,
    teacherUid,
    ProposalInput(startAt: start, endAt: start.add(const Duration(hours: 1))),
  );
  final p = (await repo.watchProposals(id).first).values.firstWhere(
    (p) => p.startAt == start,
  );
  await repo.respondProposal(c, studentUid, p, ProposalStatus.accepted);
  return p.id;
}

void main() {
  group('repositório', () {
    test(
      'pedido registra o prazo de 24 h; rejeitar avisa quem pediu',
      () async {
        final db = await seededFirestore();
        final repo = ContractsRepository(db);
        final id = await requestAndAccept(repo);
        await repo.requestEnd(id, teacherUid);
        final c = (await repo.watchContract(id).first)!;
        expect(c.endRequestedAt, isNotNull);
        expect(c.endDeadline, c.endRequestedAt!.add(const Duration(hours: 24)));

        await repo.clearEndRequest(id, studentUid); // aluna rejeita
        final after = (await repo.watchContract(id).first)!;
        expect(after.status, ContractStatus.accepted);
        expect(after.endRequestedBy, isNull);
        expect(after.endRequestedAt, isNull);
        expect(await noticeTypes(db, teacherUid), contains('endRejected'));

        // Quem pediu pode retirar o próprio pedido (sem aviso de rejeição).
        await repo.requestEnd(id, studentUid);
        await repo.clearEndRequest(id, studentUid);
        expect(
          (await noticeTypes(db, teacherUid)).where((t) => t == 'endRejected'),
          hasLength(1),
        );
      },
    );

    test('aceitar encerra na hora (resolução: aceito)', () async {
      final db = await seededFirestore();
      final repo = ContractsRepository(db);
      final id = await requestAndAccept(repo);
      await repo.requestEnd(id, teacherUid);
      await repo.confirmEnd(id, studentUid);
      final c = (await repo.watchContract(id).first)!;
      expect(c.status, ContractStatus.completed);
      expect(c.endResolution, EndResolution.accepted);
    });

    test(
      'sem resposta em 24 h: encerra, cancela aulas futuras e avisa as duas partes',
      () async {
        final db = await seededFirestore();
        final repo = ContractsRepository(db);
        final id = await requestAndAccept(repo);
        final early = await lesson(repo, id, hoursAhead(10));
        final future = await lesson(repo, id, hoursAhead(48));
        await repo.requestEnd(id, teacherUid);

        // Antes do prazo: nada acontece; rejeitar ainda é possível.
        final soon = ContractsRepository(db, clock: () => hoursAhead(23));
        expect(await soon.completeExpiredEndRequest(id, studentUid), isFalse);

        // Depois do prazo: rejeitar não é mais possível.
        final later = ContractsRepository(db, clock: () => hoursAhead(25));
        await expectLater(
          later.clearEndRequest(id, studentUid),
          throwsA(isA<AppFailure>()),
        );
        expect(await later.completeExpiredEndRequest(id, studentUid), isTrue);
        // Repetir não faz nada.
        expect(await later.completeExpiredEndRequest(id, teacherUid), isFalse);

        final c = (await repo.watchContract(id).first)!;
        expect(c.status, ContractStatus.completed);
        expect(c.endResolution, EndResolution.expired);
        final lessons = await repo.watchProposals(id).first;
        // Aula que já aconteceu (no relógio de 25 h) fica no histórico;
        // a futura é cancelada (sai das agendas e dos lembretes).
        expect(lessons[early]!.status, ProposalStatus.accepted);
        expect(lessons[future]!.status, ProposalStatus.cancelled);
        expect(lessons[future]!.responseNote, contractEndedReason);
        expect(
          (await db.doc('contractLocks/${studentUid}_$teacherUid').get())
              .exists,
          isFalse,
        );
        expect(await noticeTypes(db, studentUid), contains('endExpired'));
        expect(await noticeTypes(db, teacherUid), contains('endExpired'));
      },
    );
  });

  testWidgets('a outra parte vê o prazo e rejeita; quem pediu é avisado', (
    tester,
  ) async {
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    final id = await real(tester, () => requestAndAccept(repo));
    final clock = TestClock(DateTime.now());

    // Aluna pede o encerramento: o diálogo explica o prazo de 24 h.
    await openApp(tester, app(db, clock, asTeacher: false));
    await tapVisible(tester, find.text('Contratações').last);
    await tapVisible(tester, find.text('Tina Costa'));
    await tapVisible(tester, find.text('Encerrar contratação'));
    expect(
      find.textContaining('terá 24 horas para aceitar ou rejeitar'),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Pedir encerramento'),
      ),
    );
    expect(find.textContaining('tem até'), findsOneWidget);

    // Professora vê o prazo para responder e rejeita.
    await openApp(tester, app(db, clock, asTeacher: true));
    await tapVisible(tester, find.text('Contratações').last);
    await tapVisible(tester, find.text('Ana Silva'));
    expect(find.textContaining('Responda até'), findsOneWidget);
    await tapVisible(tester, find.text('Rejeitar e manter ativa'));
    expect(
      find.text('Pedido rejeitado: a contratação continua ativa.'),
      findsOneWidget,
    );
    final c = (await real(tester, () => repo.watchContract(id).first))!;
    expect(c.status, ContractStatus.accepted);
    expect(
      await real(tester, () => noticeTypes(db, studentUid)),
      contains('endRejected'),
    );
  });

  testWidgets('abrir o app após 24 h sem resposta encerra e limpa as agendas', (
    tester,
  ) async {
    final db = await seededFirestore();
    final seeded = await confirmedLesson(tester, db, start: hoursAhead(48));
    await real(
      tester,
      () => ContractsRepository(db).requestEnd(seeded.contractId, teacherUid),
    );
    // A aluna só abre o app 25 horas depois.
    final clock = TestClock(DateTime.now().add(const Duration(hours: 25)));
    await openApp(tester, app(db, clock, asTeacher: false));
    final c = (await real(
      tester,
      () => ContractsRepository(db).watchContract(seeded.contractId).first,
    ))!;
    expect(c.status, ContractStatus.completed);
    expect(c.endResolution, EndResolution.expired);

    await tapVisible(tester, find.text('Perfil').last);
    await tapVisible(tester, find.text('Minhas aulas'));
    expect(find.text('Próximas (0)'), findsOneWidget);
    // Sem lembretes da aula cancelada, mesmo no horário dela.
    await advanceTo(
      tester,
      clock,
      seeded.lesson.startAt.subtract(const Duration(minutes: 10)),
    );
    expect(banner, findsNothing);

    // Os dois foram avisados; o encerramento fica registrado.
    expect(
      await real(tester, () => noticeTypes(db, studentUid)),
      contains('endExpired'),
    );
    expect(
      await real(tester, () => noticeTypes(db, teacherUid)),
      contains('endExpired'),
    );
    await tapVisible(tester, find.byTooltip('Voltar'));
    await tapVisible(tester, find.text('Contratações').last);
    await tapVisible(tester, find.text('Tina Costa'));
    expect(
      find.byKey(const ValueKey('resolucao-encerramento')),
      findsOneWidget,
    );
  });
}
