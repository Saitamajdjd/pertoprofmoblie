import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';

import '../../contracts/domain/contract.dart';
import '../../contracts/domain/schedule_proposal.dart';
import '../../profile/domain/teacher_profile.dart';

/// Situação de uma aula na agenda. Só aulas confirmadas e canceladas são
/// aulas; propostas pendentes, recusadas ou em alteração ficam no chat.
///
/// "Concluída" é calculada pelo horário (fim no passado), sem gravar nada:
/// assim a aula sai das próximas aulas no horário certo mesmo que ninguém
/// abra o app, e o registro original continua intacto no Firestore.
enum LessonState {
  scheduled(Icons.event_rounded),
  inProgress(Icons.play_circle_outline_rounded),
  completed(Icons.task_alt_rounded),
  cancelled(Icons.event_busy_rounded);

  const LessonState(this.icon);
  final IconData icon;

  String get label => switch (this) {
    scheduled => strings.lessonStateScheduled,
    inProgress => strings.lessonStateInProgress,
    completed => strings.lessonStateCompleted,
    cancelled => strings.lessonStateCancelled,
  };

  bool get isUpcoming => this == scheduled || this == inProgress;
}

LessonState? lessonStateAt(ScheduleProposal p, DateTime now) =>
    switch (p.status) {
      ProposalStatus.accepted =>
        now.isBefore(p.startAt)
            ? LessonState.scheduled
            : now.isBefore(p.endAt)
            ? LessonState.inProgress
            : LessonState.completed,
      ProposalStatus.cancelled => LessonState.cancelled,
      _ => null,
    };

/// Aula com os dados da contratação necessários para exibi-la.
class Lesson {
  const Lesson({
    required this.proposal,
    required this.state,
    required this.uid,
    this.contract,
  });

  final ScheduleProposal proposal;
  final LessonState state;

  /// Usuário que está vendo a aula.
  final String uid;

  /// Pode faltar se a contratação for muito antiga (fora da lista recente).
  final Contract? contract;

  String get id => proposal.id;
  String get contractId => proposal.contractId;
  DateTime get startAt => proposal.startAt;
  DateTime get endAt => proposal.endAt;
  String? get meetingUrl => proposal.meetingUrl;
  TeachingMode? get mode => proposal.effectiveMode;
  bool get asTeacher => uid == proposal.teacherId;

  /// Nome do outro participante (professor para o aluno e vice-versa).
  String get otherName {
    final c = contract;
    if (c == null) return otherRole;
    return asTeacher ? c.student.name : c.teacher.publicName;
  }

  String get otherRole => asTeacher ? strings.roleStudent : strings.roleTeacher;

  /// Quem cancelou, do ponto de vista de quem vê.
  String? get cancelledByLabel {
    final by = proposal.cancelledBy;
    if (by == null) return null;
    if (by == uid) return strings.youLower;
    return otherName;
  }
}

/// Próximas aulas (mais cedo primeiro) e histórico (mais recentes primeiro).
class LessonAgenda {
  const LessonAgenda({
    this.upcoming = const [],
    this.history = const [],
    this.offlineSince,
  });
  final List<Lesson> upcoming, history;

  /// Preenchido quando a agenda vem da cópia salva no aparelho (sem
  /// conexão): horário em que ela foi salva. Dados possivelmente desatualizados.
  final DateTime? offlineSince;

  factory LessonAgenda.build(
    Iterable<ScheduleProposal> proposals, {
    required String uid,
    required DateTime now,
    Map<String, Contract> contracts = const {},
    DateTime? offlineSince,
  }) {
    final upcoming = <Lesson>[], history = <Lesson>[];
    for (final p in proposals) {
      final state = lessonStateAt(p, now);
      if (state == null) continue;
      final lesson = Lesson(
        proposal: p,
        state: state,
        uid: uid,
        contract: contracts[p.contractId],
      );
      (state.isUpcoming ? upcoming : history).add(lesson);
    }
    upcoming.sort((a, b) => a.startAt.compareTo(b.startAt));
    history.sort((a, b) => b.startAt.compareTo(a.startAt));
    return LessonAgenda(
      upcoming: upcoming,
      history: history,
      offlineSince: offlineSince,
    );
  }
}

enum ReminderKind {
  /// 30 minutos antes do início.
  soon,

  /// No horário de início.
  starting,
}

const reminderLead = Duration(minutes: 30);

/// Lembrete de uma aula confirmada. A chave inclui o horário de início: se a
/// aula for remarcada, os lembretes antigos deixam de existir e novos são
/// gerados; se for cancelada, nenhum lembrete é gerado.
class LessonReminder {
  const LessonReminder(this.lesson, this.kind);
  final Lesson lesson;
  final ReminderKind kind;

  String get key =>
      '${lesson.id}@${lesson.startAt.millisecondsSinceEpoch}:${kind.name}';

  DateTime get triggerAt => switch (kind) {
    ReminderKind.soon => lesson.startAt.subtract(reminderLead),
    ReminderKind.starting => lesson.startAt,
  };

  String get title => switch (kind) {
    ReminderKind.soon => strings.reminderSoon,
    ReminderKind.starting => strings.reminderStarting,
  };
}

/// Lembretes em vigor agora. O de "30 minutos" vale até o início; o de
/// "começando", até o fim da aula. Aulas canceladas ou encerradas não geram
/// lembretes, então avisos pendentes somem sozinhos.
List<LessonReminder> dueReminders(Iterable<Lesson> lessons, DateTime now) {
  final due = <LessonReminder>[];
  for (final lesson in lessons) {
    if (lesson.proposal.status != ProposalStatus.accepted) continue;
    final soon = LessonReminder(lesson, ReminderKind.soon);
    if (!now.isBefore(soon.triggerAt) && now.isBefore(lesson.startAt)) {
      due.add(soon);
    } else if (!now.isBefore(lesson.startAt) && now.isBefore(lesson.endAt)) {
      due.add(LessonReminder(lesson, ReminderKind.starting));
    }
  }
  due.sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
  return due;
}
