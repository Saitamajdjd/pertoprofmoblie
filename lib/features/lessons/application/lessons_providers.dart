import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/clock.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/data/contracts_repository.dart';
import '../../contracts/domain/contract.dart';
import '../../contracts/domain/schedule_proposal.dart';
import '../../profile/domain/user_role.dart';
import '../data/agenda_cache.dart';
import '../data/reminder_log.dart';
import '../domain/lesson.dart';
import '../domain/teacher_stats.dart';

/// Início da janela em tempo real, fixo durante a sessão: 12 horas (duração
/// máxima de uma aula) antes de abrir o app. Tudo o que começa a partir daí
/// vem da janela; o que começou antes vem do histórico paginado, sem lacunas
/// nem repetições entre as duas consultas.
final lessonWindowStartProvider = Provider<DateTime>((ref) {
  ref.watch(currentUidProvider);
  return ref.read(clockProvider)().subtract(maxLessonDuration);
});

/// Propostas/aulas do usuário a partir de [lessonWindowStartProvider], em
/// tempo real (o cancelamento feito pela outra parte aparece na hora).
final myLessonsProvider = StreamProvider.autoDispose<List<ScheduleProposal>>((
  ref,
) {
  final uid = ref.watch(currentUidProvider);
  final role = ref.watch(currentRoleProvider);
  if (uid.isEmpty || role == null) return Stream.value(const []);
  return ref
      .watch(contractsRepositoryProvider)
      .watchLessonWindow(
        uid,
        asTeacher: role == UserRole.teacher,
        since: ref.watch(lessonWindowStartProvider),
      );
});

Map<String, Contract> _contractsById(Ref ref) => {
  for (final c in ref.watch(myContractsProvider).value ?? const <Contract>[])
    c.id: c,
};

/// Próximas aulas e histórico recente, recalculados a cada mudança nos dados
/// e a cada [NowNotifier.tick] (aula que terminou passa sozinha ao histórico).
final lessonAgendaProvider = Provider.autoDispose<AsyncValue<LessonAgenda>>((
  ref,
) {
  final uid = ref.watch(currentUidProvider);
  final now = ref.watch(nowProvider);
  final contracts = _contractsById(ref);
  final live = ref.watch(myLessonsProvider);
  if (live.hasValue && !live.hasError) {
    return AsyncData(
      LessonAgenda.build(
        live.requireValue,
        uid: uid,
        now: now,
        contracts: contracts,
      ),
    );
  }
  // Sem resposta do servidor (falha ou mais de alguns segundos esperando):
  // mostra a última agenda salva no aparelho, marcada como desatualizada.
  final cached = ref.watch(cachedAgendaProvider).value;
  if (cached != null && (live.hasError || ref.watch(_liveTimeoutProvider))) {
    return AsyncData(
      LessonAgenda.build(
        cached.lessons,
        uid: uid,
        now: now,
        contracts: {...cached.contracts, ...contracts},
        offlineSince: cached.savedAt,
      ),
    );
  }
  return live.whenData(
    (proposals) =>
        LessonAgenda.build(proposals, uid: uid, now: now, contracts: contracts),
  );
});

/// Tempo de espera pela agenda em tempo real antes de usar a cópia salva.
const offlineFallbackDelay = Duration(seconds: 4);

final _liveTimeoutProvider = NotifierProvider.autoDispose<_LiveTimeout, bool>(
  _LiveTimeout.new,
);

class _LiveTimeout extends Notifier<bool> {
  @override
  bool build() {
    final timer = Timer(offlineFallbackDelay, () => state = true);
    ref.onDispose(timer.cancel);
    return false;
  }
}

/// Última agenda salva no aparelho para o usuário atual.
final cachedAgendaProvider = FutureProvider.autoDispose<CachedAgenda?>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid.isEmpty) return null;
  return ref.watch(agendaCacheStoreProvider).load(uid);
});

/// Lembretes em vigor (30 minutos antes e no início de cada aula confirmada).
final dueRemindersProvider = Provider.autoDispose<List<LessonReminder>>((ref) {
  final agenda = ref.watch(lessonAgendaProvider).value;
  if (agenda == null) return const [];
  return dueReminders(agenda.upcoming, ref.watch(nowProvider));
});

/// Páginas antigas do histórico (antes da janela em tempo real).
class LessonHistoryState {
  const LessonHistoryState({
    this.older = const [],
    this.started = false,
    this.loading = false,
    this.hasMore = true,
    this.error,
    this.cursor,
  });

  /// Documentos já carregados, do mais recente para o mais antigo.
  final List<ScheduleProposal> older;

  /// Se a primeira página já foi pedida.
  final bool started;
  final bool loading;
  final bool hasMore;
  final Object? error;
  final DocumentSnapshot<Map<String, dynamic>>? cursor;

  LessonHistoryState copyWith({
    List<ScheduleProposal>? older,
    bool? started,
    bool? loading,
    bool? hasMore,
    Object? error,
    bool clearError = false,
    DocumentSnapshot<Map<String, dynamic>>? cursor,
  }) => LessonHistoryState(
    older: older ?? this.older,
    started: started ?? this.started,
    loading: loading ?? this.loading,
    hasMore: hasMore ?? this.hasMore,
    error: clearError ? null : error ?? this.error,
    cursor: cursor ?? this.cursor,
  );
}

/// Aulas por página do histórico (substituível nos testes).
final lessonHistoryPageSizeProvider = Provider<int>(
  (ref) => lessonHistoryPageSize,
);

final lessonHistoryProvider =
    NotifierProvider.autoDispose<LessonHistoryController, LessonHistoryState>(
      LessonHistoryController.new,
    );

class LessonHistoryController extends Notifier<LessonHistoryState> {
  @override
  LessonHistoryState build() {
    // Nova sessão/janela: recomeça do zero.
    ref.watch(currentUidProvider);
    ref.watch(currentRoleProvider);
    ref.watch(lessonWindowStartProvider);
    return const LessonHistoryState();
  }

  /// Primeira página, se ainda não foi carregada.
  Future<void> start() async {
    if (!state.started) await loadMore();
  }

  /// Próxima página. Ignorada enquanto outra está carregando (sem pedidos
  /// duplicados) ou quando não há mais registros. Em caso de erro, o que já
  /// foi carregado continua na tela e a mesma página pode ser pedida de novo.
  Future<void> loadMore() async {
    if (state.loading || (state.started && !state.hasMore)) return;
    final uid = ref.read(currentUidProvider);
    final role = ref.read(currentRoleProvider);
    if (uid.isEmpty || role == null) return;
    state = state.copyWith(started: true, loading: true, clearError: true);
    try {
      final page = await ref
          .read(contractsRepositoryProvider)
          .fetchLessonHistory(
            uid,
            asTeacher: role == UserRole.teacher,
            before: ref.read(lessonWindowStartProvider),
            after: state.cursor,
            pageSize: ref.read(lessonHistoryPageSizeProvider),
          );
      if (!ref.mounted) return;
      final known = {for (final p in state.older) p.id};
      state = state.copyWith(
        older: [
          ...state.older,
          for (final p in page.lessons)
            if (known.add(p.id)) p,
        ],
        loading: false,
        hasMore: page.hasMore,
        cursor: page.cursor,
      );
    } on Object catch (error) {
      if (!ref.mounted) return;
      state = state.copyWith(loading: false, error: error);
    }
  }
}

/// Histórico completo exibido: aulas recentes da janela em tempo real
/// seguidas das páginas antigas, sem repetições e do mais recente ao mais
/// antigo. Canceladas e concluídas mantêm estados distintos.
final lessonHistoryListProvider = Provider.autoDispose<List<Lesson>>((ref) {
  final recent = ref.watch(lessonAgendaProvider).value?.history ?? const [];
  final older = ref.watch(lessonHistoryProvider).older;
  final uid = ref.watch(currentUidProvider);
  final now = ref.watch(nowProvider);
  final contracts = _contractsById(ref);
  final seen = {for (final l in recent) l.id};
  return [
    ...recent,
    for (final p in older)
      if (seen.add(p.id))
        if (lessonStateAt(p, now) case final state?)
          Lesson(
            proposal: p,
            state: state,
            uid: uid,
            contract: contracts[p.contractId],
          ),
  ];
});

/// Aulas desde o início do período do resumo (consulta única por sessão).
final _statsLessonsProvider =
    FutureProvider.autoDispose<List<ScheduleProposal>>((ref) {
      final uid = ref.watch(currentUidProvider);
      if (uid.isEmpty) return const [];
      return ref
          .watch(contractsRepositoryProvider)
          .fetchLessonsSince(
            uid,
            asTeacher: true,
            since: TeacherStats.periodStart(ref.read(clockProvider)()),
          );
    }, retry: (_, _) => null);

/// Resumo do painel do professor: consulta do período + janela em tempo real
/// (aulas novas, canceladas ou terminadas atualizam os números na hora).
final teacherStatsProvider = Provider.autoDispose<AsyncValue<TeacherStats>>((
  ref,
) {
  final period = ref.watch(_statsLessonsProvider);
  final live = ref.watch(myLessonsProvider).value ?? const [];
  final contracts = ref.watch(myContractsProvider).value ?? const <Contract>[];
  final now = ref.watch(nowProvider);
  return period.whenData(
    (past) => TeacherStats.compute(
      // A janela em tempo real tem a versão mais recente de cada aula.
      lessons: [...past, ...live],
      contracts: contracts,
      now: now,
    ),
  );
});

/// Refaz a consulta do resumo (botão "Tentar novamente").
void retryTeacherStats(WidgetRef ref) => ref.invalidate(_statsLessonsProvider);

final reminderLogProvider = Provider<ReminderLog>(
  (ref) => SharedPreferencesReminderLog(),
);

/// Lembretes já exibidos neste aparelho; `null` enquanto carrega.
final shownRemindersProvider =
    NotifierProvider<ShownRemindersController, Set<String>?>(
      ShownRemindersController.new,
    );

class ShownRemindersController extends Notifier<Set<String>?> {
  @override
  Set<String>? build() {
    ref.read(reminderLogProvider).load().then((keys) {
      if (ref.mounted) state = {...?state, ...keys};
    });
    return null;
  }

  /// Marca como exibidos e salva (sem duplicar gravações desnecessárias).
  void markShown(Iterable<String> keys) {
    final current = state ?? const <String>{};
    final next = pruneReminderKeys({
      ...current,
      ...keys,
    }, ref.read(clockProvider)());
    if (next.length == current.length && next.containsAll(current)) return;
    state = next;
    ref.read(reminderLogProvider).save(next);
  }
}
