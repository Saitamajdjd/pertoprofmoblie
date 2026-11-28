import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/firestore/firestore_schema.dart';
import '../../../l10n/l10n.dart';

/// Notificações internas (em tempo real dentro do app). Push no aparelho não
/// é enviado: exige servidor (Cloud Functions/Blaze). Ver ROADMAP §4.2.
enum NotificationType {
  requestCreated(Icons.person_add_alt_1_rounded),
  requestAccepted(Icons.check_circle_outline_rounded),
  requestDeclined(Icons.cancel_outlined),
  requestCancelled(Icons.block_rounded),
  newMessage(Icons.chat_bubble_outline_rounded),
  proposalCreated(Icons.event_outlined),
  proposalUpdated(Icons.edit_calendar_outlined),
  proposalAccepted(Icons.event_available_rounded),
  proposalDeclined(Icons.event_busy_outlined),
  proposalChangeRequested(Icons.update_rounded),
  proposalCancelled(Icons.event_busy_rounded),
  endRequested(Icons.flag_outlined),
  contractCompleted(Icons.star_outline_rounded),

  /// A outra parte excluiu a conta: contratação encerrada e aulas canceladas.
  accountDeleted(Icons.person_off_outlined),

  /// A outra parte rejeitou o pedido de encerramento: a contratação continua.
  endRejected(Icons.handshake_outlined),

  /// Sem resposta em 24 h: contratação encerrada automaticamente (as duas
  /// partes recebem este aviso).
  endExpired(Icons.timer_off_outlined);

  const NotificationType(this.icon);
  final IconData icon;

  /// Título exibido (o valor gravado no Firestore é [name]).
  String get title => switch (this) {
    requestCreated => strings.notificationRequestCreated,
    requestAccepted => strings.notificationRequestAccepted,
    requestDeclined => strings.notificationRequestDeclined,
    requestCancelled => strings.notificationRequestCancelled,
    newMessage => strings.notificationNewMessage,
    proposalCreated => strings.notificationProposalCreated,
    proposalUpdated => strings.notificationProposalUpdated,
    proposalAccepted => strings.notificationProposalAccepted,
    proposalDeclined => strings.notificationProposalDeclined,
    proposalChangeRequested => strings.notificationProposalChangeRequested,
    proposalCancelled => strings.notificationProposalCancelled,
    endRequested => strings.notificationEndRequested,
    contractCompleted => strings.notificationContractCompleted,
    accountDeleted => strings.notificationAccountDeleted,
    endRejected => strings.notificationEndRejected,
    endExpired => strings.notificationEndExpired,
  };

  bool get opensChat =>
      this == newMessage ||
      name.startsWith('proposal') ||
      this == requestAccepted;
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.actorName,
    required this.contractId,
    required this.read,
    this.proposalId,
    this.createdAt,
  });

  final String id, actorName, contractId;
  final NotificationType type;
  final bool read;
  final String? proposalId;
  final DateTime? createdAt;

  static AppNotification? tryParse(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final type = NotificationType.values
        .asNameMap()[data[NotificationFields.type]];
    if (type == null || data[CommonFields.contractId] is! String) return null;
    return AppNotification(
      id: doc.id,
      type: type,
      actorName: data[NotificationFields.actorName] as String? ?? '',
      contractId: data[CommonFields.contractId] as String,
      read: data[NotificationFields.read] as bool? ?? false,
      proposalId: data[CommonFields.proposalId] as String?,
      createdAt: (data[CommonFields.createdAt] as Timestamp?)?.toDate(),
    );
  }
}
