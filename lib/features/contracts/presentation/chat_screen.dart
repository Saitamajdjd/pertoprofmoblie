import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../application/contracts_providers.dart';
import '../domain/chat_message.dart';
import '../domain/contract.dart';
import 'widgets/chat_composer.dart';
import 'widgets/chat_message_item.dart';

/// Conversa exclusiva de uma contratação, com propostas de horário.
///
/// Partes da tela: lista de mensagens (aqui), cada item
/// (`widgets/chat_message_item.dart`), cartões de proposta e de horário
/// confirmado (`widgets/proposal_card.dart`) e campo de envio
/// (`widgets/chat_composer.dart`). Os dados vêm de `contracts_providers.dart`
/// e as gravações de `ContractsRepository`.
///
/// Envio de imagens não está disponível: o Firebase Storage exige o plano
/// Blaze (ver ROADMAP §4.2); links (ex.: de reunião) são aceitos e clicáveis.
class ChatScreen extends ConsumerWidget {
  const ChatScreen({required this.contractId, super.key});
  final String contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final uid = ref.watch(currentUidProvider);
    final contract = ref.watch(contractProvider(contractId));
    final c = contract.value;
    return Scaffold(
      appBar: AppBar(
        title: Text(c == null ? l10n.chatTitleFallback : c.otherPartyName(uid)),
        toolbarHeight: AppTokens.toolbarHeight(context),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTokens.contentWidth),
            child: AsyncValueView<Contract?>(
              value: contract,
              onRetry: () => ref.invalidate(contractProvider(contractId)),
              loadingLabel: l10n.loading,
              errorTitle: l10n.chatUnavailableTitle,
              errorIcon: Icons.lock_outline_rounded,
              data: (c) => c == null || !c.chatVisible
                  ? Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: l10n.chatUnavailableTitle,
                        description: l10n.chatUnavailableDescription,
                      ),
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _MessageList(contract: c, uid: uid),
                        ),
                        if (c.chatOpen)
                          ChatComposer(contract: c, uid: uid)
                        else
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.l),
                            color: AppColors.paleBlue,
                            child: Text(
                              l10n.chatReadOnly,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MessageList extends ConsumerStatefulWidget {
  const _MessageList({required this.contract, required this.uid});
  final Contract contract;
  final String uid;

  @override
  ConsumerState<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends ConsumerState<_MessageList> {
  /// Última mensagem recebida já marcada como lida (uma gravação por nova
  /// mensagem da outra parte, nunca a cada reconstrução da tela).
  String? _markedUpTo;

  void _markReadIfNeeded(List<ChatMessage> list) {
    final contract = widget.contract;
    if (!contract.chatOpen) return;
    final latest = list.lastWhere(
      (m) => m.senderId != widget.uid && m.createdAt != null,
      orElse: () => const ChatMessage(
        id: '',
        senderId: '',
        type: MessageType.text,
        text: '',
      ),
    );
    if (latest.id.isEmpty || latest.id == _markedUpTo) return;
    final readAt = contract.readAtOf(widget.uid);
    if (readAt != null && !latest.createdAt!.isAfter(readAt)) return;
    _markedUpTo = latest.id;
    // Falha (ex.: sem conexão) não atrapalha a conversa; tenta na próxima.
    ref
        .read(contractsRepositoryProvider)
        .markChatRead(contract, widget.uid)
        .catchError((Object _) => _markedUpTo = null);
  }

  @override
  Widget build(BuildContext context) {
    final contract = widget.contract;
    final uid = widget.uid;
    final l10n = context.l10n;
    final proposals =
        ref.watch(proposalsProvider(contract.id)).value ?? const {};
    final otherReadAt = contract.readAtOf(contract.otherPartyId(uid));
    return AsyncValueView<List<ChatMessage>>(
      value: ref.watch(messagesProvider(contract.id)),
      onRetry: () => ref.invalidate(messagesProvider(contract.id)),
      loadingLabel: l10n.chatLoadingMessages,
      errorTitle: l10n.chatMessagesError,
      data: (list) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _markReadIfNeeded(list);
        });
        if (list.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Text(l10n.chatEmpty, textAlign: TextAlign.center),
          );
        }
        final ordered = list.reversed.toList();
        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            AppSpacing.l,
            AppSpacing.l,
            AppSpacing.s,
          ),
          itemCount: ordered.length,
          itemBuilder: (context, index) {
            final message = ordered[index];
            return ChatMessageItem(
              message: message,
              contract: contract,
              uid: uid,
              proposal: proposals[message.proposalId],
              otherReadAt: otherReadAt,
            );
          },
        );
      },
    );
  }
}
