import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/async_action.dart';
import '../../../../core/time/clock.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../lessons/application/lessons_providers.dart';
import '../../../lessons/domain/lesson_planning.dart';
import '../../application/contracts_providers.dart';
import '../../domain/contract.dart';
import '../proposal_editor.dart';

/// Campo de mensagem com envio e atalho para propor um horário.
class ChatComposer extends ConsumerStatefulWidget {
  const ChatComposer({required this.contract, required this.uid, super.key});
  final Contract contract;
  final String uid;

  @override
  ConsumerState<ChatComposer> createState() => _ChatComposerState();
}

class _ChatComposerState extends ConsumerState<ChatComposer> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send([String? quick]) async {
    final value = (quick ?? _text.text).trim();
    if (value.isEmpty) return;
    if (quick == null) _text.clear();
    final ok = await runAction(
      context,
      () => ref
          .read(contractsRepositoryProvider)
          .sendText(widget.contract, widget.uid, value),
    );
    // Em caso de erro o texto volta para o campo, para não ser perdido.
    if (!ok && quick == null && mounted && _text.text.isEmpty) {
      _text.text = value;
    }
  }

  Future<void> _propose() async {
    final success = context.l10n.proposalSent;
    final asTeacher = widget.contract.isTeacher(widget.uid);
    // Professor: sugestões pela própria disponibilidade, sem chocar com aulas
    // confirmadas ou propostas pendentes já conhecidas.
    final suggestions = asTeacher
        ? suggestFromAvailability(
            availability:
                ref.read(profileProvider).value?.teacher?.availabilitySlots ??
                const [],
            busy: ref.read(myLessonsProvider).value ?? const [],
            now: ref.read(clockProvider)(),
          )
        : const <({DateTime start, DateTime end})>[];
    final input = await showProposalEditor(
      context,
      asTeacher: asTeacher,
      suggestions: suggestions,
    );
    if (input == null || !mounted) return;
    await runAction(
      context,
      () => ref
          .read(contractsRepositoryProvider)
          .createProposal(widget.contract, widget.uid, input),
      success: success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final quickReplies = [
      l10n.quickReplyArriving,
      l10n.quickReplyReschedule,
      l10n.quickReplyTimeWorks,
      l10n.quickReplyMaterial,
      l10n.quickReplyConfirmed,
    ];
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Respostas rápidas: um toque envia a frase.
          SizedBox(
            height: 40,
            child: ListView.separated(
              key: const ValueKey('respostas-rapidas'),
              scrollDirection: Axis.horizontal,
              itemCount: quickReplies.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.s),
              itemBuilder: (context, i) => ActionChip(
                label: Text(quickReplies[i]),
                tooltip: l10n.quickReplyTooltip,
                onPressed: () => _send(quickReplies[i]),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: l10n.proposeTime,
                onPressed: _propose,
                icon: const Icon(Icons.edit_calendar_outlined),
              ),
              Expanded(
                child: TextField(
                  key: const ValueKey('chat-mensagem'),
                  controller: _text,
                  minLines: 1,
                  maxLines: 5,
                  maxLength: 2000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: l10n.messageHint,
                    counterText: '',
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
              IconButton(
                tooltip: l10n.sendMessage,
                onPressed: _send,
                icon: const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
