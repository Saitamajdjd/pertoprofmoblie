import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/firestore/firestore_schema.dart';
import '../../../core/text/formatters.dart';
import '../../profile/domain/teacher_profile.dart';
import '../domain/app_notification.dart';
import '../domain/chat_message.dart';
import '../domain/contract.dart';
import '../domain/schedule_proposal.dart';

part 'contract_operations.dart';
part 'chat_operations.dart';
part 'proposal_operations.dart';
part 'lesson_operations.dart';
part 'notification_operations.dart';

/// Contratações, chat, propostas de horário, aulas e notificações internas.
///
/// Cada ação grava, numa mesma transação, a mudança de estado, a mensagem de
/// sistema no chat e a notificação da outra parte — exatamente o formato
/// validado por firestore.rules e pelos testes em `test_rules/`. Transações
/// evitam corridas (ex.: as duas partes respondendo ao mesmo tempo).
///
/// A classe é dividida por responsabilidade em partes desta biblioteca:
/// contratação ([_ContractOperations]), chat ([_ChatOperations]), propostas
/// ([_ProposalOperations]), aulas/agenda ([_LessonOperations]) e notificações
/// ([_NotificationOperations]). A fonte de verdade de cada aula é um único
/// documento em `contracts/{id}/proposals/{id}`, lido por aluno e professor.
class ContractsRepository extends _ContractsBase
    with
        _ContractOperations,
        _ChatOperations,
        _ProposalOperations,
        _LessonOperations,
        _NotificationOperations {
  /// [clock]: mesma fonte de hora do app (decide quais aulas ainda são
  /// futuras ao encerrar uma contratação).
  ContractsRepository(super.db, {super.clock});
}

/// Referências e escritas compartilhadas pelas partes do repositório.
abstract class _ContractsBase {
  _ContractsBase(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;
  final FirebaseFirestore _db;
  final DateTime Function() _clock;

  static const _pageSize = 50;

  CollectionReference<Map<String, dynamic>> get _contracts =>
      _db.collection(Collections.contracts);
  DocumentReference<Map<String, dynamic>> _lock(
    String studentId,
    String teacherId,
  ) => _db.collection(Collections.contractLocks).doc('${studentId}_$teacherId');
  CollectionReference<Map<String, dynamic>> _messages(String contractId) =>
      _contracts.doc(contractId).collection(Subcollections.messages);
  CollectionReference<Map<String, dynamic>> _proposals(String contractId) =>
      _contracts.doc(contractId).collection(Subcollections.proposals);
  CollectionReference<Map<String, dynamic>> _notifications(String uid) => _db
      .collection(Collections.users)
      .doc(uid)
      .collection(Subcollections.notifications);

  /// Lê a contratação na transação, confere a participação e aplica [apply].
  Future<T> _transition<T>(
    String contractId,
    String uid,
    T Function(Transaction tx, Contract contract) apply,
  ) => _db.runTransaction((tx) async {
    final snapshot = await tx.get(_contracts.doc(contractId));
    if (!snapshot.exists) throw const AppFailure('Contratação não encontrada.');
    final contract = Contract.fromSnapshot(snapshot);
    if (!contract.isParty(uid)) {
      throw const AppFailure('Você não participa desta contratação.');
    }
    return apply(tx, contract);
  });

  /// Marca a aula como cancelada (sem apagar), registra autor e data e avisa
  /// a outra parte. [chatMessage] é falso quando o chat já está encerrado.
  void _cancelLessonIn(
    Transaction tx,
    Contract contract,
    String uid,
    ScheduleProposal lesson,
    String reason, {
    bool chatMessage = true,
  }) {
    tx.update(_proposals(contract.id).doc(lesson.id), {
      CommonFields.status: ProposalStatus.cancelled.name,
      ProposalFields.responseNote: reason.trim(),
      ProposalFields.cancelledBy: uid,
      ProposalFields.cancelledAt: FieldValue.serverTimestamp(),
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
    if (chatMessage) {
      _message(
        tx,
        contract.id,
        uid,
        MessageType.proposalCancelled,
        proposalId: lesson.id,
        text: reason.trim(),
      );
    }
    _notify(
      tx,
      to: contract.otherPartyId(uid),
      type: NotificationType.proposalCancelled,
      actorId: uid,
      actorName: contract.nameOf(uid),
      contractId: contract.id,
      proposalId: lesson.id,
    );
  }

  /// Aulas confirmadas da contratação que ainda não começaram, conferidas na
  /// transação (o estado pode ter mudado desde a consulta).
  Future<List<ScheduleProposal>> _futureLessonsIn(
    Transaction tx,
    String contractId,
  ) async {
    final candidates = await _proposals(
      contractId,
    ).where(CommonFields.status, isEqualTo: ProposalStatus.accepted.name).get();
    final now = _clock();
    final lessons = <ScheduleProposal>[];
    for (final doc in candidates.docs) {
      final current = ScheduleProposal.fromSnapshot(
        await tx.get(doc.reference),
      );
      if (current.status == ProposalStatus.accepted &&
          current.startAt.isAfter(now)) {
        lessons.add(current);
      }
    }
    return lessons;
  }

  static String? _url(String? value) {
    final clean = value?.trim() ?? '';
    return clean.isEmpty ? null : clean;
  }

  void _message(
    Transaction tx,
    String contractId,
    String senderId,
    MessageType type, {
    String? proposalId,
    String text = '',
  }) => _messageIn(
    tx.set,
    contractId,
    senderId,
    type,
    proposalId: proposalId,
    text: text,
  );

  void _messageIn(
    void Function(DocumentReference<Map<String, dynamic>>, Map<String, dynamic>)
    set,
    String contractId,
    String senderId,
    MessageType type, {
    String? proposalId,
    String text = '',
  }) => set(_messages(contractId).doc(), {
    MessageFields.senderId: senderId,
    MessageFields.type: type.name,
    MessageFields.text: text,
    CommonFields.proposalId: proposalId,
    CommonFields.createdAt: FieldValue.serverTimestamp(),
  });

  Map<String, dynamic> _notificationData({
    required NotificationType type,
    required String actorId,
    required String actorName,
    required String contractId,
    String? proposalId,
  }) => {
    NotificationFields.type: type.name,
    NotificationFields.actorId: actorId,
    NotificationFields.actorName: actorName,
    CommonFields.contractId: contractId,
    CommonFields.proposalId: proposalId,
    NotificationFields.read: false,
    CommonFields.createdAt: FieldValue.serverTimestamp(),
  };

  void _notify(
    Transaction tx, {
    required String to,
    required NotificationType type,
    required String actorId,
    required String actorName,
    required String contractId,
    String? proposalId,
  }) => tx.set(
    _notifications(to).doc(),
    _notificationData(
      type: type,
      actorId: actorId,
      actorName: actorName,
      contractId: contractId,
      proposalId: proposalId,
    ),
  );
}
