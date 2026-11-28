import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../../lessons/domain/lesson.dart';
import '../../lessons/presentation/agenda_view.dart';
import '../../lessons/presentation/lesson_widgets.dart';
import '../../teacher_detail/presentation/teacher_detail_screen.dart';
import '../application/contracts_providers.dart';
import '../domain/contract.dart';
import 'chat_screen.dart';
import 'contracts_view.dart';
import 'student_profile_screen.dart';
import 'widgets/contract_end_section.dart';
import 'widgets/contract_reviews.dart';
import 'widgets/contract_widgets.dart';

/// Detalhes de uma contratação: resumo, ações conforme a situação, chat,
/// próximas aulas, encerramento (`widgets/contract_end_section.dart`) e
/// avaliações (`widgets/contract_reviews.dart`).
class ContractDetailScreen extends ConsumerWidget {
  const ContractDetailScreen({required this.contractId, super.key});
  final String contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.contractTitle),
        toolbarHeight: AppTokens.toolbarHeight(context),
      ),
      body: PageBody(
        child: AsyncValueView<Contract?>(
          value: ref.watch(contractProvider(contractId)),
          onRetry: () => ref.invalidate(contractProvider(contractId)),
          loadingLabel: l10n.loading,
          errorTitle: l10n.contractUnavailable,
          errorIcon: Icons.lock_outline_rounded,
          data: (c) => c == null
              ? EmptyState(
                  icon: Icons.search_off_rounded,
                  title: l10n.contractNotFound,
                  description: l10n.contractNotFoundDescription,
                )
              : _ContractBody(contract: c),
        ),
      ),
    );
  }
}

class _ContractBody extends ConsumerWidget {
  const _ContractBody({required this.contract});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final uid = ref.watch(currentUidProvider);
    final asTeacher = contract.isTeacher(uid);
    final c = contract;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Summary(contract: c, asTeacher: asTeacher, uid: uid),
        const SizedBox(height: AppSpacing.xl),
        if (c.status == ContractStatus.pending && asTeacher)
          Wrap(
            spacing: AppSpacing.m,
            runSpacing: AppSpacing.s,
            children: [
              FilledButton.icon(
                onPressed: () =>
                    respondToRequest(context, ref, c, accept: true),
                icon: const Icon(Icons.check_rounded),
                label: Text(l10n.accept),
              ),
              OutlinedButton.icon(
                onPressed: () =>
                    respondToRequest(context, ref, c, accept: false),
                icon: const Icon(Icons.close_rounded),
                label: Text(l10n.decline),
              ),
            ],
          ),
        if (c.status == ContractStatus.pending && !asTeacher) ...[
          Text(l10n.awaitingTeacher),
          const SizedBox(height: AppSpacing.m),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () async {
                final ok = await confirmAction(
                  context,
                  title: l10n.cancelRequestQuestion,
                  message: l10n.cancelRequestMessage,
                  confirmLabel: l10n.cancelRequest,
                  destructive: true,
                );
                if (ok && context.mounted) {
                  await runAction(
                    context,
                    () =>
                        ref.read(contractsRepositoryProvider).cancel(c.id, uid),
                    success: l10n.requestCancelledSuccess,
                  );
                }
              },
              icon: const Icon(Icons.block_rounded),
              label: Text(l10n.cancelRequest),
            ),
          ),
        ],
        if (c.status == ContractStatus.declined) Text(l10n.declinedInfo),
        if (c.status == ContractStatus.completed && c.endResolution != null)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.m),
            child: Text(
              c.endResolution == EndResolution.expired
                  ? l10n.endResolutionExpired
                  : l10n.endResolutionAccepted,
              key: const ValueKey('resolucao-encerramento'),
            ),
          ),
        if (c.closedByAccountDeletion)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.m),
            child: Text(
              l10n.contractClosedAccountDeleted,
              key: const ValueKey('contratacao-conta-excluida'),
            ),
          )
        else if (c.status == ContractStatus.cancelled)
          Text(l10n.cancelledInfo),
        if (c.chatVisible) ...[
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChatScreen(contractId: c.id),
              ),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
            label: Text(
              c.chatOpen ? l10n.openChatAndTimes : l10n.viewChatHistory,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _UpcomingLessons(contract: c),
        ],
        if (c.status == ContractStatus.accepted)
          ContractEndSection(contract: c),
        if (c.status == ContractStatus.completed) ...[
          const SizedBox(height: AppSpacing.s),
          asTeacher
              ? EvaluateStudentAction(contract: c)
              : ReviewTeacherAction(contract: c),
        ],
      ],
    );
  }
}

/// Cartão com a outra parte, situação, datas e acesso ao perfil.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.contract,
    required this.asTeacher,
    required this.uid,
  });
  final Contract contract;
  final bool asTeacher;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = contract;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  l10n.participant(
                    asTeacher ? l10n.roleStudent : l10n.roleTeacher,
                    c.otherPartyName(uid),
                  ),
                  style: text.titleLarge,
                ),
              ),
              const SizedBox(width: AppSpacing.s),
              ContractStatusChip(status: c.status),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            asTeacher
                ? '${c.student.city} · ${c.student.state}'
                : '${c.teacher.city} · ${c.teacher.state}',
            style: text.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.m),
          if (c.createdAt != null)
            Text(l10n.requestedAt(formatDateTime(c.createdAt!))),
          if (c.respondedAt != null)
            Text(l10n.respondedAt(formatDateTime(c.respondedAt!))),
          if (c.completedAt != null)
            Text(l10n.completedAt(formatDateTime(c.completedAt!))),
          if (c.message.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.m),
            Text(l10n.studentMessage, style: text.labelLarge),
            Text(c.message),
          ],
          const SizedBox(height: AppSpacing.m),
          TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => asTeacher
                    ? StudentProfileScreen(contract: c)
                    : TeacherDetailScreen(teacherId: c.teacherId),
              ),
            ),
            icon: const Icon(Icons.person_outline_rounded),
            label: Text(
              asTeacher ? l10n.viewStudentProfile : l10n.viewTeacherProfile,
            ),
          ),
        ],
      ),
    );
  }
}

/// Próximas aulas desta contratação; concluídas e canceladas vão ao histórico.
class _UpcomingLessons extends ConsumerWidget {
  const _UpcomingLessons({required this.contract});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final proposals = ref.watch(proposalsProvider(contract.id)).value;
    if (proposals == null) return const SizedBox.shrink();
    final agenda = LessonAgenda.build(
      proposals.values,
      uid: ref.watch(currentUidProvider),
      now: ref.watch(nowProvider),
      contracts: {contract.id: contract},
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.nextLessons, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: AppSpacing.s),
        if (agenda.upcoming.isEmpty)
          Text(l10n.noLessonsForContract)
        else
          for (final lesson in agenda.upcoming) LessonTile(lesson: lesson),
        if (agenda.history.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => AgendaScreen.open(context),
              icon: const Icon(Icons.history_rounded),
              label: Text(l10n.contractHistoryLessons(agenda.history.length)),
            ),
          ),
      ],
    );
  }
}
