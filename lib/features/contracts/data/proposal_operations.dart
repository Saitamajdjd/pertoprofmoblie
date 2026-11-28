part of 'contracts_repository.dart';

/// Propostas de horário: criação, edição pelo proponente e resposta.
mixin _ProposalOperations on _ContractsBase {
  Stream<Map<String, ScheduleProposal>> watchProposals(String contractId) =>
      _proposals(contractId)
          .orderBy(CommonFields.createdAt)
          .snapshots()
          .map(
            (s) => {
              for (final doc in s.docs)
                doc.id: ScheduleProposal.fromSnapshot(doc),
            },
          );

  /// Aulas confirmadas do professor a partir de agora (conflitos de horário).
  Stream<List<ScheduleProposal>> watchTeacherAgenda(String teacherId) => _db
      .collectionGroup(Subcollections.proposals)
      .where(CommonFields.teacherId, isEqualTo: teacherId)
      .where(CommonFields.status, isEqualTo: ProposalStatus.accepted.name)
      .where(ProposalFields.startAt, isGreaterThanOrEqualTo: Timestamp.now())
      .orderBy(ProposalFields.startAt)
      .limit(_ContractsBase._pageSize)
      .snapshots()
      .map((s) => s.docs.map(ScheduleProposal.fromSnapshot).toList());

  Future<void> createProposal(
    Contract contract,
    String uid,
    ProposalInput input,
  ) => _createProposal(contract, uid, input);

  /// Repetição semanal: cada horário vira uma proposta pendente (a outra
  /// parte aceita ou recusa uma a uma; nada é confirmado automaticamente).
  /// Um único aviso é enviado para a sequência. Retorna quantas foram criadas.
  Future<int> createRepeatedProposals(
    Contract contract,
    String uid,
    List<ProposalInput> inputs,
  ) async {
    if (inputs.isEmpty || inputs.length > maxRepeatedLessons) {
      throw const AppFailure(
        'Escolha de 1 a $maxRepeatedLessons aulas para repetir.',
      );
    }
    for (final input in inputs) {
      _checkProposal(contract, uid, input);
    }
    for (final (i, input) in inputs.indexed) {
      await _createProposal(contract, uid, input, notify: i == 0);
    }
    return inputs.length;
  }

  Future<void> _createProposal(
    Contract contract,
    String uid,
    ProposalInput input, {
    bool notify = true,
  }) async {
    _checkProposal(contract, uid, input);
    if (contract.isTeacher(uid)) {
      await _ensureNoConflict(contract.teacherId, input);
    }
    final ref = _proposals(contract.id).doc();
    final batch = _db.batch();
    batch.set(ref, {
      CommonFields.studentId: contract.studentId,
      CommonFields.teacherId: contract.teacherId,
      ProposalFields.proposedBy: uid,
      ProposalFields.startAt: Timestamp.fromDate(input.startAt),
      ProposalFields.endAt: Timestamp.fromDate(input.endAt),
      ProposalFields.meetingUrl: _ContractsBase._url(input.meetingUrl),
      ProposalFields.mode: input.mode.name,
      ProposalFields.note: input.note.trim(),
      CommonFields.status: ProposalStatus.pending.name,
      ProposalFields.version: 1,
      ProposalFields.responseNote: null,
      CommonFields.createdAt: FieldValue.serverTimestamp(),
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
    _messageIn(
      batch.set,
      contract.id,
      uid,
      MessageType.proposal,
      proposalId: ref.id,
    );
    if (notify) {
      batch.set(
        _notifications(contract.otherPartyId(uid)).doc(),
        _notificationData(
          type: NotificationType.proposalCreated,
          actorId: uid,
          actorName: contract.nameOf(uid),
          contractId: contract.id,
          proposalId: ref.id,
        ),
      );
    }
    await batch.commit();
  }

  /// O proponente edita antes do aceite; a versão aumenta e a resposta anterior
  /// (pedido de alteração) é descartada, para não confundir versões.
  Future<void> editProposal(
    Contract contract,
    String uid,
    ScheduleProposal shown,
    ProposalInput input,
  ) async {
    _checkProposal(contract, uid, input);
    if (contract.isTeacher(uid)) {
      await _ensureNoConflict(contract.teacherId, input, ignore: shown.id);
    }
    await _db.runTransaction((tx) async {
      final ref = _proposals(contract.id).doc(shown.id);
      final current = ScheduleProposal.fromSnapshot(await tx.get(ref));
      if (!current.canEdit(uid)) {
        throw const AppFailure('Esta proposta não pode mais ser editada.');
      }
      if (current.version != shown.version) {
        throw const AppFailure(
          'A proposta mudou desde que você abriu. Confira a versão atual.',
        );
      }
      tx.update(ref, {
        ProposalFields.startAt: Timestamp.fromDate(input.startAt),
        ProposalFields.endAt: Timestamp.fromDate(input.endAt),
        ProposalFields.meetingUrl: _ContractsBase._url(input.meetingUrl),
        ProposalFields.mode: input.mode.name,
        ProposalFields.note: input.note.trim(),
        CommonFields.status: ProposalStatus.pending.name,
        ProposalFields.version: current.version + 1,
        ProposalFields.responseNote: null,
        CommonFields.updatedAt: FieldValue.serverTimestamp(),
      });
      _message(
        tx,
        contract.id,
        uid,
        MessageType.proposalUpdated,
        proposalId: shown.id,
      );
      _notify(
        tx,
        to: contract.otherPartyId(uid),
        type: NotificationType.proposalUpdated,
        actorId: uid,
        actorName: contract.nameOf(uid),
        contractId: contract.id,
        proposalId: shown.id,
      );
    });
  }

  /// Resposta de quem recebeu a proposta. Confere a versão exibida: se o
  /// proponente editou enquanto isso, nada é confirmado.
  Future<void> respondProposal(
    Contract contract,
    String uid,
    ScheduleProposal shown,
    ProposalStatus answer, {
    String? meetingUrl,
    String note = '',
  }) async {
    assert(answer != ProposalStatus.pending);
    final url = _ContractsBase._url(meetingUrl);
    if (url != null && !isValidMeetingUrl(url)) {
      throw const AppFailure('Informe um link válido, começando com https://');
    }
    if (answer == ProposalStatus.accepted && contract.isTeacher(uid)) {
      await _ensureNoConflict(
        contract.teacherId,
        ProposalInput(startAt: shown.startAt, endAt: shown.endAt),
        ignore: shown.id,
      );
    }
    await _db.runTransaction((tx) async {
      final ref = _proposals(contract.id).doc(shown.id);
      final current = ScheduleProposal.fromSnapshot(await tx.get(ref));
      if (current.version != shown.version) {
        throw const AppFailure(
          'A proposta foi alterada. Confira a nova versão antes de responder.',
        );
      }
      if (!current.isResponder(uid) ||
          current.status != ProposalStatus.pending) {
        throw const AppFailure(
          'Esta proposta não está mais aguardando resposta.',
        );
      }
      if (current.isExpired(_clock())) {
        throw const AppFailure(
          'O horário desta proposta já passou. Envie uma nova proposta.',
        );
      }
      final accepting = answer == ProposalStatus.accepted;
      tx.update(ref, {
        CommonFields.status: answer.name,
        ProposalFields.respondedAt: FieldValue.serverTimestamp(),
        CommonFields.updatedAt: FieldValue.serverTimestamp(),
        if (accepting && url != null && contract.isTeacher(uid))
          ProposalFields.meetingUrl: url,
        if (!accepting) ProposalFields.responseNote: note.trim(),
      });
      final (messageType, notificationType) = switch (answer) {
        ProposalStatus.accepted => (
          MessageType.proposalAccepted,
          NotificationType.proposalAccepted,
        ),
        ProposalStatus.declined => (
          MessageType.proposalDeclined,
          NotificationType.proposalDeclined,
        ),
        _ => (
          MessageType.proposalChangeRequested,
          NotificationType.proposalChangeRequested,
        ),
      };
      _message(
        tx,
        contract.id,
        uid,
        messageType,
        proposalId: shown.id,
        text: accepting ? '' : note.trim(),
      );
      _notify(
        tx,
        to: current.proposedBy,
        type: notificationType,
        actorId: uid,
        actorName: contract.nameOf(uid),
        contractId: contract.id,
        proposalId: shown.id,
      );
    });
  }

  void _checkProposal(Contract contract, String uid, ProposalInput input) {
    if (!contract.chatOpen || !contract.isParty(uid)) {
      throw const AppFailure(
        'Propostas só podem ser enviadas em contratações ativas.',
      );
    }
    final error = validateProposal(input, now: _clock());
    if (error != null) throw AppFailure(error);
  }

  /// Evita conflito com aulas já confirmadas na agenda do professor.
  Future<void> _ensureNoConflict(
    String teacherId,
    ProposalInput input, {
    String? ignore,
  }) async {
    final agenda = await watchTeacherAgenda(teacherId).first;
    for (final lesson in agenda) {
      if (lesson.id != ignore && lesson.overlaps(input.startAt, input.endAt)) {
        throw AppFailure(
          'Conflito com outra aula confirmada em ${formatDateTime(lesson.startAt)}. '
          'Escolha outro horário.',
        );
      }
    }
  }
}
