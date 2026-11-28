import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/teaching_mode_badge.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/contract.dart';
import '../../contracts/domain/schedule_proposal.dart';
import '../../../core/time/clock.dart';
import '../application/lessons_providers.dart';
import '../data/agenda_cache.dart';
import '../domain/lesson.dart';
import 'lesson_widgets.dart';

/// Mostra, dentro do app, os lembretes de aula 30 minutos antes e no horário
/// de início, para aluno e professor.
///
/// Limitação (plano Spark, sem servidor): os avisos aparecem enquanto o app
/// está aberto; ao abrir o app, o lembrete em vigor aparece na hora. Cada
/// lembrete é exibido uma vez por aparelho. Se a aula for cancelada ou
/// remarcada, o lembrete pendente deixa de existir e o aviso aberto é fechado.
///
/// Também corrige dados antigos: aulas futuras que ficaram confirmadas em
/// contratações já encerradas (antes do cancelamento automático) são
/// canceladas, com registro, para sumirem das duas agendas.
class LessonReminderHost extends ConsumerStatefulWidget {
  const LessonReminderHost({required this.child, super.key});
  final Widget child;

  @override
  ConsumerState<LessonReminderHost> createState() => _LessonReminderHostState();
}

class _LessonReminderHostState extends ConsumerState<LessonReminderHost> {
  String? _bannerKey;
  ScaffoldMessengerState? _messenger;

  /// Contratações já corrigidas nesta sessão (evita repetir a gravação).
  final _repaired = <String>{};

  @override
  void initState() {
    super.initState();
    ref.listenManual(dueRemindersProvider, (_, _) => _schedule());
    ref.listenManual(shownRemindersProvider, (_, _) => _schedule());
    ref.listenManual(
      lessonAgendaProvider,
      (_, next) => _repairEndedContracts(next.value),
      fireImmediately: true,
    );
    // Prazo de 24 h dos pedidos de encerramento (a cada mudança e a cada
    // verificação periódica do relógio).
    ref.listenManual(
      myContractsProvider,
      (_, _) => _closeExpiredEndRequests(),
      fireImmediately: true,
    );
    ref.listenManual(nowProvider, (_, _) => _closeExpiredEndRequests());
    // Guarda a última agenda recebida do servidor para consulta sem internet.
    ref.listenManual(myLessonsProvider, (_, next) {
      final lessons = next.value;
      final uid = ref.read(currentUidProvider);
      if (lessons == null || next.hasError || uid.isEmpty) return;
      ref
          .read(agendaCacheStoreProvider)
          .save(
            uid,
            CachedAgenda(
              lessons: lessons,
              contracts: {
                for (final c
                    in ref.read(myContractsProvider).value ??
                        const <Contract>[])
                  c.id: c,
              },
              savedAt: ref.read(clockProvider)(),
            ),
          );
    });
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
  }

  @override
  void dispose() {
    if (_bannerKey != null) _messenger?.hideCurrentMaterialBanner();
    super.dispose();
  }

  /// Pedidos de encerramento sem resposta há 24 h ou mais: encerra a
  /// contratação (plano Spark, sem servidor: quem estiver com o app aberto
  /// registra; as regras conferem o prazo pela hora do servidor). Em caso de
  /// falha (ex.: sem conexão), tenta de novo depois de alguns minutos.
  final _closingExpired = <String, DateTime>{};

  void _closeExpiredEndRequests() {
    final uid = ref.read(currentUidProvider);
    final now = ref.read(clockProvider)();
    for (final c in ref.read(myContractsProvider).value ?? const <Contract>[]) {
      if (!c.endExpired(now)) continue;
      final last = _closingExpired[c.id];
      if (last != null && now.difference(last) < const Duration(minutes: 2)) {
        continue;
      }
      _closingExpired[c.id] = now;
      ref
          .read(contractsRepositoryProvider)
          .completeExpiredEndRequest(c.id, uid)
          .then<void>((_) {}, onError: (Object e) => AppLogger.error('end', e));
    }
  }

  void _repairEndedContracts(LessonAgenda? agenda) {
    if (agenda == null) return;
    final uid = ref.read(currentUidProvider);
    for (final lesson in agenda.upcoming) {
      final contract = lesson.contract;
      if (contract == null ||
          contract.status != ContractStatus.completed ||
          lesson.proposal.status != ProposalStatus.accepted ||
          !_repaired.add(contract.id)) {
        continue;
      }
      ref
          .read(contractsRepositoryProvider)
          .cancelLessonsOfEndedContract(contract, uid)
          .then<void>(
            (_) {},
            // Sem permissão/conexão agora: tenta de novo na próxima sessão.
            onError: (Object _) => _repaired.remove(contract.id),
          );
    }
  }

  /// Fora da fase de construção: mostrar um aviso altera outro widget.
  void _schedule() => scheduleMicrotask(() {
    if (mounted) _sync(ref.read(dueRemindersProvider));
  });

  void _sync(List<LessonReminder> due) {
    final shown = ref.read(shownRemindersProvider);
    if (shown == null) return; // registro do aparelho ainda carregando
    if (_bannerKey != null && !due.any((r) => r.key == _bannerKey)) {
      _messenger?.hideCurrentMaterialBanner();
      _bannerKey = null;
    }
    final fresh = due.where((r) => !shown.contains(r.key)).toList();
    if (fresh.isEmpty) return;
    ref
        .read(shownRemindersProvider.notifier)
        .markShown(fresh.map((r) => r.key));
    _show(fresh.last);
  }

  void _show(LessonReminder reminder) {
    final messenger = _messenger;
    if (messenger == null) return;
    final l10n = context.l10n;
    final lesson = reminder.lesson;
    final url = lesson.meetingUrl;
    _bannerKey = reminder.key;
    void close() {
      messenger.hideCurrentMaterialBanner();
      _bannerKey = null;
    }

    messenger
      ..hideCurrentMaterialBanner()
      ..showMaterialBanner(
        MaterialBanner(
          key: const ValueKey('lembrete-aula'),
          backgroundColor: AppColors.paleBlue,
          leading: Icon(
            Icons.notifications_active_rounded,
            color: AppColors.primary,
          ),
          // Altura limitada e rolável: telas pequenas e texto ampliado.
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.25,
            ),
            child: SingleChildScrollView(
              child: Semantics(
                liveRegion: true,
                child: ReminderSummary(reminder: reminder),
              ),
            ),
          ),
          actions: [
            if (url != null)
              TextButton(
                onPressed: () {
                  close();
                  joinMeeting(context, ref, url);
                },
                child: Text(l10n.joinMeeting),
              ),
            // Confirmar presença (opcional: não confirmar não cancela). No
            // máximo 3 ações no aviso (telas pequenas/texto ampliado): com
            // link, a confirmação fica em "Ver aula" e nos Lembretes de aula.
            if (url == null &&
                lesson.contract != null &&
                lesson.proposal.confirmedAtOf(lesson.uid) == null)
              TextButton(
                key: const ValueKey('lembrete-confirmar-presenca'),
                onPressed: () {
                  close();
                  final messenger = _messenger;
                  ref
                      .read(contractsRepositoryProvider)
                      .confirmPresence(
                        lesson.contract!,
                        lesson.uid,
                        lesson.proposal,
                      )
                      .then(
                        (_) => messenger?.showSnackBar(
                          SnackBar(
                            content: Text(l10n.presenceConfirmedSuccess),
                          ),
                        ),
                        onError: (Object e) => messenger?.showSnackBar(
                          SnackBar(content: Text(friendlyError(e))),
                        ),
                      );
                },
                child: Text(l10n.confirmPresence),
              ),
            TextButton(
              onPressed: () {
                close();
                openLesson(context, lesson);
              },
              child: Text(l10n.viewLesson),
            ),
            // Só fecha o aviso: a aula continua agendada (para cancelar,
            // use "Cancelar aula" nos detalhes).
            TextButton(onPressed: close, child: Text(l10n.closeNotice)),
          ],
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Título, participante, data, horário e link de um lembrete.
class ReminderSummary extends StatelessWidget {
  const ReminderSummary({required this.reminder, super.key});
  final LessonReminder reminder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final lesson = reminder.lesson;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(reminder.title, style: text.titleSmall),
        Text(l10n.participant(lesson.otherRole, lesson.otherName)),
        Text(lessonWhen(context, lesson)),
        if (lesson.meetingUrl != null)
          Text(
            l10n.reminderLink(lesson.meetingUrl!),
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
      ],
    );
  }
}

/// Lembretes em vigor no topo dos Avisos.
class LessonRemindersSection extends ConsumerWidget {
  const LessonRemindersSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final due = ref.watch(dueRemindersProvider);
    if (due.isEmpty) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.l10n.remindersSection, style: text.titleMedium),
          const SizedBox(height: AppSpacing.s),
          for (final reminder in due.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s),
              child: Material(
                color: AppColors.paleBlue,
                borderRadius: BorderRadius.circular(AppTokens.smallRadius),
                child: InkWell(
                  key: ValueKey('lembrete-${reminder.key}'),
                  borderRadius: BorderRadius.circular(AppTokens.smallRadius),
                  onTap: () => openLesson(context, reminder.lesson),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.notifications_active_rounded,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: AppSpacing.m),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ReminderSummary(reminder: reminder),
                              if (reminder.lesson.proposal.confirmedAtOf(
                                    reminder.lesson.uid,
                                  ) ==
                                  null) ...[
                                const SizedBox(height: AppSpacing.s),
                                ConfirmPresenceButton(lesson: reminder.lesson),
                              ],
                            ],
                          ),
                        ),
                        if (reminder.lesson.mode != null)
                          Icon(
                            reminder.lesson.mode!.icon,
                            color: reminder.lesson.mode!.color,
                            semanticLabel: reminder.lesson.mode!.label,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
