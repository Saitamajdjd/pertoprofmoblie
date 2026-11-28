import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/contract.dart';
import '../../contracts/presentation/chat_screen.dart';
import '../../contracts/presentation/widgets/link_text.dart';
import '../../profile/domain/teacher_profile.dart';
import '../domain/lesson.dart';
import 'lesson_widgets.dart';
import 'repeat_lesson_sheet.dart';

/// Detalhes de uma aula (próxima, em andamento, concluída ou cancelada), em
/// tempo real: se a outra parte cancelar, a tela mostra na hora.
class LessonDetailScreen extends ConsumerWidget {
  const LessonDetailScreen({
    required this.contractId,
    required this.proposalId,
    super.key,
  });
  final String contractId, proposalId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final contract = ref.watch(contractProvider(contractId));
    final proposals = ref.watch(proposalsProvider(contractId));
    final uid = ref.watch(currentUidProvider);
    final now = ref.watch(nowProvider);
    // As duas leituras juntas: erro de qualquer uma oferece nova tentativa.
    final combined = switch ((contract, proposals)) {
      (AsyncValue(:final error?, :final stackTrace?), _) ||
      (
        _,
        AsyncValue(:final error?, :final stackTrace?),
      ) => AsyncError<Contract?>(error, stackTrace),
      (AsyncData(:final value), AsyncData()) => AsyncData<Contract?>(value),
      _ => const AsyncLoading<Contract?>(),
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.lessonDetailsTitle)),
      body: PageBody(
        child: AsyncValueView<Contract?>(
          value: combined,
          onRetry: () {
            ref.invalidate(contractProvider(contractId));
            ref.invalidate(proposalsProvider(contractId));
          },
          loadingLabel: l10n.loadingLesson,
          errorTitle: l10n.lessonLoadError,
          data: (c) {
            final p = proposals.value?[proposalId];
            final state = p == null ? null : lessonStateAt(p, now);
            if (c == null || p == null || state == null) {
              return EmptyState(
                icon: Icons.event_busy_outlined,
                title: l10n.lessonNotFound,
                description: l10n.lessonNotFoundDescription,
              );
            }
            return _Details(
              lesson: Lesson(proposal: p, state: state, uid: uid, contract: c),
            );
          },
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.lesson});
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final p = lesson.proposal;
    final contract = lesson.contract!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: AppSpacing.s,
          runSpacing: AppSpacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            LessonStateChip(state: lesson.state),
            LessonModeBadge(lesson: lesson),
          ],
        ),
        const SizedBox(height: AppSpacing.l),
        Text(formatLongDate(lesson.startAt), style: text.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(
          lessonTimes(context, lesson.startAt, lesson.endAt),
          style: text.titleMedium,
        ),
        const SizedBox(height: AppSpacing.l),
        _Line(
          icon: Icons.person_outline_rounded,
          text: l10n.participant(lesson.otherRole, lesson.otherName),
        ),
        if (lesson.meetingUrl != null && lesson.state.isUpcoming)
          _Line(
            icon: Icons.link_rounded,
            child: LinkText(text: l10n.meetingLink(lesson.meetingUrl!)),
          )
        else if (lesson.mode == TeachingMode.online && lesson.state.isUpcoming)
          _Line(icon: Icons.link_off_rounded, text: l10n.meetingLinkMissing),
        if (p.note.isNotEmpty)
          _Line(icon: Icons.notes_rounded, text: l10n.noteLabel(p.note)),
        if (lesson.state == LessonState.cancelled) ...[
          _Line(
            icon: Icons.event_busy_rounded,
            text: switch ((lesson.cancelledByLabel, p.cancelledAt)) {
              (final by?, final at?) => l10n.cancelledByAt(
                by,
                formatDateTime(at),
              ),
              (final by?, null) => l10n.cancelledBy(by),
              _ => l10n.cancelled,
            },
          ),
          if ((p.responseNote ?? '').isNotEmpty)
            _Line(
              icon: Icons.info_outline_rounded,
              text: l10n.reasonLabel(p.responseNote!),
            ),
        ],
        if (lesson.state == LessonState.completed)
          _Line(icon: Icons.task_alt_rounded, text: l10n.lessonCompletedNote),
        if (lesson.state.isUpcoming)
          for (final line in presenceLines(context, lesson))
            _Line(icon: Icons.how_to_reg_outlined, text: line),
        const SizedBox(height: AppSpacing.l),
        Wrap(
          spacing: AppSpacing.m,
          runSpacing: AppSpacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (lesson.meetingUrl != null && lesson.state.isUpcoming)
              JoinMeetingButton(url: lesson.meetingUrl!),
            if (lesson.state.isUpcoming && p.confirmedAtOf(lesson.uid) == null)
              ConfirmPresenceButton(lesson: lesson),
            if (lesson.state.isUpcoming) AddToCalendarButton(lesson: lesson),
            if (!lesson.asTeacher &&
                contract.chatOpen &&
                lesson.state != LessonState.cancelled)
              OutlinedButton.icon(
                key: const ValueKey('repetir-aula'),
                onPressed: () => showRepeatLessonSheet(context, lesson),
                icon: const Icon(Icons.repeat_rounded),
                label: Text(l10n.repeatWeekly),
              ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ChatScreen(contractId: lesson.contractId),
                ),
              ),
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: Text(l10n.openChat),
            ),
            CancelLessonButton(contract: contract, lesson: p),
          ],
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, this.text, this.child});
  final IconData icon;
  final String? text;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.s),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppColors.muted),
        const SizedBox(width: 10),
        Expanded(child: child ?? Text(text!)),
      ],
    ),
  );
}
