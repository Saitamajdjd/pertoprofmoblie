part of 'contracts_repository.dart';

/// Ciclo de vida da contratação: solicitação, aceite/recusa, cancelamento do
/// pedido e encerramento confirmado pelas duas partes.
mixin _ContractOperations on _ContractsBase {
  Stream<List<Contract>> watchContracts(
    String uid, {
    required bool asTeacher,
  }) => _contracts
      .where(
        asTeacher ? CommonFields.teacherId : CommonFields.studentId,
        isEqualTo: uid,
      )
      .orderBy(CommonFields.createdAt, descending: true)
      .limit(_ContractsBase._pageSize)
      .snapshots()
      .map((s) => s.docs.map(Contract.fromSnapshot).toList());

  Stream<Contract?> watchContract(String id) => _contracts
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? Contract.fromSnapshot(doc) : null);

  /// Contratação pendente ou ativa entre aluno e professor, se houver.
  Future<String?> openContractId(String studentId, String teacherId) async {
    final lock = await _lock(studentId, teacherId).get();
    return lock.data()?[CommonFields.contractId] as String?;
  }

  Future<String> requestContract({
    required String studentId,
    required StudentSnapshot student,
    required TeacherProfile teacher,
    required String message,
  }) async {
    if (!teacher.active) {
      throw const AppFailure(
        'Este professor pausou o perfil e não está aceitando solicitações.',
      );
    }
    final ref = _contracts.doc();
    final lock = _lock(studentId, teacher.userId);
    await _db.runTransaction((tx) async {
      if ((await tx.get(lock)).exists) {
        throw const AppFailure(
          'Você já tem uma solicitação pendente ou uma contratação ativa com este professor.',
        );
      }
      tx.set(ref, {
        CommonFields.studentId: studentId,
        CommonFields.teacherId: teacher.userId,
        CommonFields.status: ContractStatus.pending.name,
        ContractFields.studentSnapshot: student.toMap(),
        ContractFields.teacherSnapshot: TeacherSnapshot(
          publicName: teacher.publicName,
          city: teacher.city,
          state: teacher.state,
        ).toMap(),
        ContractFields.message: message.trim(),
        ContractFields.endRequestedBy: null,
        CommonFields.createdAt: FieldValue.serverTimestamp(),
        CommonFields.updatedAt: FieldValue.serverTimestamp(),
      });
      tx.set(lock, {
        CommonFields.studentId: studentId,
        CommonFields.teacherId: teacher.userId,
        CommonFields.contractId: ref.id,
      });
      _notify(
        tx,
        to: teacher.userId,
        type: NotificationType.requestCreated,
        actorId: studentId,
        actorName: student.name,
        contractId: ref.id,
      );
    });
    return ref.id;
  }

  /// Professor aceita ou recusa uma solicitação pendente destinada a ele.
  Future<void> respond(
    String contractId,
    String teacherId, {
    required bool accept,
  }) => _transition(contractId, teacherId, (tx, c) {
    if (!c.isTeacher(teacherId)) {
      throw const AppFailure('Esta solicitação não é destinada a você.');
    }
    if (c.status != ContractStatus.pending) {
      throw const AppFailure('Esta solicitação já foi respondida.');
    }
    tx.update(_contracts.doc(c.id), {
      CommonFields.status:
          (accept ? ContractStatus.accepted : ContractStatus.declined).name,
      ContractFields.respondedAt: FieldValue.serverTimestamp(),
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
    if (accept) {
      _message(tx, c.id, teacherId, MessageType.contractAccepted);
    } else {
      tx.delete(_lock(c.studentId, c.teacherId));
    }
    _notify(
      tx,
      to: c.studentId,
      type: accept
          ? NotificationType.requestAccepted
          : NotificationType.requestDeclined,
      actorId: teacherId,
      actorName: c.teacher.publicName,
      contractId: c.id,
    );
  });

  Future<void> cancel(String contractId, String studentId) =>
      _transition(contractId, studentId, (tx, c) {
        if (!c.isStudent(studentId) || c.status != ContractStatus.pending) {
          throw const AppFailure(
            'Só é possível cancelar uma solicitação pendente.',
          );
        }
        tx.update(_contracts.doc(c.id), {
          CommonFields.status: ContractStatus.cancelled.name,
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
        tx.delete(_lock(c.studentId, c.teacherId));
        _notify(
          tx,
          to: c.teacherId,
          type: NotificationType.requestCancelled,
          actorId: studentId,
          actorName: c.student.name,
          contractId: c.id,
        );
      });

  /// Uma parte pede o encerramento; só a outra pode confirmar.
  Future<void> requestEnd(String contractId, String uid) =>
      _transition(contractId, uid, (tx, c) {
        if (c.status != ContractStatus.accepted || c.endRequestedBy != null) {
          throw const AppFailure(
            'O encerramento já foi solicitado ou a contratação não está ativa.',
          );
        }
        tx.update(_contracts.doc(c.id), {
          ContractFields.endRequestedBy: uid,
          // Início do prazo de 24 h para a outra parte responder.
          ContractFields.endRequestedAt: FieldValue.serverTimestamp(),
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
        _message(tx, c.id, uid, MessageType.endRequested);
        _notify(
          tx,
          to: c.otherPartyId(uid),
          type: NotificationType.endRequested,
          actorId: uid,
          actorName: c.nameOf(uid),
          contractId: c.id,
        );
      });

  /// Retira o próprio pedido ou rejeita o pedido da outra parte (a
  /// contratação continua). Só dentro do prazo de 24 h; quem pediu é avisado
  /// da rejeição.
  Future<void> clearEndRequest(String contractId, String uid) =>
      _transition(contractId, uid, (tx, c) {
        if (c.status != ContractStatus.accepted || c.endRequestedBy == null) {
          return;
        }
        if (c.endExpired(_clock())) {
          throw const AppFailure(
            'O prazo de 24 horas terminou: a contratação será encerrada.',
          );
        }
        tx.update(_contracts.doc(c.id), {
          ContractFields.endRequestedBy: null,
          ContractFields.endRequestedAt: null,
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
        if (c.endRequestedByOther(uid)) {
          _notify(
            tx,
            to: c.endRequestedBy!,
            type: NotificationType.endRejected,
            actorId: uid,
            actorName: c.nameOf(uid),
            contractId: c.id,
          );
        }
      });

  /// Pedido de encerramento sem resposta por 24 h: encerra a contratação
  /// (`endResolution: expired`), cancela as aulas futuras e avisa as duas
  /// partes. Sem servidor (plano Spark), é chamado pelo app de qualquer uma
  /// das partes que estiver aberto depois do prazo; as regras conferem o
  /// prazo pela hora do servidor. Retorna `false` se não havia o que fazer.
  Future<bool> completeExpiredEndRequest(String contractId, String uid) =>
      _db.runTransaction((tx) async {
        final snapshot = await tx.get(_contracts.doc(contractId));
        if (!snapshot.exists) return false;
        final c = Contract.fromSnapshot(snapshot);
        if (!c.isParty(uid) || !c.endExpired(_clock())) return false;
        final lessons = await _futureLessonsIn(tx, c.id);
        tx.update(_contracts.doc(c.id), {
          CommonFields.status: ContractStatus.completed.name,
          ContractFields.completedAt: FieldValue.serverTimestamp(),
          ContractFields.endResolution: EndResolution.expired.name,
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
        tx.delete(_lock(c.studentId, c.teacherId));
        for (final to in [c.studentId, c.teacherId]) {
          _notify(
            tx,
            to: to,
            type: NotificationType.endExpired,
            actorId: uid,
            actorName: c.nameOf(uid),
            contractId: c.id,
          );
        }
        for (final lesson in lessons) {
          _cancelLessonIn(
            tx,
            c,
            uid,
            lesson,
            contractEndedReason,
            chatMessage: false,
          );
        }
        return true;
      });

  /// Conclui a contratação e, na mesma transação, cancela as aulas
  /// confirmadas que ainda não começaram (não somem: vão para o histórico
  /// como canceladas). A outra parte recebe um aviso por aula cancelada.
  /// Retorna quantas aulas foram canceladas.
  Future<int> confirmEnd(String contractId, String uid) => _db.runTransaction((
    tx,
  ) async {
    final snapshot = await tx.get(_contracts.doc(contractId));
    if (!snapshot.exists) {
      throw const AppFailure('Contratação não encontrada.');
    }
    final c = Contract.fromSnapshot(snapshot);
    if (!c.isParty(uid)) {
      throw const AppFailure('Você não participa desta contratação.');
    }
    if (c.status != ContractStatus.accepted || !c.endRequestedByOther(uid)) {
      throw const AppFailure(
        'O encerramento precisa ser solicitado pela outra parte antes da confirmação.',
      );
    }
    final lessons = await _futureLessonsIn(tx, c.id);
    tx.update(_contracts.doc(c.id), {
      CommonFields.status: ContractStatus.completed.name,
      ContractFields.completedAt: FieldValue.serverTimestamp(),
      ContractFields.endResolution: EndResolution.accepted.name,
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
    tx.delete(_lock(c.studentId, c.teacherId));
    _notify(
      tx,
      to: c.otherPartyId(uid),
      type: NotificationType.contractCompleted,
      actorId: uid,
      actorName: c.nameOf(uid),
      contractId: c.id,
    );
    for (final lesson in lessons) {
      _cancelLessonIn(
        tx,
        c,
        uid,
        lesson,
        contractEndedReason,
        chatMessage: false,
      );
    }
    return lessons.length;
  });

  /// Exclusão de conta: em cada contratação de [uid], troca os dados dessa
  /// pessoa pela cópia anônima ("Usuário removido") e, se ainda estiver
  /// aberta, encerra-a (cancelada), libera a trava e avisa a outra parte.
  /// Aulas futuras confirmadas são canceladas. O histórico (mensagens, aulas,
  /// avaliações) continua disponível para a outra parte, sem o nome de quem
  /// saiu. Seguro repetir (contratações já anonimizadas são ignoradas).
  Future<int> closeContractsForDeletedAccount(
    String uid, {
    required bool asTeacher,
  }) async {
    final mine = await _contracts
        .where(
          asTeacher ? CommonFields.teacherId : CommonFields.studentId,
          isEqualTo: uid,
        )
        .get();
    var closed = 0;
    for (final doc in mine.docs) {
      final changed = await _db.runTransaction((tx) async {
        final c = Contract.fromSnapshot(await tx.get(doc.reference));
        if (!c.isParty(uid) ||
            (c.closedByAccountDeletion && c.nameOf(uid) == deletedUserName)) {
          return false;
        }
        final anonymous = c.anonymizedFor(uid);
        final open = c.status.isOpen;
        final lessons =
            c.status == ContractStatus.accepted ||
                c.status == ContractStatus.completed
            ? await _futureLessonsIn(tx, c.id)
            : const <ScheduleProposal>[];
        tx.update(doc.reference, {
          if (open) CommonFields.status: ContractStatus.cancelled.name,
          ContractFields.closedBy: uid,
          ContractFields.closedReason: accountDeletedReason,
          if (c.isStudent(uid))
            ContractFields.studentSnapshot: StudentSnapshot.anonymized.toMap()
          else
            ContractFields.teacherSnapshot: TeacherSnapshot.anonymized.toMap(),
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
        if (open) {
          tx.delete(_lock(c.studentId, c.teacherId));
          _notify(
            tx,
            to: c.otherPartyId(uid),
            type: NotificationType.accountDeleted,
            actorId: uid,
            actorName: deletedUserName,
            contractId: c.id,
          );
        }
        for (final lesson in lessons) {
          _cancelLessonIn(
            tx,
            anonymous,
            uid,
            lesson,
            accountDeletedLessonReason,
            chatMessage: false,
          );
        }
        return true;
      });
      if (changed) closed++;
    }
    return closed;
  }

  /// Correção de dados anteriores a esta versão: contratações encerradas que
  /// ficaram com aulas futuras confirmadas. Cancela essas aulas (com registro
  /// e aviso), sem apagar nada. Seguro repetir: sem pendências, não grava.
  Future<int> cancelLessonsOfEndedContract(Contract contract, String uid) {
    if (contract.status != ContractStatus.completed || !contract.isParty(uid)) {
      return Future.value(0);
    }
    return _db.runTransaction((tx) async {
      final lessons = await _futureLessonsIn(tx, contract.id);
      for (final lesson in lessons) {
        _cancelLessonIn(
          tx,
          contract,
          uid,
          lesson,
          contractEndedReason,
          chatMessage: false,
        );
      }
      return lessons.length;
    });
  }
}
