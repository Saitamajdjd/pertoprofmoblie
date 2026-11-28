import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/text/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/clock.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/async_action.dart';
import '../../../../shared/widgets/teaching_mode_badge.dart';
import '../../../lessons/presentation/lesson_widgets.dart';
import '../../application/contracts_providers.dart';
import '../../domain/contract.dart';
import '../../domain/schedule_proposal.dart';
import '../proposal_editor.dart';
import 'link_text.dart';

/// Horário confirmado (ou aula cancelada) exibido na conversa, com acesso
/// aos detalhes e ao cancelamento.
class LessonConfirmationBox extends StatelessWidget {
  const LessonConfirmationBox({
    required this.contract,
    required this.proposal,
    required this.by,
    this.at,
    super.key,
  });
  final Contract contract;
  final ScheduleProposal proposal;
  final String by;
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final cancelled = proposal.status == ProposalStatus.cancelled;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.s),
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: cancelled ? AppColors.surface : AppColors.paleMint,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        border: Border.all(
          color: cancelled ? AppColors.border : AppColors.accent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                cancelled
                    ? Icons.event_busy_rounded
                    : Icons.event_available_rounded,
                color: cancelled ? AppColors.muted : AppColors.accent,
              ),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(
                  cancelled
                      ? l10n.lessonCancelledTitle
                      : l10n.lessonConfirmedTitle,
                  style: text.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          if (proposal.effectiveMode != null) ...[
            TeachingModeBadge(mode: proposal.effectiveMode!),
            const SizedBox(height: 6),
          ],
          Text(formatLongDate(proposal.startAt), style: text.bodyLarge),
          Text(lessonTimes(context, proposal.startAt, proposal.endAt)),
          // Aula cancelada não mostra o link como reunião disponível.
          if (proposal.meetingUrl != null && !cancelled) ...[
            const SizedBox(height: AppSpacing.xs),
            LinkText(text: l10n.meetingLink(proposal.meetingUrl!)),
          ],
          const SizedBox(height: 6),
          Text(
            at == null
                ? l10n.confirmedBy(by)
                : l10n.confirmedByAt(by, formatDateTime(at!)),
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TextButton.icon(
                onPressed: () =>
                    openLessonById(context, contract.id, proposal.id),
                icon: const Icon(Icons.info_outline_rounded, size: 18),
                label: Text(l10n.viewLesson),
              ),
              if (!cancelled)
                CancelLessonButton(contract: contract, lesson: proposal),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cartão de proposta de horário, sempre com a versão atual (o documento é
/// observado em tempo real), diferenciado das mensagens comuns.
class ProposalCard extends ConsumerWidget {
  const ProposalCard({
    required this.contract,
    required this.proposal,
    required this.uid,
    super.key,
  });
  final Contract contract;
  final ScheduleProposal proposal;
  final String uid;

  Future<void> _answer(
    BuildContext context,
    WidgetRef ref,
    ProposalStatus answer,
  ) async {
    final l10n = context.l10n;
    final repo = ref.read(contractsRepositoryProvider);
    final asTeacher = contract.isTeacher(uid);
    String note = '';
    String? url;
    switch (answer) {
      case ProposalStatus.accepted:
        if (asTeacher && proposal.meetingUrl == null) {
          final link = await askText(
            context,
            title: l10n.confirmTimeTitle,
            label: l10n.meetingLinkOptional,
            hint: 'https://',
            confirmLabel: l10n.confirmTimeTitle,
            maxLength: 500,
          );
          if (link == null) return;
          url = link;
        } else {
          final ok = await confirmAction(
            context,
            title: l10n.confirmTimeQuestion,
            message: l10n.sentence(
              l10n.dateAndTimeRange(
                formatLongDate(proposal.startAt),
                formatTime(proposal.startAt),
                formatTime(proposal.endAt),
              ),
            ),
            confirmLabel: l10n.confirm,
          );
          if (!ok) return;
        }
      case ProposalStatus.changeRequested:
        final reason = await askText(
          context,
          title: l10n.requestChange,
          label: l10n.changeRequestLabel,
          confirmLabel: l10n.send,
          minLength: 3,
        );
        if (reason == null) return;
        note = reason;
      case ProposalStatus.declined:
        final reason = await askText(
          context,
          title: l10n.declineProposalTitle,
          label: l10n.reasonOptional,
          confirmLabel: l10n.decline,
        );
        if (reason == null) return;
        note = reason;
      case ProposalStatus.pending:
      case ProposalStatus.cancelled:
        return;
    }
    if (!context.mounted) return;
    await runAction(
      context,
      () => repo.respondProposal(
        contract,
        uid,
        proposal,
        answer,
        meetingUrl: url,
        note: note,
      ),
      success: switch (answer) {
        ProposalStatus.accepted => l10n.proposalTimeConfirmed,
        ProposalStatus.declined => l10n.proposalDeclinedSuccess,
        _ => l10n.changeRequestSent,
      },
    );
  }

  /// Professor recusa a proposta do aluno e envia um novo horário.
  Future<void> _suggestOther(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final input = await showProposalEditor(context, asTeacher: true);
    if (input == null || !context.mounted) return;
    final repo = ref.read(contractsRepositoryProvider);
    await runAction(context, () async {
      await repo.respondProposal(
        contract,
        uid,
        proposal,
        ProposalStatus.declined,
        note: l10n.suggestedOtherNote,
      );
      await repo.createProposal(contract, uid, input);
    }, success: l10n.otherTimeSuggested);
  }

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final input = await showProposalEditor(
      context,
      asTeacher: contract.isTeacher(uid),
      initial: proposal,
    );
    if (input == null || !context.mounted) return;
    await runAction(
      context,
      () => ref
          .read(contractsRepositoryProvider)
          .editProposal(contract, uid, proposal, input),
      success: l10n.proposalUpdatedSuccess,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final p = proposal;
    final mine = p.proposedBy == uid;
    final author = mine ? l10n.you : contract.nameOf(p.proposedBy);
    final expired =
        p.status == ProposalStatus.pending &&
        p.isExpired(ref.watch(nowProvider));
    final canRespond = contract.chatOpen && p.canRespond(uid);
    final canEdit = contract.chatOpen && p.canEdit(uid);
    final asTeacher = contract.isTeacher(uid);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: AppSpacing.s),
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        border: Border.all(color: AppColors.secondary, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.event_note_outlined, color: AppColors.secondary),
              const SizedBox(width: AppSpacing.s),
              Expanded(
                child: Text(l10n.proposalBy(author), style: text.titleSmall),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          if (p.effectiveMode != null) ...[
            TeachingModeBadge(mode: p.effectiveMode!),
            const SizedBox(height: 6),
          ],
          Text(formatLongDate(p.startAt), style: text.bodyLarge),
          Text(lessonTimes(context, p.startAt, p.endAt)),
          if (p.meetingUrl != null)
            LinkText(text: l10n.meetingLink(p.meetingUrl!)),
          if (p.note.isNotEmpty) Text(l10n.noteLabel(p.note)),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                expired ? l10n.proposalExpired : p.status.label,
                style: text.labelLarge?.copyWith(
                  color: p.status == ProposalStatus.accepted
                      ? AppColors.accent
                      : AppColors.secondary,
                ),
              ),
              if (p.version > 1)
                Text(l10n.proposalVersion(p.version), style: text.labelSmall),
            ],
          ),
          if (p.responseNote != null && p.responseNote!.isNotEmpty)
            Text(l10n.proposalResponse(p.responseNote!), style: text.bodySmall),
          if (canRespond || canEdit) const SizedBox(height: AppSpacing.m),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [
              if (canRespond) ...[
                FilledButton(
                  onPressed: () =>
                      _answer(context, ref, ProposalStatus.accepted),
                  child: Text(l10n.accept),
                ),
                OutlinedButton(
                  onPressed: () =>
                      _answer(context, ref, ProposalStatus.declined),
                  child: Text(l10n.decline),
                ),
                if (asTeacher)
                  TextButton(
                    onPressed: () => _suggestOther(context, ref),
                    child: Text(l10n.suggestOtherTime),
                  )
                else
                  TextButton(
                    onPressed: () =>
                        _answer(context, ref, ProposalStatus.changeRequested),
                    child: Text(l10n.requestChange),
                  ),
              ],
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: () => _edit(context, ref),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: Text(l10n.editProposal),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
