import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/lessons/domain/lesson.dart';
import 'package:perto_prof/features/lessons/domain/lesson_ics.dart';
import 'package:perto_prof/features/lessons/domain/lesson_planning.dart';
import 'package:perto_prof/features/lessons/domain/teacher_stats.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'support/etapa_c.dart';
import 'support/interactions.dart';
import 'support/lessons.dart';

// Segunda-feira, 30/11/2026, 10h.
final monday = DateTime(2026, 11, 30, 10);

ScheduleProposal lessonAt(
  String id,
  DateTime start, {
  Duration length = const Duration(hours: 1),
  ProposalStatus status = ProposalStatus.accepted,
  String? url,
  TeachingMode? mode,
}) => ScheduleProposal(
  id: id,
  contractId: 'c1',
  studentId: 'ana',
  teacherId: 'tina',
  proposedBy: 'tina',
  startAt: start,
  endAt: start.add(length),
  status: status,
  version: 1,
  meetingUrl: url,
  mode: mode,
);

const mondayAfternoon = AvailabilitySlot(
  weekday: DateTime.monday,
  startMinute: 14 * 60,
  endMinute: 18 * 60,
);

void main() {
  group('repetição semanal', () {
    final base = lessonAt('base', DateTime(2026, 11, 30, 15));

    test('dias e semanas escolhidos, com prévia e alertas', () {
      final list = weeklyRepetition(
        base: base,
        weekdays: {DateTime.monday, DateTime.wednesday},
        startMinute: 15 * 60,
        endMinute: 16 * 60,
        weeks: 2,
        now: monday,
        availability: const [mondayAfternoon],
        busy: [lessonAt('outra', DateTime(2026, 12, 7, 15, 30))],
      );
      // Qua 02/12, Seg 07/12, Qua 09/12, Seg 14/12 (a aula-base não se repete).
      expect(list.map((c) => c.startAt.day), [2, 7, 9, 14]);
      // Quarta está fora da disponibilidade (só segunda à tarde).
      expect(list[0].outsideAvailability, isTrue);
      // Segunda 07/12 choca com outra aula.
      expect(list[1].conflict, isTrue);
      expect(list[3].ok, isTrue);
    });

    test('horários no passado ou inválidos são ignorados', () {
      expect(
        weeklyRepetition(
          base: base,
          weekdays: {DateTime.monday},
          startMinute: 16 * 60,
          endMinute: 15 * 60,
          weeks: 4,
          now: monday,
        ),
        isEmpty,
      );
      expect(
        weeklyRepetition(
          base: base,
          weekdays: {DateTime.monday},
          startMinute: 15 * 60,
          endMinute: 16 * 60,
          weeks: 2,
          now: DateTime(2026, 12, 10),
        ).map((c) => c.startAt.day),
        [14],
      );
    });
  });

  group('sugestões de horário do professor', () {
    test('dentro da disponibilidade, sem conflitos e com antecedência', () {
      final list = suggestFromAvailability(
        availability: const [mondayAfternoon],
        now: monday,
        busy: [lessonAt('ocupada', DateTime(2026, 11, 30, 14))],
      );
      expect(list, isNotEmpty);
      for (final s in list) {
        expect(s.start.weekday, DateTime.monday);
        expect(
          fitsAvailability(const [mondayAfternoon], s.start, s.end),
          isTrue,
        );
        expect(s.start.isAfter(monday.add(const Duration(hours: 1))), isTrue);
      }
      // Hoje das 14h às 15h está ocupado (14h30–15h30 também chocaria):
      // primeira sugestão às 15h.
      expect(list.first.start, DateTime(2026, 11, 30, 15));
    });

    test('sem disponibilidade cadastrada, sem sugestões', () {
      expect(
        suggestFromAvailability(availability: const [], now: monday),
        isEmpty,
      );
    });
  });

  test('arquivo .ics: UTC, link da reunião, escapes e linhas de até 75', () {
    final p = lessonAt(
      'aula1',
      DateTime.utc(2026, 12, 5, 17),
      url: 'https://meet.example.com/aula, sala',
      mode: TeachingMode.online,
    );
    final ics = buildLessonIcs(
      Lesson(proposal: p, state: LessonState.scheduled, uid: 'ana'),
      now: DateTime.utc(2026, 11, 28),
    );
    expect(ics, startsWith('BEGIN:VCALENDAR\r\n'));
    expect(ics, contains('DTSTART:20261205T170000Z'));
    expect(ics, contains('DTEND:20261205T180000Z'));
    expect(ics, contains('UID:aula1@pertoprof'));
    expect(ics, contains(r'LOCATION:https://meet.example.com/aula\, sala'));
    expect(ics, contains('TRIGGER:-PT30M'));
    for (final line in ics.split('\r\n')) {
      expect(line.length, lessThanOrEqualTo(75));
    }
  });

  test('resumo do professor calculado dos dados reais', () {
    final now = DateTime(2026, 12, 2, 12); // quarta-feira
    Contract contract(String student, ContractStatus status) => Contract(
      id: student,
      studentId: student,
      teacherId: 'tina',
      status: status,
      student: StudentSnapshot(name: student, city: '', state: ''),
      teacher: const TeacherSnapshot(publicName: 'Tina', city: '', state: ''),
    );
    final stats = TeacherStats.compute(
      lessons: [
        lessonAt('seg', DateTime(2026, 11, 30, 10)), // semana, realizada
        lessonAt('sex', DateTime(2026, 12, 4, 10)), // semana, futura
        lessonAt(
          'mes',
          DateTime(2026, 11, 10, 10),
          length: const Duration(minutes: 90),
        ),
        lessonAt(
          'cancelada',
          DateTime(2026, 12, 1, 10),
          status: ProposalStatus.cancelled,
        ),
        // Mesma aula na janela em tempo real, cancelada agora: não conta.
        lessonAt('sex2', DateTime(2026, 12, 3, 10)),
        lessonAt(
          'sex2',
          DateTime(2026, 12, 3, 10),
          status: ProposalStatus.cancelled,
        ),
      ],
      contracts: [
        contract('ana', ContractStatus.accepted),
        contract('bia', ContractStatus.accepted),
        contract('caio', ContractStatus.pending),
        contract('davi', ContractStatus.completed),
      ],
      now: now,
    );
    expect(stats.lessonsThisWeek, 2);
    expect(stats.hoursLast30Days, 2.5);
    expect(stats.activeStudents, 2);
    expect(stats.pendingRequests, 1);
  });

  testWidgets('chat: resposta rápida e indicador de mensagem lida', (
    tester,
  ) async {
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    final id = await real(tester, () => requestAndAccept(repo));
    final clock = TestClock(DateTime.now());

    // Aluna envia uma resposta rápida.
    await openApp(tester, app(db, clock, asTeacher: false));
    await tapVisible(tester, find.byTooltip('Conversar com Tina Costa'));
    await tapVisible(tester, find.text('Chego em 5 minutos.'));
    expect(find.text('Chego em 5 minutos.'), findsNWidgets(2)); // chip + balão
    expect(find.bySemanticsLabel(RegExp(r'\bEnviada\b')), findsOneWidget);

    // Professora abre o chat: a leitura é registrada uma única vez.
    await openApp(tester, app(db, clock, asTeacher: true));
    await tapVisible(tester, find.text('Contratações').last);
    await tapVisible(tester, find.text('Ana Silva'));
    await tapVisible(tester, find.text('Abrir conversa e horários'));
    Future<Timestamp?> teacherReadAt() async =>
        (await real(
              tester,
              () => db.doc('contracts/$id').get(),
            )).data()!['teacherReadAt']
            as Timestamp?;
    final first = await teacherReadAt();
    expect(first, isNotNull);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(await teacherReadAt(), first, reason: 'sem gravações repetidas');

    // A aluna vê a mensagem como lida.
    await openApp(tester, app(db, clock, asTeacher: false));
    await tapVisible(tester, find.byTooltip('Conversar com Tina Costa'));
    expect(find.bySemanticsLabel(RegExp(r'\bLida\b')), findsOneWidget);
  });

  testWidgets(
    'presença confirmada pela aluna aparece para a professora; .ics copiado',
    (tester) async {
      // Área de transferência simulada (no aparelho, é a do sistema).
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final db = await seededFirestore();
      final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
      final clock = TestClock(DateTime.now());
      await openApp(tester, app(db, clock, asTeacher: false));
      await tapVisible(tester, find.text('Perfil').last);
      await tapVisible(tester, find.text('Minhas aulas'));
      await tapVisible(
        tester,
        find.byKey(ValueKey('aula-${seeded.lesson.id}')),
      );
      expect(
        find.text('Tina Costa ainda não confirmou presença.'),
        findsOneWidget,
      );
      await tapVisible(
        tester,
        find.byKey(ValueKey('confirmar-presenca-${seeded.lesson.id}')),
      );
      expect(find.text('Você confirmou presença.'), findsOneWidget);
      // O aviso "Presença confirmada." some sozinho; antes disso cobre o fim
      // da tela, onde está o botão do calendário.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      // Fora da Web, o .ics é copiado (sem depender do Google Agenda).
      await tapVisible(
        tester,
        find.byKey(const ValueKey('adicionar-calendario')),
      );
      expect(find.textContaining('copiado'), findsOneWidget);
      expect(copied, contains('BEGIN:VCALENDAR'));
      expect(copied, contains('Aula PertoProf com Tina Costa'));

      final data = (await real(
        tester,
        () => db
            .doc('contracts/${seeded.contractId}/proposals/${seeded.lesson.id}')
            .get(),
      )).data()!;
      expect(data['studentConfirmedAt'], isNotNull);
      expect(data['status'], 'accepted');

      await openApp(tester, app(db, clock, asTeacher: true));
      await tapVisible(tester, find.text('Agenda').last);
      expect(find.text('Ana Silva confirmou presença.'), findsOneWidget);
    },
  );

  testWidgets('aluna repete a aula: propostas pendentes, um único aviso', (
    tester,
  ) async {
    final db = await seededFirestore();
    final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
    final clock = TestClock(DateTime.now());
    await openApp(tester, app(db, clock, asTeacher: false));
    await tapVisible(tester, find.text('Perfil').last);
    await tapVisible(tester, find.text('Minhas aulas'));
    await tapVisible(tester, find.byKey(ValueKey('aula-${seeded.lesson.id}')));
    await tapVisible(tester, find.byKey(const ValueKey('repetir-aula')));
    expect(find.text('Repetir aula semanalmente'), findsOneWidget);
    // Padrão: mesmo dia da semana, 4 semanas (sem disponibilidade cadastrada,
    // nenhum alerta de disponibilidade).
    expect(find.text('Enviar 4 propostas'), findsOneWidget);
    final before = await real(
      tester,
      () => db.collection('users/$teacherUid/notifications').get(),
    );
    await tapVisible(tester, find.byKey(const ValueKey('repetir-enviar')));
    expect(find.text('4 propostas enviadas ao professor.'), findsOneWidget);
    final proposals = await real(
      tester,
      () => ContractsRepository(db).watchProposals(seeded.contractId).first,
    );
    final pending = proposals.values.where(
      (p) => p.status == ProposalStatus.pending,
    );
    expect(pending, hasLength(4));
    expect(pending.every((p) => p.mode == TeachingMode.online), isTrue);
    expect(pending.every((p) => p.meetingUrl == meetUrl), isTrue);
    final after = await real(
      tester,
      () => db.collection('users/$teacherUid/notifications').get(),
    );
    expect(after.docs.length - before.docs.length, 1);
  });

  testWidgets('painel do professor mostra o resumo', (tester) async {
    final db = await seededFirestore();
    await confirmedLesson(tester, db, start: hoursAhead(30));
    final clock = TestClock(DateTime.now());
    await openApp(tester, app(db, clock, asTeacher: true));
    expect(find.text('Resumo'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('resumo-alunos')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('resumo-solicitacoes')),
        matching: find.text('0'),
      ),
      findsOneWidget,
    );
  });
}
