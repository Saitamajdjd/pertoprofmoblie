import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/teaching_mode_badge.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/chat_message.dart';
import '../../contracts/domain/contract.dart';
import '../../contracts/domain/schedule_proposal.dart';
import '../../contracts/presentation/widgets/link_text.dart';
import '../data/ics_export.dart';
import '../domain/lesson.dart';
import '../domain/lesson_ics.dart';
import 'lesson_detail_screen.dart';

void openLesson(BuildContext context, Lesson lesson) =>
    openLessonById(context, lesson.contractId, lesson.id);

void openLessonById(
  BuildContext context,
  String contractId,
  String proposalId,
) => Navigator.of(context).push(
  MaterialPageRoute<void>(
    builder: (_) =>
        LessonDetailScreen(contractId: contractId, proposalId: proposalId),
  ),
);

/// `sábado, 5 de dezembro de 2026, 14:00 às 15:00`.
String lessonWhen(BuildContext context, Lesson lesson) =>
    context.l10n.dateAndTimeRange(
      formatLongDate(lesson.startAt),
      formatTime(lesson.startAt),
      formatTime(lesson.endAt),
    );

/// `14:00 às 15:00`.
String lessonTimes(BuildContext context, DateTime start, DateTime end) =>
    context.l10n.timeRange(formatTime(start), formatTime(end));

/// Situação da aula com ícone e texto (não depende só da cor).
class LessonStateChip extends StatelessWidget {
  const LessonStateChip({required this.state, super.key});
  final LessonState state;

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (state) {
      LessonState.scheduled => (AppColors.secondary, AppColors.paleBlue),
      LessonState.inProgress => (AppColors.accent, AppColors.paleMint),
      LessonState.completed => (AppColors.muted, AppColors.background),
      LessonState.cancelled => (AppColors.danger, AppColors.dangerSurface),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(state.icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            state.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Modalidade da aula (presencial/online) ou "a combinar" em aulas antigas.
class LessonModeBadge extends StatelessWidget {
  const LessonModeBadge({required this.lesson, super.key});
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final mode = lesson.mode;
    if (mode == null) {
      return Text(
        context.l10n.modeToBeAgreed,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: AppColors.muted),
      );
    }
    return TeachingModeBadge(mode: mode);
  }
}

/// Item da agenda: dia, horário, outro participante, modalidade, link e
/// situação. Ocupa sempre a largura da lista; toque abre os detalhes.
class LessonTile extends StatelessWidget {
  const LessonTile({required this.lesson, super.key});
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final cancelled = lesson.state == LessonState.cancelled;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.m),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radius),
          side: BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          key: ValueKey('aula-${lesson.id}'),
          borderRadius: BorderRadius.circular(AppTokens.radius),
          onTap: () => openLesson(context, lesson),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Column(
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
                const SizedBox(height: 10),
                Text(formatLongDate(lesson.startAt), style: text.titleMedium),
                Text(
                  lessonTimes(context, lesson.startAt, lesson.endAt),
                  style: text.bodyLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.participant(lesson.otherRole, lesson.otherName)),
                // Link só para aulas que ainda vão acontecer: aula cancelada
                // não aparece como reunião disponível.
                if (lesson.meetingUrl != null && lesson.state.isUpcoming) ...[
                  const SizedBox(height: AppSpacing.xs),
                  LinkText(text: l10n.meetingLink(lesson.meetingUrl!)),
                ],
                if (cancelled && lesson.cancelledByLabel != null)
                  Text(
                    l10n.cancelledBy(lesson.cancelledByLabel!),
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                // Presença: o professor acompanha a confirmação do aluno.
                if (lesson.state.isUpcoming)
                  for (final line in presenceLines(context, lesson))
                    Text(
                      line,
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Situação da confirmação de presença dos dois lados. Não confirmar não é
/// cancelar: a ausência aparece só como "ainda não confirmou".
List<String> presenceLines(BuildContext context, Lesson lesson) {
  final l10n = context.l10n;
  final p = lesson.proposal;
  final mine = p.confirmedAtOf(lesson.uid);
  final other = p.confirmedAtOf(lesson.asTeacher ? p.studentId : p.teacherId);
  return [
    if (mine != null) l10n.presenceConfirmedByYou,
    other != null
        ? l10n.presenceConfirmedBy(lesson.otherName)
        : l10n.presenceNotConfirmed(lesson.otherName),
  ];
}

/// Confirma a presença do usuário na aula (lembretes e detalhes).
class ConfirmPresenceButton extends ConsumerWidget {
  const ConfirmPresenceButton({required this.lesson, super.key});
  final Lesson lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return OutlinedButton.icon(
      key: ValueKey('confirmar-presenca-${lesson.id}'),
      onPressed: lesson.contract == null
          ? null
          : () => runAction(
              context,
              () => ref
                  .read(contractsRepositoryProvider)
                  .confirmPresence(
                    lesson.contract!,
                    lesson.uid,
                    lesson.proposal,
                  ),
              success: l10n.presenceConfirmedSuccess,
            ),
      icon: const Icon(Icons.how_to_reg_outlined),
      label: Text(l10n.confirmPresence),
    );
  }
}

/// Exporta a aula em .ics para a agenda do celular/computador.
class AddToCalendarButton extends StatelessWidget {
  const AddToCalendarButton({required this.lesson, super.key});
  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return OutlinedButton.icon(
      key: const ValueKey('adicionar-calendario'),
      onPressed: () async {
        final messenger = ScaffoldMessenger.maybeOf(context);
        final ics = buildLessonIcs(lesson);
        final saved = await saveIcsFile('aula-pertoprof.ics', ics);
        if (!saved) {
          // Sem download pelo navegador: copia o conteúdo do arquivo.
          await Clipboard.setData(ClipboardData(text: ics));
        }
        // O resultado desta ação substitui avisos anteriores na hora.
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(saved ? l10n.icsDownloaded : l10n.icsCopied),
            ),
          );
      },
      icon: const Icon(Icons.event_note_outlined),
      label: Text(l10n.addToCalendar),
    );
  }
}

/// Abre o link da reunião no aplicativo de videochamada/navegador.
class JoinMeetingButton extends ConsumerWidget {
  const JoinMeetingButton({required this.url, super.key});
  final String url;

  @override
  Widget build(BuildContext context, WidgetRef ref) => FilledButton.icon(
    key: const ValueKey('entrar-reuniao'),
    onPressed: () => joinMeeting(context, ref, url),
    icon: const Icon(Icons.videocam_rounded),
    label: Text(context.l10n.joinMeeting),
  );
}

Future<void> joinMeeting(
  BuildContext context,
  WidgetRef ref,
  String url,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final message = context.l10n.linkOpenError;
  final uri = Uri.tryParse(url);
  final opened =
      uri != null &&
      isValidMeetingUrl(url) &&
      await ref.read(linkOpenerProvider)(uri);
  if (!opened) {
    messenger?.showSnackBar(SnackBar(content: Text(message)));
  }
}

/// Cancela uma aula confirmada que ainda não começou: pede confirmação e um
/// motivo opcional. A aula continua no histórico como cancelada.
class CancelLessonButton extends ConsumerWidget {
  const CancelLessonButton({
    required this.contract,
    required this.lesson,
    super.key,
  });
  final Contract contract;
  final ScheduleProposal lesson;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!contract.chatOpen ||
        lesson.status != ProposalStatus.accepted ||
        lesson.isExpired(ref.watch(nowProvider))) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    return TextButton.icon(
      key: ValueKey('cancelar-aula-${lesson.id}'),
      style: TextButton.styleFrom(foregroundColor: AppColors.danger),
      onPressed: () async {
        final reason = await askText(
          context,
          title: l10n.cancelLessonQuestion,
          label: l10n.reasonOptional,
          hint: l10n.cancelLessonHint,
          confirmLabel: l10n.cancelLesson,
        );
        if (reason == null || !context.mounted) return;
        // Lidos antes: ao cancelar, este botão sai da tela.
        final uid = ref.read(currentUidProvider);
        final repo = ref.read(contractsRepositoryProvider);
        await runAction(
          context,
          () => repo.cancelLesson(contract, uid, lesson, reason),
          success: l10n.cancelLessonSuccess,
        );
      },
      icon: const Icon(Icons.event_busy_outlined, size: 18),
      label: Text(l10n.cancelLesson),
    );
  }
}
