import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/lessons/application/lessons_providers.dart';
import 'package:perto_prof/features/lessons/data/reminder_log.dart';
import 'package:perto_prof/features/lessons/domain/lesson.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';

final start = DateTime(2026, 12, 5, 14);
final end = DateTime(2026, 12, 5, 15);

ScheduleProposal proposal(
  String id, {
  DateTime? startAt,
  DateTime? endAt,
  ProposalStatus status = ProposalStatus.accepted,
  String? cancelledBy,
  TeachingMode? mode,
  String? meetingUrl,
}) => ScheduleProposal(
  id: id,
  contractId: 'c1',
  studentId: 'ana',
  teacherId: 'tina',
  proposedBy: 'tina',
  startAt: startAt ?? start,
  endAt: endAt ?? end,
  status: status,
  version: 1,
  cancelledBy: cancelledBy,
  mode: mode,
  meetingUrl: meetingUrl,
);

Lesson lesson(ScheduleProposal p, DateTime now, {String uid = 'ana'}) =>
    Lesson(proposal: p, state: lessonStateAt(p, now)!, uid: uid);

void main() {
  group('situação da aula pelo horário', () {
    test('agendada, em andamento e concluída no horário de término', () {
      final p = proposal('a');
      expect(
        lessonStateAt(p, start.subtract(const Duration(minutes: 1))),
        LessonState.scheduled,
      );
      expect(lessonStateAt(p, start), LessonState.inProgress);
      expect(
        lessonStateAt(p, end.subtract(const Duration(seconds: 1))),
        LessonState.inProgress,
      );
      expect(lessonStateAt(p, end), LessonState.completed);
    });

    test('cancelada continua cancelada; propostas não são aulas', () {
      expect(
        lessonStateAt(proposal('c', status: ProposalStatus.cancelled), end),
        LessonState.cancelled,
      );
      for (final status in [
        ProposalStatus.pending,
        ProposalStatus.declined,
        ProposalStatus.changeRequested,
      ]) {
        expect(lessonStateAt(proposal('p', status: status), start), isNull);
      }
    });

    test('agenda separa próximas (mais cedo primeiro) e histórico', () {
      final now = DateTime(2026, 12, 5, 14, 30);
      final agenda = LessonAgenda.build(
        [
          proposal(
            'amanha',
            startAt: DateTime(2026, 12, 6, 9),
            endAt: DateTime(2026, 12, 6, 10),
          ),
          proposal('agora'), // 14h–15h, em andamento
          proposal(
            'ontem',
            startAt: DateTime(2026, 12, 4, 9),
            endAt: DateTime(2026, 12, 4, 10),
          ),
          proposal(
            'cancelada',
            startAt: DateTime(2026, 12, 7, 9),
            endAt: DateTime(2026, 12, 7, 10),
            status: ProposalStatus.cancelled,
          ),
          proposal('pendente', status: ProposalStatus.pending),
        ],
        uid: 'ana',
        now: now,
      );
      expect(agenda.upcoming.map((l) => l.id), ['agora', 'amanha']);
      expect(agenda.upcoming.first.state, LessonState.inProgress);
      // Cancelada vai ao histórico mesmo sendo no futuro; nada é descartado.
      expect(agenda.history.map((l) => l.id), ['cancelada', 'ontem']);
      expect(agenda.history.last.state, LessonState.completed);
    });

    test('modalidade: informada ou deduzida do link em aulas antigas', () {
      expect(
        proposal('a', mode: TeachingMode.inPerson).effectiveMode,
        TeachingMode.inPerson,
      );
      expect(
        proposal('b', meetingUrl: 'https://meet.example.com/x').effectiveMode,
        TeachingMode.online,
      );
      expect(proposal('c').effectiveMode, isNull);
    });

    test('quem cancelou, do ponto de vista de cada um', () {
      final p = proposal(
        'c',
        status: ProposalStatus.cancelled,
        cancelledBy: 'tina',
      );
      expect(lesson(p, start, uid: 'tina').cancelledByLabel, 'você');
      expect(lesson(p, start).cancelledByLabel, 'Professor');
    });
  });

  group('lembretes', () {
    final p = proposal('a');
    List<LessonReminder> at(DateTime now, [ScheduleProposal? other]) =>
        dueReminders([lesson(other ?? p, now)], now);

    test('nenhum antes de 30 minutos do início', () {
      expect(at(start.subtract(const Duration(minutes: 31))), isEmpty);
    });

    test('30 minutos antes: "começa em 30 minutos" até o início', () {
      for (final minutes in [30, 10, 1]) {
        final due = at(start.subtract(Duration(minutes: minutes)));
        expect(due.single.kind, ReminderKind.soon, reason: '$minutes min');
        expect(due.single.title, 'Sua aula começa em 30 minutos');
      }
    });

    test('no horário de início: "está começando" até o fim', () {
      expect(at(start).single.kind, ReminderKind.starting);
      expect(at(start).single.title, 'Sua aula está começando');
      expect(
        at(end.subtract(const Duration(minutes: 1))).single.kind,
        ReminderKind.starting,
      );
      expect(at(end), isEmpty);
    });

    test('aula cancelada não gera lembretes', () {
      final cancelled = proposal('a', status: ProposalStatus.cancelled);
      expect(
        dueReminders([
          Lesson(proposal: cancelled, state: LessonState.cancelled, uid: 'ana'),
        ], start),
        isEmpty,
      );
    });

    test('remarcar muda a chave: lembretes antigos não valem mais', () {
      final before = at(start.subtract(const Duration(minutes: 5))).single;
      final moved = proposal(
        'a',
        startAt: start.add(const Duration(hours: 2)),
        endAt: end.add(const Duration(hours: 2)),
      );
      final after = at(
        moved.startAt.subtract(const Duration(minutes: 5)),
        moved,
      ).single;
      expect(after.key, isNot(before.key));
      // No horário antigo, a aula remarcada não tem lembrete.
      expect(at(start.subtract(const Duration(minutes: 5)), moved), isEmpty);
    });

    test('chaves antigas são descartadas do registro do aparelho', () {
      final recent = LessonReminder(lesson(p, start), ReminderKind.soon).key;
      final old = LessonReminder(
        lesson(
          proposal(
            'velha',
            startAt: start.subtract(const Duration(days: 5)),
            endAt: end.subtract(const Duration(days: 5)),
          ),
          start,
        ),
        ReminderKind.soon,
      ).key;
      expect(pruneReminderKeys({recent, old, 'invalida'}, start), {
        recent,
        'invalida',
      });
    });

    test('lembrete exibido fica registrado e não é gravado de novo', () async {
      final log = MemoryReminderLog()..saved = {'x@1:soon'};
      final container = ProviderContainer(
        overrides: [
          reminderLogProvider.overrideWithValue(log),
          clockProvider.overrideWithValue(() => start),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(shownRemindersProvider), isNull);
      await Future<void>.delayed(Duration.zero);
      // "x@1" (aula de 1970) é antiga e sai na próxima gravação.
      expect(container.read(shownRemindersProvider), {'x@1:soon'});
      final notifier = container.read(shownRemindersProvider.notifier);
      notifier.markShown(['a@1:soon']);
      expect(log.saves, 1);
      notifier.markShown(['a@1:soon']);
      expect(log.saves, 1);
      expect(log.saved, isEmpty); // ambas são de 1970: descartadas
      final key = LessonReminder(lesson(p, start), ReminderKind.soon).key;
      notifier.markShown([key]);
      notifier.markShown([key]);
      expect(log.saves, 2);
      expect(log.saved, {key});
    });
  });
}
