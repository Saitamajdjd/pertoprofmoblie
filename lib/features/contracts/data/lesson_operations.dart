part of 'contracts_repository.dart';

/// Limite da janela em tempo real da agenda (aulas a partir de `since`).
const lessonWindowLimit = 200;

/// Aulas por página do histórico.
const lessonHistoryPageSize = 50;

/// Uma página do histórico de aulas (paginação por cursor do Firestore).
class LessonPage {
  const LessonPage({
    required this.lessons,
    required this.cursor,
    required this.hasMore,
  });

  /// Documentos da página na ordem da consulta (mais recentes primeiro),
  /// incluindo propostas que não são aulas (a tela filtra pelo estado).
  final List<ScheduleProposal> lessons;

  /// Último documento lido: a próxima página começa depois dele.
  final DocumentSnapshot<Map<String, dynamic>>? cursor;
  final bool hasMore;
}

/// Agenda (aluno e professor) e cancelamento de aulas.
///
/// Aluno e professor consultam o **mesmo** documento de cada aula
/// (`contracts/{id}/proposals/{id}`, collection group filtrado pelo próprio
/// id). Cancelar altera esse documento, então as duas agendas mudam juntas,
/// em tempo real.
mixin _LessonOperations on _ContractsBase {
  Query<Map<String, dynamic>> _myLessons(String uid, bool asTeacher) => _db
      .collectionGroup(Subcollections.proposals)
      .where(
        asTeacher ? CommonFields.teacherId : CommonFields.studentId,
        isEqualTo: uid,
      );

  /// Aulas que começam a partir de [since] (próximas e recém-terminadas), em
  /// tempo real, da mais cedo para a mais tarde.
  Stream<List<ScheduleProposal>> watchLessonWindow(
    String uid, {
    required bool asTeacher,
    required DateTime since,
  }) => _myLessons(uid, asTeacher)
      .where(
        ProposalFields.startAt,
        isGreaterThanOrEqualTo: Timestamp.fromDate(since),
      )
      .orderBy(ProposalFields.startAt)
      .limit(lessonWindowLimit)
      .snapshots()
      .map((s) => s.docs.map(ScheduleProposal.fromSnapshot).toList());

  /// Aulas que começam a partir de [since] (consulta única, para o resumo do
  /// painel do professor). Usa o mesmo índice da janela da agenda.
  Future<List<ScheduleProposal>> fetchLessonsSince(
    String uid, {
    required bool asTeacher,
    required DateTime since,
    int limit = 500,
  }) async {
    final snapshot = await _myLessons(uid, asTeacher)
        .where(
          ProposalFields.startAt,
          isGreaterThanOrEqualTo: Timestamp.fromDate(since),
        )
        .orderBy(ProposalFields.startAt)
        .limit(limit)
        .get();
    return snapshot.docs.map(ScheduleProposal.fromSnapshot).toList();
  }

  /// Histórico anterior a [before], da mais recente para a mais antiga, em
  /// páginas de [pageSize] (cursor real com `startAfterDocument`).
  Future<LessonPage> fetchLessonHistory(
    String uid, {
    required bool asTeacher,
    required DateTime before,
    DocumentSnapshot<Map<String, dynamic>>? after,
    int pageSize = lessonHistoryPageSize,
  }) async {
    var query = _myLessons(uid, asTeacher)
        .where(ProposalFields.startAt, isLessThan: Timestamp.fromDate(before))
        .orderBy(ProposalFields.startAt, descending: true);
    if (after != null) query = query.startAfterDocument(after);
    final snapshot = await query.limit(pageSize).get();
    return LessonPage(
      lessons: snapshot.docs.map(ScheduleProposal.fromSnapshot).toList(),
      cursor: snapshot.docs.isEmpty ? after : snapshot.docs.last,
      hasMore: snapshot.docs.length == pageSize,
    );
  }

  /// Confirma a presença de [uid] numa aula confirmada que ainda não acabou.
  Future<void> confirmPresence(
    Contract contract,
    String uid,
    ScheduleProposal lesson,
  ) async {
    if (!contract.isParty(uid)) {
      throw const AppFailure('Você não participa desta contratação.');
    }
    if (lesson.status != ProposalStatus.accepted ||
        !lesson.endAt.isAfter(_clock())) {
      throw const AppFailure(
        'Esta aula não está mais aberta para confirmação.',
      );
    }
    await _proposals(contract.id).doc(lesson.id).update({
      contract.isStudent(uid)
              ? ProposalFields.studentConfirmedAt
              : ProposalFields.teacherConfirmedAt:
          FieldValue.serverTimestamp(),
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
  }

  /// Qualquer parte cancela uma aula confirmada que ainda não começou. O
  /// registro continua no histórico, com quem cancelou, quando e o motivo.
  Future<void> cancelLesson(
    Contract contract,
    String uid,
    ScheduleProposal lesson,
    String reason,
  ) async {
    if (!contract.isParty(uid)) {
      throw const AppFailure('Você não participa desta contratação.');
    }
    if (reason.trim().length > 300) {
      throw const AppFailure('Use no máximo 300 caracteres no motivo.');
    }
    await _db.runTransaction((tx) async {
      final ref = _proposals(contract.id).doc(lesson.id);
      final current = ScheduleProposal.fromSnapshot(await tx.get(ref));
      if (current.status != ProposalStatus.accepted) {
        throw const AppFailure(
          'Somente aulas confirmadas podem ser canceladas.',
        );
      }
      if (current.isExpired(_clock())) {
        throw const AppFailure('Esta aula já começou ou terminou.');
      }
      _cancelLessonIn(tx, contract, uid, current, reason);
    });
  }
}
