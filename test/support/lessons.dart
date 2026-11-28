import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/text/formatters.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/contracts/presentation/widgets/link_text.dart';
import 'package:perto_prof/features/lessons/data/reminder_log.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'etapa_c.dart';
import 'interactions.dart';

/// Apoio aos testes de aulas: relógio controlado, aula confirmada entre Ana
/// e Tina, app de cada participante e ações comuns.
/// Preparação/consulta direta de dados fora do relógio simulado do teste.
Future<T> real<T>(WidgetTester tester, Future<T> Function() action) async =>
    (await tester.runAsync(action)) as T;

const meetUrl = 'https://meet.example.com/aula-ana';

/// Relógio controlado pelo teste (a hora "real" do app nos testes).
class TestClock {
  TestClock(this.now);
  DateTime now;
  DateTime call() => now;
}

/// Aula confirmada entre Ana (aluna) e Tina (professora).
Future<({String contractId, ScheduleProposal lesson})> confirmedLesson(
  WidgetTester tester,
  FakeFirebaseFirestore db, {
  required DateTime start,
  Duration length = const Duration(hours: 1),
  String? url = meetUrl,
  TeachingMode mode = TeachingMode.online,
}) => real(tester, () async {
  final repo = ContractsRepository(db);
  final id = await requestAndAccept(repo);
  final contract = (await repo.watchContract(id).first)!;
  await repo.createProposal(
    contract,
    teacherUid,
    ProposalInput(
      startAt: start,
      endAt: start.add(length),
      meetingUrl: url,
      mode: mode,
    ),
  );
  final pending = (await repo.watchProposals(id).first).values.single;
  await repo.respondProposal(
    contract,
    studentUid,
    pending,
    ProposalStatus.accepted,
  );
  final lesson = (await repo.watchProposals(id).first).values.single;
  return (contractId: id, lesson: lesson);
});

/// Hora cheia daqui a [hours] horas (aulas sempre no futuro "real").
DateTime hoursAhead(int hours) {
  final t = DateTime.now().add(Duration(hours: hours));
  return DateTime(t.year, t.month, t.day, t.hour);
}

Future<void> openApp(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

/// Avança o relógio do app e espera a próxima verificação periódica.
Future<void> advanceTo(
  WidgetTester tester,
  TestClock clock,
  DateTime when,
) async {
  clock.now = when;
  await tester.pump(NowNotifier.tick + const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Widget app(
  FakeFirebaseFirestore db,
  TestClock clock, {
  required bool asTeacher,
  ReminderLog? log,
  List<Uri>? opened,
}) => sessionApp(
  db,
  asTeacher: asTeacher,
  reminderLog: log,
  extra: [
    clockProvider.overrideWithValue(clock.call),
    linkOpenerProvider.overrideWithValue((uri) async {
      opened?.add(uri);
      return true;
    }),
  ],
);

Finder get banner => find.byKey(const ValueKey('lembrete-aula'));

String when(ScheduleProposal p) =>
    '${formatLongDate(p.startAt)}, ${formatTime(p.startAt)} às ${formatTime(p.endAt)}';

Future<void> confirmCancel(WidgetTester tester, {String reason = ''}) async {
  if (reason.isNotEmpty) {
    await tester.enterText(find.byKey(const ValueKey('dialog-text')), reason);
  }
  await tapVisible(
    tester,
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Cancelar aula'),
    ),
  );
}
