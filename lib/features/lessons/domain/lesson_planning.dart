import '../../contracts/domain/schedule_proposal.dart';
import '../../profile/domain/availability_slot.dart';

/// Minutos desde 00:00 (horário local do aparelho).
int minuteOfDay(DateTime t) => t.hour * 60 + t.minute;

DateTime _at(DateTime day, int minute) =>
    DateTime(day.year, day.month, day.day, minute ~/ 60, minute % 60);

/// O intervalo cabe inteiro num período de disponibilidade do professor.
/// Sem disponibilidade cadastrada (perfis antigos), não há como conferir:
/// considera-se compatível e a decisão fica com o professor.
bool fitsAvailability(
  List<AvailabilitySlot> availability,
  DateTime start,
  DateTime end,
) {
  if (availability.isEmpty) return true;
  if (start.year != end.year ||
      start.month != end.month ||
      start.day != end.day) {
    return false;
  }
  final from = minuteOfDay(start), to = minuteOfDay(end);
  return availability.any(
    (s) =>
        s.weekday == start.weekday &&
        from >= s.startMinute &&
        to <= s.endMinute,
  );
}

bool _overlapsAny(
  Iterable<ScheduleProposal> busy,
  DateTime start,
  DateTime end, {
  String? ignore,
}) => busy.any(
  (l) =>
      l.id != ignore &&
      (l.status == ProposalStatus.accepted ||
          l.status == ProposalStatus.pending) &&
      l.overlaps(start, end),
);

/// Um horário da repetição semanal, com os alertas para a prévia.
class RepeatCandidate {
  const RepeatCandidate({
    required this.startAt,
    required this.endAt,
    required this.outsideAvailability,
    required this.conflict,
  });
  final DateTime startAt, endAt;

  /// Fora da disponibilidade cadastrada do professor.
  final bool outsideAvailability;

  /// Choca com outra aula (confirmada ou pendente) já conhecida.
  final bool conflict;

  bool get ok => !outsideAvailability && !conflict;
}

/// Horários da repetição semanal de [base]: nos dias da semana escolhidos
/// ([weekdays], ISO 1 = segunda), de [startMinute] a [endMinute], durante
/// [weeks] semanas a partir do dia seguinte à aula de referência.
List<RepeatCandidate> weeklyRepetition({
  required ScheduleProposal base,
  required Set<int> weekdays,
  required int startMinute,
  required int endMinute,
  required int weeks,
  required DateTime now,
  List<AvailabilitySlot> availability = const [],
  Iterable<ScheduleProposal> busy = const [],
}) {
  if (weekdays.isEmpty || weeks <= 0 || endMinute <= startMinute) {
    return const [];
  }
  final first = DateTime(
    base.startAt.year,
    base.startAt.month,
    base.startAt.day + 1,
  );
  final out = <RepeatCandidate>[];
  for (var d = 0; d < weeks * 7; d++) {
    final day = DateTime(first.year, first.month, first.day + d);
    if (!weekdays.contains(day.weekday)) continue;
    final start = _at(day, startMinute), end = _at(day, endMinute);
    if (!start.isAfter(now)) continue;
    out.add(
      RepeatCandidate(
        startAt: start,
        endAt: end,
        outsideAvailability: !fitsAvailability(availability, start, end),
        conflict: _overlapsAny(busy, start, end),
      ),
    );
  }
  return out;
}

/// Sugestões de horário para o professor: começos de [duration] dentro da
/// disponibilidade cadastrada nos próximos [days] dias, em passos de 30
/// minutos, sem chocar com aulas confirmadas ou pendentes. O professor pode
/// editar a sugestão; nada é confirmado automaticamente.
List<({DateTime start, DateTime end})> suggestFromAvailability({
  required List<AvailabilitySlot> availability,
  required DateTime now,
  Iterable<ScheduleProposal> busy = const [],
  Duration duration = const Duration(hours: 1),
  int days = 14,
  int limit = 6,
}) {
  final out = <({DateTime start, DateTime end})>[];
  final today = DateTime(now.year, now.month, now.day);
  for (var d = 0; d <= days && out.length < limit; d++) {
    final day = DateTime(today.year, today.month, today.day + d);
    final slots = availability.where((s) => s.weekday == day.weekday).toList()
      ..sort();
    for (final slot in slots) {
      for (
        var m = slot.startMinute;
        m + duration.inMinutes <= slot.endMinute && out.length < limit;
        m += 30
      ) {
        final start = _at(day, m);
        final end = start.add(duration);
        // Antecedência mínima de 1 hora para a outra parte responder.
        if (start.isBefore(now.add(const Duration(hours: 1)))) continue;
        if (_overlapsAny(busy, start, end)) continue;
        out.add((start: start, end: end));
        break; // uma sugestão por período, para variar dias e turnos
      }
    }
  }
  return out;
}
