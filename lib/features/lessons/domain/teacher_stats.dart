import '../../contracts/domain/contract.dart';
import '../../contracts/domain/schedule_proposal.dart';

/// Resumo do painel do professor, calculado a partir dos dados reais.
class TeacherStats {
  const TeacherStats({
    required this.lessonsThisWeek,
    required this.hoursLast30Days,
    required this.activeStudents,
    required this.pendingRequests,
  });

  /// Aulas confirmadas (não canceladas) de segunda a domingo desta semana.
  final int lessonsThisWeek;

  /// Horas de aulas já realizadas (confirmadas e terminadas) em 30 dias.
  final double hoursLast30Days;

  /// Alunos com contratação ativa (distintos).
  final int activeStudents;

  /// Solicitações aguardando resposta.
  final int pendingRequests;

  /// Início do período consultado: o que vier antes entre a segunda-feira
  /// desta semana e 30 dias atrás.
  static DateTime periodStart(DateTime now) {
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final month = now.subtract(const Duration(days: 30));
    return monday.isBefore(month) ? monday : month;
  }

  factory TeacherStats.compute({
    required Iterable<ScheduleProposal> lessons,
    required Iterable<Contract> contracts,
    required DateTime now,
  }) {
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    final monthAgo = now.subtract(const Duration(days: 30));
    // Uma versão por aula (a última da lista vence: a da janela em tempo
    // real), e só então o filtro: aula cancelada agora deixa de contar.
    final confirmed = {
      for (final l in lessons) l.id: l,
    }.values.where((l) => l.status == ProposalStatus.accepted).toList();
    return TeacherStats(
      lessonsThisWeek: confirmed
          .where(
            (l) =>
                !l.startAt.isBefore(monday) && l.startAt.isBefore(nextMonday),
          )
          .length,
      hoursLast30Days: confirmed
          .where((l) => !l.endAt.isAfter(now) && !l.startAt.isBefore(monthAgo))
          .fold(
            0.0,
            (sum, l) => sum + l.endAt.difference(l.startAt).inMinutes / 60,
          ),
      activeStudents: {
        for (final c in contracts)
          if (c.status == ContractStatus.accepted) c.studentId,
      }.length,
      pendingRequests: contracts
          .where((c) => c.status == ContractStatus.pending)
          .length,
    );
  }
}
