import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/auth/domain/auth_identity.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/legal/domain/legal_documents.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart'
    show ProfileBundle;
import 'package:perto_prof/features/profile/domain/user_profile.dart';
import 'package:perto_prof/features/profile/domain/user_role.dart';
import 'support/etapa_c.dart';
import 'support/fakes.dart';
import 'support/interactions.dart';
import 'support/lessons.dart';

/// Dados pessoais da aluna espalhados pelo banco, como em produção.
Future<void> seedStudentData(WidgetTester tester, FirebaseFirestore db) =>
    real(tester, () async {
      await db.doc('users/$studentUid').set({
        'uid': studentUid,
        'role': 'student',
      });
      await db.doc('studentProfiles/$studentUid').set({'bio': 'Oi'});
      await db.doc('users/$studentUid/favorites/$teacherUid').set({
        'teacherId': teacherUid,
        'createdAt': Timestamp.now(),
      });
      await db.doc('studentEvaluations/antiga').set({
        'studentId': studentUid,
        'teacherId': teacherUid,
        'rating': 3,
      });
    });

Future<void> openDeletion(
  WidgetTester tester, {
  required bool asTeacher,
}) async {
  if (!asTeacher) await tapVisible(tester, find.text('Perfil').last);
  await tapVisible(tester, find.byKey(const ValueKey('excluir-conta')));
  expect(find.textContaining('Esta ação é permanente'), findsOneWidget);
}

/// App com acesso ao repositório falso de login (para conferir a exclusão).
({Widget app, FakeAuthRepository auth}) appWithAuth(
  FirebaseFirestore db, {
  required bool asTeacher,
  String? termsVersion,
  List<Override> extra = const [],
}) {
  final auth = FakeAuthRepository()
    ..identity = AuthIdentity(
      uid: asTeacher ? teacherUid : studentUid,
      email: asTeacher ? 'tina@example.com' : 'ana@example.com',
      emailVerified: true,
    );
  final profiles = FakeProfileRepository()
    ..bundle = ProfileBundle(
      UserProfile(
        uid: asTeacher ? teacherUid : studentUid,
        fullName: asTeacher ? 'Tina Costa' : 'Ana Silva',
        email: asTeacher ? 'tina@example.com' : 'ana@example.com',
        role: asTeacher ? UserRole.teacher : UserRole.student,
        city: 'Salvador',
        state: 'BA',
        termsVersion: termsVersion,
      ),
      asTeacher ? tina : null,
    );
  return (
    auth: auth,
    app: testApp(
      auth: auth,
      profiles: profiles,
      search: FakeTeacherSearchRepository([tina]),
      directory: FakeTeacherDirectoryRepository({teacherUid: tina}),
      firestore: db,
      extra: [clockProvider.overrideWithValue(DateTime.now), ...extra],
    ),
  );
}

void main() {
  testWidgets(
    'aluna exclui a conta: dados pessoais apagados, histórico anonimizado',
    (tester) async {
      final db = await seededFirestore();
      final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
      await seedStudentData(tester, db);
      final session = appWithAuth(db, asTeacher: false);
      await openApp(tester, session.app);
      await openDeletion(tester, asTeacher: false);

      // Sem confirmar que entende, o botão fica desativado.
      final confirm = find.byKey(const ValueKey('confirmar-exclusao'));
      expect(tester.widget<ButtonStyleButton>(confirm).onPressed, isNull);
      await tapVisible(tester, find.byKey(const ValueKey('entendo-exclusao')));

      // Senha errada: nada é apagado.
      await tester.enterText(
        find.byKey(const ValueKey('senha-exclusao')),
        'errada',
      );
      await tapVisible(tester, confirm);
      expect(
        find.text('Senha incorreta. Nenhum dado foi apagado.'),
        findsOneWidget,
      );
      expect(
        (await real(tester, () => db.doc('users/$studentUid').get())).exists,
        isTrue,
      );

      await tester.enterText(
        find.byKey(const ValueKey('senha-exclusao')),
        session.auth.password,
      );
      await tapVisible(tester, confirm);
      expect(find.byKey(const ValueKey('conta-excluida')), findsOneWidget);
      expect(session.auth.deleted, isTrue);

      Future<bool> exists(String path) async =>
          (await real(tester, () => db.doc(path).get())).exists;
      expect(await exists('users/$studentUid'), isFalse);
      expect(await exists('studentProfiles/$studentUid'), isFalse);
      expect(await exists('users/$studentUid/favorites/$teacherUid'), isFalse);
      expect(await exists('studentEvaluations/antiga'), isFalse);
      expect(await exists('contractLocks/${studentUid}_$teacherUid'), isFalse);

      // Contratação preservada para a professora, sem dados da aluna.
      final contract = (await real(
        tester,
        () => db.doc('contracts/${seeded.contractId}').get(),
      )).data()!;
      expect(contract['status'], 'cancelled');
      expect(contract['closedReason'], 'accountDeleted');
      expect(contract['studentSnapshot'], {
        'name': 'Usuário removido',
        'city': '',
        'state': '',
        'bio': '',
        'interests': <String>[],
        'goals': '',
      });
      expect(contract['teacherSnapshot']['publicName'], 'Tina Costa');
      // Aula futura cancelada e mensagens mantidas.
      final lesson = (await real(
        tester,
        () => db
            .doc('contracts/${seeded.contractId}/proposals/${seeded.lesson.id}')
            .get(),
      )).data()!;
      expect(lesson['status'], 'cancelled');
      final messages = await real(
        tester,
        () => db.collection('contracts/${seeded.contractId}/messages').get(),
      );
      expect(messages.docs, isNotEmpty);
      // A professora foi avisada.
      final notices = await real(
        tester,
        () => db.collection('users/$teacherUid/notifications').get(),
      );
      expect(
        notices.docs.map((d) => d['type']),
        containsAll(['accountDeleted', 'proposalCancelled']),
      );
      expect(
        notices.docs
            .where((d) => d['type'] == 'accountDeleted')
            .single['actorName'],
        'Usuário removido',
      );
    },
  );

  testWidgets('professora exclui a conta: perfil sai da busca', (tester) async {
    final db = await seededFirestore();
    final seeded = await confirmedLesson(tester, db, start: hoursAhead(30));
    final session = appWithAuth(db, asTeacher: true);
    await openApp(tester, session.app);
    await openDeletion(tester, asTeacher: true);
    await tapVisible(tester, find.byKey(const ValueKey('entendo-exclusao')));
    await tester.enterText(
      find.byKey(const ValueKey('senha-exclusao')),
      session.auth.password,
    );
    await tapVisible(tester, find.byKey(const ValueKey('confirmar-exclusao')));
    expect(session.auth.deleted, isTrue);
    expect(
      (await real(tester, () => db.doc('teachers/$teacherUid').get())).exists,
      isFalse,
    );
    final contract = (await real(
      tester,
      () => db.doc('contracts/${seeded.contractId}').get(),
    )).data()!;
    expect(contract['teacherSnapshot'], {
      'publicName': 'Usuário removido',
      'city': '',
      'state': '',
    });
    expect(contract['studentSnapshot']['name'], 'Ana Silva');
  });

  test('exclusão repetida não grava de novo nas contratações', () async {
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    await requestAndAccept(repo);
    expect(
      await repo.closeContractsForDeletedAccount(studentUid, asTeacher: false),
      1,
    );
    expect(
      await repo.closeContractsForDeletedAccount(studentUid, asTeacher: false),
      0,
    );
  });

  group('Termos de Uso e Política de Privacidade', () {
    test('pendências identificadas, sem dados inventados', () {
      final pending = {...termsOfUse.pending, ...privacyPolicy.pending};
      expect(
        pending,
        containsAll([
          LegalPending.controller,
          LegalPending.document,
          LegalPending.email,
          LegalPending.retention,
        ]),
      );
      final all = [
        for (final doc in [termsOfUse, privacyPolicy])
          for (final s in doc.sections) ...s.paragraphs,
      ].join(' ');
      // Nenhum CNPJ, e-mail ou "lorem" de exemplo.
      expect(RegExp(r'\d{2}\.\d{3}\.\d{3}/\d{4}-\d{2}').hasMatch(all), isFalse);
      expect(RegExp(r'[\w.]+@[\w.]+\.\w+').hasMatch(all), isFalse);
      expect(all.toLowerCase(), isNot(contains('lorem')));
    });

    testWidgets('documentos acessíveis no Perfil, com pendências destacadas', (
      tester,
    ) async {
      final db = await seededFirestore();
      await openApp(tester, appWithAuth(db, asTeacher: false).app);
      await tapVisible(tester, find.text('Perfil').last);
      await tapVisible(tester, find.text('Política de Privacidade'));
      expect(find.byKey(const ValueKey('documento-pendente')), findsOneWidget);
      expect(
        find.textContaining(
          '[PENDENTE: Nome ou razão social do responsável]',
          findRichText: true,
        ),
        findsWidgets,
      );
      await tapVisible(tester, find.byTooltip('Voltar'));
      await tapVisible(tester, find.text('Termos de Uso'));
      expect(find.text('9. Alterações e contato'), findsOneWidget);
    });

    testWidgets('quem aceitou a versão antiga vê o aviso e registra o aceite', (
      tester,
    ) async {
      final db = await seededFirestore();
      await real(
        tester,
        () => db.doc('users/$studentUid').set({'termsVersion': '2026-10-15'}),
      );
      await openApp(
        tester,
        appWithAuth(db, asTeacher: false, termsVersion: '2026-10-15').app,
      );
      expect(find.byKey(const ValueKey('termos-atualizados')), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('aceitar-termos')));
      final data = (await real(
        tester,
        () => db.doc('users/$studentUid').get(),
      )).data()!;
      expect(data['termsVersion'], legalDocumentsVersion);
      expect(data['termsAcceptedAt'], isNotNull);
    });

    testWidgets('quem já aceitou a versão vigente não vê o aviso', (
      tester,
    ) async {
      final db = await seededFirestore();
      await openApp(
        tester,
        appWithAuth(
          db,
          asTeacher: false,
          termsVersion: legalDocumentsVersion,
        ).app,
      );
      expect(find.byKey(const ValueKey('termos-atualizados')), findsNothing);
    });
  });
}
