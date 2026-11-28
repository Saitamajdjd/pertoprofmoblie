import 'package:flutter/material.dart';

import '../../../../core/text/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/chat_message.dart';
import '../../domain/contract.dart';
import '../../domain/schedule_proposal.dart';
import 'link_text.dart';
import 'proposal_card.dart';

/// Um item da conversa: mensagem de texto, cartão de proposta, horário
/// confirmado ou nota de sistema (aceite, cancelamento, encerramento...).
class ChatMessageItem extends StatelessWidget {
  const ChatMessageItem({
    required this.message,
    required this.contract,
    required this.uid,
    this.proposal,
    this.otherReadAt,
    super.key,
  });
  final ChatMessage message;
  final Contract contract;
  final String uid;
  final ScheduleProposal? proposal;

  /// Até quando a outra parte leu o chat (mensagens até aí: "lida").
  final DateTime? otherReadAt;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mine = message.senderId == uid;
    final sender = mine ? l10n.you : contract.nameOf(message.senderId);
    String withReason(String base) => message.text.isEmpty
        ? l10n.sentence(base)
        : l10n.withReason(base, message.text);
    switch (message.type) {
      case MessageType.text:
        final created = message.createdAt;
        return _TextBubble(
          message: message,
          mine: mine,
          sender: sender,
          read:
              created != null &&
              otherReadAt != null &&
              !created.isAfter(otherReadAt!),
        );
      case MessageType.proposal:
        return proposal == null
            ? const SizedBox.shrink()
            : ProposalCard(contract: contract, proposal: proposal!, uid: uid);
      case MessageType.proposalAccepted:
        return proposal == null
            ? const SizedBox.shrink()
            : LessonConfirmationBox(
                contract: contract,
                proposal: proposal!,
                by: sender,
                at: message.createdAt,
              );
      case MessageType.proposalCancelled:
        return SystemNote(
          icon: Icons.event_busy_rounded,
          text: withReason(
            proposal == null
                ? l10n.chatLessonCancelled(sender)
                : l10n.chatLessonCancelledOn(
                    sender,
                    formatDateTime(proposal!.startAt),
                  ),
          ),
        );
      case MessageType.contractAccepted:
        return SystemNote(
          icon: Icons.handshake_outlined,
          text: l10n.chatContractAccepted(sender),
        );
      case MessageType.endRequested:
        return SystemNote(
          icon: Icons.flag_outlined,
          text: l10n.chatEndRequested(sender),
        );
      case MessageType.proposalUpdated:
        return SystemNote(
          icon: Icons.edit_calendar_outlined,
          text: l10n.chatProposalUpdated(sender),
        );
      case MessageType.proposalDeclined:
        return SystemNote(
          icon: Icons.event_busy_outlined,
          text: withReason(l10n.chatProposalDeclined(sender)),
        );
      case MessageType.proposalChangeRequested:
        return SystemNote(
          icon: Icons.update_rounded,
          text: withReason(l10n.chatProposalChangeRequested(sender)),
        );
    }
  }
}

class _TextBubble extends StatelessWidget {
  const _TextBubble({
    required this.message,
    required this.mine,
    required this.sender,
    required this.read,
  });
  final ChatMessage message;
  final bool mine, read;
  final String sender;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.s),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, AppSpacing.s),
          decoration: BoxDecoration(
            color: mine ? AppColors.paleMint : AppColors.surface,
            borderRadius: BorderRadius.circular(AppTokens.smallRadius),
            border: Border.all(color: AppColors.border),
          ),
          child: Semantics(
            label: mine ? l10n.chatMessageSent : l10n.chatMessageFrom(sender),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: LinkText(text: message.text),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message.createdAt == null
                          ? l10n.chatSending
                          : formatMessageTime(message.createdAt!),
                      style: text.labelSmall?.copyWith(color: AppColors.muted),
                    ),
                    if (mine) ...[
                      const SizedBox(width: AppSpacing.xs),
                      // Enviando (relógio) → entregue ao servidor (✓) →
                      // lida pela outra parte (✓✓ em destaque).
                      Icon(
                        message.pending
                            ? Icons.schedule_rounded
                            : read
                            ? Icons.done_all_rounded
                            : Icons.done_rounded,
                        size: 14,
                        color: read ? AppColors.secondary : AppColors.muted,
                        semanticLabel: message.pending
                            ? l10n.chatStatusSending
                            : read
                            ? l10n.chatStatusRead
                            : l10n.chatStatusSent,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aviso de sistema na conversa (ícone + texto discreto).
class SystemNote extends StatelessWidget {
  const SystemNote({required this.icon, required this.text, super.key});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.muted),
        const SizedBox(width: AppSpacing.s),
        Expanded(
          child: Text(
            text,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ),
      ],
    ),
  );
}
