import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../application/lessons_providers.dart';
import '../domain/lesson.dart';
import 'lesson_widgets.dart';

/// Agenda de aulas (aluno e professor): próximas aulas e histórico de aulas
/// concluídas e canceladas. Uma aula sai das próximas no horário de término
/// ou assim que é cancelada (pelo próprio usuário ou pela outra parte).
class AgendaView extends ConsumerStatefulWidget {
  const AgendaView({super.key});

  @override
  ConsumerState<AgendaView> createState() => _AgendaViewState();
}

class _AgendaViewState extends ConsumerState<AgendaView> {
  bool _history = false;

  void _showHistory(bool value) {
    setState(() => _history = value);
    // Primeira página do histórico antigo só quando o usuário abre a aba.
    if (value) ref.read(lessonHistoryProvider.notifier).start();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final agenda = ref.watch(lessonAgendaProvider);
    final history = ref.watch(lessonHistoryListProvider);
    final historyState = ref.watch(lessonHistoryProvider);
    final upcoming = agenda.value?.upcoming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.agendaTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.l),
        Align(
          alignment: Alignment.centerLeft,
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.event_rounded),
                label: Text(
                  upcoming == null
                      ? l10n.agendaUpcoming
                      : l10n.agendaUpcomingCount(upcoming.length),
                  key: const ValueKey('agenda-proximas'),
                ),
              ),
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.history_rounded),
                label: Text(
                  agenda.value == null
                      ? l10n.agendaHistory
                      : historyState.hasMore && historyState.started
                      ? l10n.agendaHistoryCountMore(history.length)
                      : l10n.agendaHistoryCount(history.length),
                  key: const ValueKey('agenda-historico'),
                ),
              ),
            ],
            selected: {_history},
            onSelectionChanged: (value) => _showHistory(value.first),
          ),
        ),
        const SizedBox(height: AppSpacing.l),
        if (agenda.value?.offlineSince case final since?)
          Container(
            key: const ValueKey('agenda-offline'),
            margin: const EdgeInsets.only(bottom: AppSpacing.l),
            padding: const EdgeInsets.all(AppSpacing.m),
            decoration: BoxDecoration(
              color: AppColors.warm,
              borderRadius: BorderRadius.circular(AppTokens.smallRadius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cloud_off_rounded),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: Text(
                    '${l10n.offlineAgenda} '
                    '${l10n.offlineSavedAt(formatDateTime(since))}',
                  ),
                ),
              ],
            ),
          ),
        AsyncValueView<LessonAgenda>(
          value: agenda,
          // Recria a consulta em tempo real (ex.: índice ainda em construção).
          onRetry: () => ref.invalidate(myLessonsProvider),
          loadingLabel: l10n.loadingAgenda,
          errorTitle: l10n.agendaErrorTitle,
          retryKey: const ValueKey('agenda-tentar-novamente'),
          data: (agenda) => _history
              ? _HistoryList(lessons: history, state: historyState)
              : _UpcomingList(lessons: agenda.upcoming),
        ),
      ],
    );
  }
}

class _UpcomingList extends StatelessWidget {
  const _UpcomingList({required this.lessons});
  final List<Lesson> lessons;

  @override
  Widget build(BuildContext context) {
    if (lessons.isEmpty) {
      return EmptyState(
        icon: Icons.event_available_outlined,
        title: context.l10n.upcomingEmptyTitle,
        description: context.l10n.upcomingEmptyDescription,
      );
    }
    return CardList(children: [for (final l in lessons) LessonTile(lesson: l)]);
  }
}

/// Histórico paginado: recentes (tempo real) + páginas antigas sob demanda.
class _HistoryList extends ConsumerWidget {
  const _HistoryList({required this.lessons, required this.state});
  final List<Lesson> lessons;
  final LessonHistoryState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final controller = ref.read(lessonHistoryProvider.notifier);
    final firstPageLoading = state.loading && state.older.isEmpty;
    if (lessons.isEmpty && !firstPageLoading && state.error == null) {
      if (!state.started || !state.hasMore) {
        return EmptyState(
          icon: Icons.history_rounded,
          title: l10n.historyEmptyTitle,
          description: l10n.historyEmptyDescription,
        );
      }
    }
    return CardList(
      children: [
        for (final l in lessons) LessonTile(lesson: l),
        if (state.error != null)
          LoadErrorView(
            error: state.error!,
            onRetry: controller.loadMore,
            compact: lessons.isNotEmpty,
            title: l10n.historyLoadError,
            retrying: state.loading,
            retryKey: const ValueKey('historico-tentar-novamente'),
          )
        else if (state.loading)
          LoadingView(label: l10n.historyLoadingMore)
        else if (state.hasMore)
          Center(
            child: OutlinedButton.icon(
              key: const ValueKey('historico-carregar-mais'),
              onPressed: controller.loadMore,
              icon: const Icon(Icons.expand_more_rounded),
              label: Text(l10n.historyLoadMore),
            ),
          )
        else if (lessons.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.m),
            child: Text(
              l10n.historyEnd,
              key: const ValueKey('historico-fim'),
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ),
      ],
    );
  }
}

/// Agenda em tela própria (aberta pelo aluno a partir do Início ou do Perfil).
class AgendaScreen extends StatelessWidget {
  const AgendaScreen({super.key});

  static void open(BuildContext context) => Navigator.of(
    context,
  ).push(MaterialPageRoute<void>(builder: (_) => const AgendaScreen()));

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.myLessons)),
    body: const PageBody(child: AgendaView()),
  );
}

/// Início do aluno: as próximas aulas em destaque, com acesso à agenda.
class NextLessonsCard extends ConsumerWidget {
  const NextLessonsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.watch(lessonAgendaProvider).value;
    if (agenda == null || (agenda.upcoming.isEmpty && agenda.history.isEmpty)) {
      return const SizedBox.shrink();
    }
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final next = agenda.upcoming.take(2).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radius),
          side: BorderSide(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.event_rounded, color: AppColors.primary),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(l10n.nextLessons, style: text.titleMedium),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s),
              if (next.isEmpty)
                Text(l10n.noLessonScheduledNow)
              else
                for (final lesson in next)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(lesson.state.icon, color: AppColors.accent),
                    title: Text(lessonWhen(context, lesson)),
                    subtitle: Text(
                      [
                        lesson.otherName,
                        lesson.state.label,
                        ?lesson.mode?.label,
                      ].join(' · '),
                    ),
                    onTap: () => openLesson(context, lesson),
                  ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('abrir-agenda'),
                  onPressed: () => AgendaScreen.open(context),
                  icon: const Icon(Icons.calendar_month_rounded),
                  label: Text(l10n.openAgenda),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Atalho usado no Perfil do aluno.
class AgendaShortcut extends StatelessWidget {
  const AgendaShortcut({super.key});

  @override
  Widget build(BuildContext context) => ListTile(
    leading: const Icon(Icons.calendar_month_rounded),
    title: Text(context.l10n.myLessons),
    subtitle: Text(context.l10n.myLessonsSubtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () => AgendaScreen.open(context),
  );
}
