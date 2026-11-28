import 'package:firebase_core/firebase_core.dart';
import 'package:perto_prof/features/lessons/application/lessons_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/text/formatters.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/lessons/data/reminder_log.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'support/etapa_c.dart';
import 'support/interactions.dart';

import 'support/lessons.dart';

void main() {
  testWidgets('aluna recebe lembrete 30 min antes e no início, sem duplicar', (
    tester,
  ) async {
    final db = await seededFirestore();
    final start = hoursAhead(3);
    final seeded = await confirmedLesson(tester, db, start: start);
    final clock = TestClock(start.subtract(const Duration(hours: 1)));
    final log = MemoryReminderLog();
    final opened = <Uri>[];
    await openApp(
      tester,
      app(db, clock, asTeacher: false, log: log, opened: opened),
    );
    expect(banner, findsNothing);

    // 30 minutos antes.
    await advanceTo(tester, clock, start.subtract(const Duration(minutes: 30)));
    expect(banner, findsOneWidget);
    final inBanner = find.descendant(of: banner, matching: find.byType(Text));
    String texts() =>
        tester.widgetList<Text>(inBanner).map((t) => t.data ?? '').join(' | ');
    expect(texts(), contains('Sua aula começa em 30 minutos'));
    expect(texts(), contains('Professor: Tina Costa'));
    expect(texts(), contains(when(seeded.lesson)));
    expect(texts(), contains('Link: $meetUrl'));
    expect(log.saved, hasLength(1));

    // Nova verificação no mesmo intervalo: não repete o aviso.
    await advanceTo(tester, clock, start.subtract(const Duration(minutes: 10)));
    expect(banner, findsOneWidget);
    expect(log.saves, 1);

    // Fechar o aviso (não cancela a aula) e reabrir o app antes do início:
    // não reaparece.
    await tapVisible(tester, find.text('Fechar aviso'));
    expect(banner, findsNothing);
    await openApp(
      tester,
      app(db, clock, asTeacher: false, log: log, opened: opened),
    );
    expect(banner, findsNothing);
    // Mas continua nos Avisos enquanto vale.
    await tapVisible(tester, find.text('Avisos').last);
    expect(find.text('Lembretes de aula'), findsOneWidget);
    await tapVisible(tester, find.text('Início').last);

    // No horário de início: novo lembrete, com ação para entrar na reunião.
    await advanceTo(tester, clock, start);
    expect(banner, findsOneWidget);
    expect(texts(), contains('Sua aula está começando'));
    await tapVisible(
      tester,
      find.descendant(of: banner, matching: find.text('Entrar na reunião')),
    );
    expect(opened, [Uri.parse(meetUrl)]);
    expect(banner, findsNothing);
    expect(log.saved, hasLength(2));

    // Depois do fim: nenhum lembrete.
    await advanceTo(tester, clock, start.add(const Duration(hours: 1)));
    expect(banner, findsNothing);
    expect(log.saves, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('professora também recebe os dois lembretes da aula', (
    tester,
  ) async {
    final db = await seededFirestore();
    final start = hoursAhead(3);
    final seeded = await confirmedLesson(tester, db, start: start);
    final clock = TestClock(start.subtract(const Duration(minutes: 20)));
    await openApp(tester, app(db, clock, asTeacher: true));
    // Abriu o app já dentro dos 30 minutos: o lembrete aparece na hora.
    expect(banner, findsOneWidget);
    expect(
      find.descendant(of: banner, matching: find.text('Aluno: Ana Silva')),
      findsOneWidget,
    );
    await tapVisible(
      tester,
      find.descendant(of: banner, matching: find.text('Ver aula')),
    );
    expect(find.text('Detalhes da aula'), findsOneWidget);
    expect(find.text(formatLongDate(seeded.lesson.startAt)), findsOneWidget);
    expect(find.byKey(const ValueKey('entrar-reuniao')), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Voltar'));
    await advanceTo(tester, clock, start.add(const Duration(minutes: 1)));
    expect(
      find.descendant(
        of: banner,
        matching: find.text('Sua aula está começando'),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'aluna cancela: confirmação, registro, aviso à professora e fim dos lembretes',
    (tester) async {
      final db = await seededFirestore();
      final start = hoursAhead(4);
      final seeded = await confirmedLesson(tester, db, start: start);
      final clock = TestClock(start.subtract(const Duration(hours: 2)));
      await openApp(tester, app(db, clock, asTeacher: false));

      // Início → próximas aulas → detalhes → cancelar.
      expect(find.text('Próximas aulas'), findsOneWidget);
      await tapVisible(tester, find.text(when(seeded.lesson)));
      final cancel = find.byKey(ValueKey('cancelar-aula-${seeded.lesson.id}'));
      await tapVisible(tester, cancel);
      expect(find.text('Cancelar aula?'), findsOneWidget);
      // Desistir não cancela.
      await tapVisible(
        tester,
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            )
            .first,
      );
      expect(cancel, findsOneWidget);
      await tapVisible(tester, cancel);
      await confirmCancel(tester); // motivo opcional: em branco
      expect(
        find.text(
          'Aula cancelada. A outra parte foi avisada e a aula ficou no histórico.',
        ),
        findsOneWidget,
      );
      expect(find.text('Cancelada'), findsOneWidget);
      expect(find.textContaining('Cancelada por você em'), findsOneWidget);

      // Registro preservado, com autor e data do cancelamento.
      final doc = await real(
        tester,
        () => db
            .doc('contracts/${seeded.contractId}/proposals/${seeded.lesson.id}')
            .get(),
      );
      expect(doc.exists, isTrue);
      expect(doc['status'], 'cancelled');
      expect(doc['cancelledBy'], studentUid);
      expect(doc['cancelledAt'], isNotNull);
      expect(doc['startAt'], isNotNull);

      // Professora avisada.
      final notifications = await real(
        tester,
        () => db.collection('users/$teacherUid/notifications').get(),
      );
      expect(
        notifications.docs.where((d) => d['type'] == 'proposalCancelled'),
        hasLength(1),
      );

      // Lembretes futuros cancelados.
      await tapVisible(tester, find.byTooltip('Voltar'));
      await advanceTo(
        tester,
        clock,
        start.subtract(const Duration(minutes: 29)),
      );
      expect(banner, findsNothing);
      await advanceTo(tester, clock, start);
      expect(banner, findsNothing);

      // Fica no histórico da agenda.
      await tapVisible(tester, find.byKey(const ValueKey('abrir-agenda')));
      expect(find.text('Nenhuma aula agendada'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
      expect(find.text('Cancelada'), findsOneWidget);
      expect(find.text('Cancelada por você'), findsOneWidget);

      // A professora vê o aviso, quem cancelou e quando.
      await openApp(tester, app(db, clock, asTeacher: true));
      await tapVisible(tester, find.text('Avisos').last);
      await tapVisible(tester, find.text('Aula cancelada'));
      expect(find.text('Detalhes da aula'), findsOneWidget);
      expect(find.textContaining('Cancelada por Ana Silva em'), findsOneWidget);
      expect(banner, findsNothing);
    },
  );

  testWidgets('professora cancela com motivo; aluna é avisada', (tester) async {
    final db = await seededFirestore();
    final start = hoursAhead(5);
    final seeded = await confirmedLesson(tester, db, start: start);
    final clock = TestClock(start.subtract(const Duration(hours: 3)));
    await openApp(tester, app(db, clock, asTeacher: true));
    await tapVisible(tester, find.text('Agenda').last);
    expect(find.text('Agenda de aulas'), findsOneWidget);
    await tapVisible(tester, find.byKey(ValueKey('aula-${seeded.lesson.id}')));
    await tapVisible(
      tester,
      find.byKey(ValueKey('cancelar-aula-${seeded.lesson.id}')),
    );
    await confirmCancel(tester, reason: 'Imprevisto de saúde');
    expect(find.text('Motivo: Imprevisto de saúde'), findsOneWidget);
    expect(find.textContaining('Cancelada por você em'), findsOneWidget);
    final doc = await real(
      tester,
      () => db
          .doc('contracts/${seeded.contractId}/proposals/${seeded.lesson.id}')
          .get(),
    );
    expect(doc['cancelledBy'], teacherUid);
    expect(doc['responseNote'], 'Imprevisto de saúde');

    await openApp(tester, app(db, clock, asTeacher: false));
    await tapVisible(tester, find.text('Avisos').last);
    await tapVisible(tester, find.text('Aula cancelada'));
    expect(find.textContaining('Cancelada por Tina Costa em'), findsOneWidget);
    expect(find.text('Motivo: Imprevisto de saúde'), findsOneWidget);
  });

  testWidgets('cancelar com o lembrete aberto fecha o aviso pendente', (
    tester,
  ) async {
    final db = await seededFirestore();
    final start = hoursAhead(3);
    final seeded = await confirmedLesson(tester, db, start: start);
    final clock = TestClock(start.subtract(const Duration(minutes: 15)));
    await openApp(tester, app(db, clock, asTeacher: false));
    expect(banner, findsOneWidget);
    // A professora cancela em outro aparelho.
    await real(tester, () async {
      final repo = ContractsRepository(db);
      final c = (await repo.watchContract(seeded.contractId).first)!;
      await repo.cancelLesson(c, teacherUid, seeded.lesson, '');
    });
    await tester.pumpAndSettle();
    expect(banner, findsNothing);
  });

  testWidgets(
    'agenda: próximas aulas, conclusão no término e dados preservados',
    (tester) async {
      final db = await seededFirestore();
      final start = hoursAhead(6);
      final seeded = await confirmedLesson(tester, db, start: start);
      final clock = TestClock(start.subtract(const Duration(hours: 5)));
      await openApp(tester, app(db, clock, asTeacher: false));
      await tapVisible(tester, find.text('Perfil').last);
      await tapVisible(tester, find.text('Minhas aulas'));

      // Próximas: dia, mês, ano, horários, participante, modalidade, link, estado.
      final p = seeded.lesson;
      expect(find.text('Próximas (1)'), findsOneWidget);
      expect(find.text(formatLongDate(p.startAt)), findsOneWidget);
      expect(find.textContaining('${p.startAt.year}'), findsWidgets);
      expect(
        find.text('${formatTime(p.startAt)} às ${formatTime(p.endAt)}'),
        findsOneWidget,
      );
      expect(find.text('Professor: Tina Costa'), findsOneWidget);
      expect(find.byKey(const ValueKey('modalidade-online')), findsOneWidget);
      expect(find.text('Online'), findsOneWidget);
      expect(find.textContaining(meetUrl), findsOneWidget);
      expect(find.text('Agendada'), findsOneWidget);

      // Durante a aula.
      await advanceTo(tester, clock, start.add(const Duration(minutes: 5)));
      expect(find.text('Em andamento'), findsOneWidget);

      // No término, sai das próximas sozinha e vai ao histórico como concluída.
      await advanceTo(tester, clock, p.endAt);
      expect(find.text('Próximas (0)'), findsOneWidget);
      expect(find.text('Nenhuma aula agendada'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
      expect(find.text('Concluída'), findsOneWidget);
      expect(find.text('Professor: Tina Costa'), findsOneWidget);

      // Nada foi apagado ou alterado no Firestore.
      final doc = await real(
        tester,
        () => db.doc('contracts/${seeded.contractId}/proposals/${p.id}').get(),
      );
      expect(doc['status'], 'accepted');
      expect(doc['mode'], 'online');

      // A contratação segue ativa e o encerramento libera as avaliações. A
      // aula já terminou (no relógio do app), então não é cancelada.
      final contract = await real(tester, () async {
        final repo = ContractsRepository(db, clock: clock.call);
        await repo.requestEnd(seeded.contractId, studentUid);
        await repo.confirmEnd(seeded.contractId, teacherUid);
        return (await repo.watchContract(seeded.contractId).first)!;
      });
      expect(contract.status, ContractStatus.completed);
      await tester.pumpAndSettle();
      expect(find.text('Concluída'), findsOneWidget);
    },
  );

  testWidgets('aula presencial aparece com a modalidade em verde', (
    tester,
  ) async {
    final db = await seededFirestore();
    final start = hoursAhead(6);
    await confirmedLesson(
      tester,
      db,
      start: start,
      url: null,
      mode: TeachingMode.inPerson,
    );
    final clock = TestClock(start.subtract(const Duration(hours: 1)));
    await openApp(tester, app(db, clock, asTeacher: true));
    await tapVisible(tester, find.text('Agenda').last);
    expect(find.byKey(const ValueKey('modalidade-inPerson')), findsOneWidget);
    expect(find.text('Presencial'), findsOneWidget);
    expect(find.text('Aluno: Ana Silva'), findsOneWidget);
  });

  testWidgets('agenda com índice em construção: "Tentar novamente" recarrega', (
    tester,
  ) async {
    final db = await seededFirestore();
    final clock = TestClock(DateTime.now());
    var calls = 0;
    var indexReady = false;
    await openApp(
      tester,
      sessionApp(
        db,
        asTeacher: true,
        extra: [
          clockProvider.overrideWithValue(clock.call),
          myLessonsProvider.overrideWith((ref) {
            calls++;
            return !indexReady
                ? Stream.error(
                    FirebaseException(
                      plugin: 'cloud_firestore',
                      code: 'failed-precondition',
                    ),
                  )
                : Stream.value(const <ScheduleProposal>[]);
          }),
        ],
      ),
    );
    await tapVisible(tester, find.text('Agenda').last);
    // O Riverpod tenta de novo sozinho algumas vezes antes de mostrar o erro.
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar a agenda'), findsOneWidget);
    expect(
      find.text(
        'A busca está sendo preparada pelo servidor. Tente novamente em alguns minutos.',
      ),
      findsOneWidget,
    );
    // Índice pronto: o botão recarrega sem reiniciar o app.
    indexReady = true;
    final before = calls;
    await tapVisible(
      tester,
      find.byKey(const ValueKey('agenda-tentar-novamente')),
    );
    expect(find.text('Nenhuma aula agendada'), findsOneWidget);
    expect(calls, before + 1);
  });

  testWidgets('agenda e detalhes sem overflow em 320 px com texto ampliado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = await seededFirestore();
    final start = hoursAhead(3);
    final seeded = await confirmedLesson(tester, db, start: start);
    final clock = TestClock(start.subtract(const Duration(minutes: 10)));
    await openApp(tester, app(db, clock, asTeacher: false));
    expect(banner, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.byKey(const ValueKey('abrir-agenda')));
    expect(tester.takeException(), isNull);
    // Com texto em 200%, o cartão é mais alto que a tela: toca na data.
    await tapVisible(
      tester,
      find.descendant(
        of: find.byKey(ValueKey('aula-${seeded.lesson.id}')),
        matching: find.text(formatLongDate(seeded.lesson.startAt)),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Detalhes da aula'), findsOneWidget);
  });
}
