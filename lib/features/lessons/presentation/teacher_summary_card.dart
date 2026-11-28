import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../application/lessons_providers.dart';
import '../domain/teacher_stats.dart';
import 'lesson_widgets.dart';

/// Resumo do painel do professor: aulas da semana, horas realizadas, alunos
/// ativos, solicitações pendentes e próximas aulas.
class TeacherSummaryCard extends ConsumerWidget {
  const TeacherSummaryCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final next =
        ref.watch(lessonAgendaProvider).value?.upcoming.take(3).toList() ??
        const [];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.summaryTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.m),
          AsyncValueView<TeacherStats>(
            value: ref.watch(teacherStatsProvider),
            onRetry: () => retryTeacherStats(ref),
            loadingLabel: l10n.summaryLoading,
            data: (s) => Wrap(
              spacing: AppSpacing.m,
              runSpacing: AppSpacing.m,
              children: [
                _Stat(
                  key: const ValueKey('resumo-aulas-semana'),
                  icon: Icons.event_rounded,
                  value: '${s.lessonsThisWeek}',
                  label: l10n.summaryLessonsThisWeek,
                ),
                _Stat(
                  key: const ValueKey('resumo-horas'),
                  icon: Icons.timer_outlined,
                  value: _hours(s.hoursLast30Days),
                  label: l10n.summaryHours,
                ),
                _Stat(
                  key: const ValueKey('resumo-alunos'),
                  icon: Icons.people_outline_rounded,
                  value: '${s.activeStudents}',
                  label: l10n.summaryActiveStudents,
                ),
                _Stat(
                  key: const ValueKey('resumo-solicitacoes'),
                  icon: Icons.inbox_outlined,
                  value: '${s.pendingRequests}',
                  label: l10n.summaryPending,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.l),
          Text(l10n.nextLessons, style: Theme.of(context).textTheme.titleSmall),
          if (next.isEmpty)
            Text(l10n.noLessonScheduledNow)
          else
            for (final lesson in next)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(lesson.state.icon, color: AppColors.accent),
                title: Text(lessonWhen(context, lesson)),
                subtitle: Text(lesson.otherName),
                onTap: () => openLesson(context, lesson),
              ),
        ],
      ),
    );
  }

  /// `1,5` (vírgula decimal, sem zeros desnecessários).
  static String _hours(double h) =>
      (h == h.roundToDouble() ? h.toStringAsFixed(0) : h.toStringAsFixed(1))
          .replaceAll('.', ',');
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.icon,
    required this.value,
    required this.label,
    super.key,
  });
  final IconData icon;
  final String value, label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 132),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.m),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.smallRadius),
          border: Border.all(color: AppColors.border),
        ),
        child: Semantics(
          label: '$label: $value',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(height: AppSpacing.xs),
              Text(value, style: text.headlineSmall),
              Text(
                label,
                style: text.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
