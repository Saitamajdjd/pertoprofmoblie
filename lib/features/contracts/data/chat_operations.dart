part of 'contracts_repository.dart';

/// Mensagens de texto do chat da contratação.
mixin _ChatOperations on _ContractsBase {
  static const _messageWindow = 200;

  Stream<List<ChatMessage>> watchMessages(String contractId) =>
      _messages(contractId)
          .orderBy(CommonFields.createdAt)
          .limitToLast(_messageWindow)
          .snapshots(includeMetadataChanges: true)
          .map(
            (s) => s.docs
                .map(ChatMessage.tryParse)
                .whereType<ChatMessage>()
                .toList(),
          );

  /// Marca o chat como lido por [uid] (hora do servidor). Só o próprio campo
  /// muda; a outra parte vê o "lida" pelo documento da contratação, que o
  /// chat já observa (sem leituras extras).
  Future<void> markChatRead(Contract contract, String uid) =>
      _contracts.doc(contract.id).update({
        contract.isStudent(uid)
                ? ContractFields.studentReadAt
                : ContractFields.teacherReadAt:
            FieldValue.serverTimestamp(),
      });

  Future<void> sendText(Contract contract, String senderId, String text) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    if (clean.length > 2000) {
      throw const AppFailure('A mensagem pode ter no máximo 2.000 caracteres.');
    }
    if (!contract.chatOpen) {
      throw const AppFailure(
        'A conversa está disponível apenas em contratações ativas.',
      );
    }
    final batch = _db.batch();
    batch.set(_messages(contract.id).doc(), {
      MessageFields.senderId: senderId,
      MessageFields.type: MessageType.text.name,
      MessageFields.text: clean,
      CommonFields.proposalId: null,
      CommonFields.createdAt: FieldValue.serverTimestamp(),
    });
    batch.set(
      _notifications(contract.otherPartyId(senderId)).doc(),
      _notificationData(
        type: NotificationType.newMessage,
        actorId: senderId,
        actorName: contract.nameOf(senderId),
        contractId: contract.id,
      ),
    );
    await batch.commit();
  }
}
