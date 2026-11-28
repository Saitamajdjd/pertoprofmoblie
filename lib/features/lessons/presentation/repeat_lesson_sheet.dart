import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/time/clock.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/schedule_proposal.dart';
import '../../profile/domain/availability_slot.dart';
import '../../profile/domain/teacher_profile.dart';
import '../../teacher_detail/application/teacher_detail_providers.dart';
import '../application/lessons_providers.dart';
import '../domain/lesson.dart';
import '../domain/lesson_planning.dart';

Future<void> showRepeatLessonSheet(BuildContext context, Lesson lesson) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => RepeatLessonSheet(lesson: lesson),
    );

/// Repetição semanal pedida pelo aluno: mesmos professor e modalidade, dias e
/// horários escolhidos, prévia com alertas (fora da disponibilidade do
/// professor ou em conflito) e envio como propostas pendentes.
class RepeatLessonSheet extends ConsumerStatefulWidget {
  const RepeatLessonSheet({required this.lesson, super.key});
  final Lesson lesson;

  @override
  ConsumerState<RepeatLessonSheet> createState() => _RepeatLessonSheetState();
}

class _RepeatLessonSheetState extends ConsumerState<RepeatLessonSheet> {
  late Set<int> _weekdays = {widget.lesson.startAt.weekday};
  late TimeOfDay _start = TimeOfDay.fromDateTime(widget.lesson.startAt);
  late TimeOfDay _end = TimeOfDay.fromDateTime(widget.lesson.endAt);
  int _weeks = 4;

  int _minutes(TimeOfDay t) => t.hour * 60 + t.minute;

  Future<void> _pick({required bool start}) async {
    final l10n = context.l10n;
    final picked = await showTimePicker(
      context: context,
      initialTime: start ? _start : _end,
      helpText: start ? l10n.repeatStart : l10n.repeatEnd,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => start ? _start = picked : _end = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final lesson = widget.lesson;
    final availability =
        ref
            .watch(teacherDetailProvider(lesson.proposal.teacherId))
            .value
            ?.availabilitySlots ??
        const <AvailabilitySlot>[];
    final busy = [
      ...?ref.watch(myLessonsProvider).value,
      ...?ref.watch(proposalsProvider(lesson.contractId)).value?.values,
    ];
    final candidates = weeklyRepetition(
      base: lesson.proposal,
      weekdays: _weekdays,
      startMinute: _minutes(_start),
      endMinute: _minutes(_end),
      weeks: _weeks,
      now: ref.watch(nowProvider),
      availability: availability,
      busy: busy,
    );
    final toSend = candidates
        .where((c) => c.ok)
        .take(maxRepeatedLessons)
        .toList();
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.repeatTitle, style: text.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.repeatSubtitle(lesson.otherName),
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.l),
          Text(l10n.repeatWeekdays, style: text.titleSmall),
          const SizedBox(height: AppSpacing.s),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [
              for (final entry in AvailabilitySlot.weekdayShortNames.entries)
                FilterChip(
                  key: ValueKey('repetir-dia-${entry.key}'),
                  label: Text(entry.value),
                  selected: _weekdays.contains(entry.key),
                  onSelected: (on) => setState(
                    () => _weekdays = on
                        ? {..._weekdays, entry.key}
                        : ({..._weekdays}..remove(entry.key)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.l),
          Wrap(
            spacing: AppSpacing.m,
            runSpacing: AppSpacing.s,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => _pick(start: true),
                icon: const Icon(Icons.schedule_rounded),
                label: Text('${l10n.repeatStart} ${_start.format(context)}'),
              ),
              OutlinedButton.icon(
                onPressed: () => _pick(start: false),
                icon: const Icon(Icons.schedule_rounded),
                label: Text('${l10n.repeatEnd} ${_end.format(context)}'),
              ),
              DropdownButton<int>(
                key: const ValueKey('repetir-semanas'),
                value: _weeks,
                items: [
                  for (final w in [1, 2, 4, 6, 8])
                    DropdownMenuItem(
                      value: w,
                      child: Text(l10n.repeatWeeks(w)),
                    ),
                ],
                onChanged: (w) => setState(() => _weeks = w ?? _weeks),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.l),
          Text(l10n.repeatPreview, style: text.titleSmall),
          const SizedBox(height: AppSpacing.s),
          if (candidates.isEmpty)
            Text(l10n.repeatNothing)
          else
            for (final c in candidates)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  c.ok
                      ? Icons.event_available_rounded
                      : Icons.warning_amber_rounded,
                  color: c.ok ? AppColors.accent : AppColors.danger,
                ),
                title: Text(
                  l10n.dateAndTimeRange(
                    formatLongDate(c.startAt),
                    formatTime(c.startAt),
                    formatTime(c.endAt),
                  ),
                ),
                subtitle: c.ok
                    ? null
                    : Text(
                        [
                          if (c.outsideAvailability)
                            l10n.repeatOutsideAvailability,
                          if (c.conflict) l10n.repeatConflict,
                        ].join(' · '),
                        style: TextStyle(color: AppColors.danger),
                      ),
              ),
          const SizedBox(height: AppSpacing.s),
          Text(
            l10n.repeatNotice,
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.l),
          FilledButton.icon(
            key: const ValueKey('repetir-enviar'),
            onPressed: toSend.isEmpty
                ? null
                : () async {
                    final navigator = Navigator.of(context);
                    final inputs = [
                      for (final c in toSend)
                        ProposalInput(
                          startAt: c.startAt,
                          endAt: c.endAt,
                          meetingUrl: lesson.meetingUrl,
                          // Mesma modalidade da aula de referência.
                          mode: lesson.mode ?? TeachingMode.online,
                          note: l10n.repeatNote,
                        ),
                    ];
                    final ok = await runAction(
                      context,
                      () => ref
                          .read(contractsRepositoryProvider)
                          .createRepeatedProposals(
                            lesson.contract!,
                            lesson.uid,
                            inputs,
                          ),
                      success: l10n.repeatSent(inputs.length),
                    );
                    if (ok) navigator.pop();
                  },
            icon: const Icon(Icons.repeat_rounded),
            label: Text(l10n.repeatSend(toSend.length)),
          ),
        ],
      ),
    );
  }
}
