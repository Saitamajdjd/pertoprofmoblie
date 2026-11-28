import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';

enum MessageType {
  text,
  contractAccepted,
  endRequested,
  proposal,
  proposalUpdated,
  proposalAccepted,
  proposalDeclined,
  proposalChangeRequested,
  proposalCancelled;

  bool get isProposalEvent => name.startsWith('proposal');
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.type,
    required this.text,
    this.proposalId,
    this.createdAt,
    this.pending = false,
  });

  final String id, senderId, text;
  final MessageType type;
  final String? proposalId;

  /// `null` enquanto o servidor ainda não gravou o horário (envio em andamento).
  final DateTime? createdAt;

  /// Escrita local ainda não confirmada pelo servidor.
  final bool pending;

  /// Mensagens com tipo desconhecido (versões futuras) são ignoradas.
  static ChatMessage? tryParse(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final type = MessageType.values.asNameMap()[data[MessageFields.type]];
    if (type == null || data[MessageFields.senderId] is! String) return null;
    return ChatMessage(
      id: doc.id,
      senderId: data[MessageFields.senderId] as String,
      type: type,
      text: data[MessageFields.text] as String? ?? '',
      proposalId: data[CommonFields.proposalId] as String?,
      createdAt: (data[CommonFields.createdAt] as Timestamp?)?.toDate(),
      pending: doc.metadata.hasPendingWrites,
    );
  }
}

/// Encontra links http(s) no texto para exibi-los como clicáveis.
final _urlPattern = RegExp(r'https?://[^\s]+', caseSensitive: false);

List<({String text, bool isLink})> splitLinks(String text) {
  final parts = <({String text, bool isLink})>[];
  var index = 0;
  for (final match in _urlPattern.allMatches(text)) {
    if (match.start > index) {
      parts.add((text: text.substring(index, match.start), isLink: false));
    }
    parts.add((text: match.group(0)!, isLink: true));
    index = match.end;
  }
  if (index < text.length) {
    parts.add((text: text.substring(index), isLink: false));
  }
  return parts;
}

/// Mesma validação das regras: http(s), sem espaços, até 500 caracteres.
bool isValidMeetingUrl(String value) {
  final uri = Uri.tryParse(value);
  return value.length <= 500 &&
      RegExp(r'^https?://[^ ]+$').hasMatch(value) &&
      uri != null &&
      uri.host.isNotEmpty;
}
