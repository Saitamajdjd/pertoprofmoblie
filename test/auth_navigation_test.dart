import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/core/navigation/app_routes.dart';
import 'package:perto_prof/features/auth/domain/auth_identity.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/profile/domain/user_profile.dart';
import 'package:perto_prof/features/profile/domain/user_role.dart';
import 'support/fakes.dart';
import 'support/interactions.dart';

Future<void> route(
  WidgetTester tester,
  String path, {
  Object? arguments,
}) async {
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamed(path, arguments: arguments);
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String label, String value) async {
  final field = find.byKey(ValueKey(label));
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, value);
}

void main() {
  testWidgets('rota privada exige autenticação', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await route(tester, AppRoutes.account);
    expect(find.text('Bom ter você de volta'), findsOneWidget);
    expect(find.text('Salvar alterações'), findsNothing);
  });
  for (final role in UserRole.values) {
    testWidgets(
      'sessão restaurada usa perfil $role do Firestore e logout limpa navegação',
      (tester) async {
        final auth = FakeAuthRepository();
        final profiles = FakeProfileRepository();
        await auth.signIn('ana@example.com', 'Senha123!');
        await profiles.complete(
          auth.currentIdentity!,
          role == UserRole.teacher ? teacherDraft() : studentDraft(),
        );
        await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
        await tester.pumpAndSettle();
        expect(
          find.text(
            role == UserRole.teacher
                ? 'Painel do professor'
                : 'O que vamos\naprender hoje?',
          ),
          findsOneWidget,
        );
        // Route arguments never override the persisted account type.
        await route(
          tester,
          AppRoutes.registration,
          arguments: role == UserRole.teacher
              ? UserRole.student
              : UserRole.teacher,
        );
        expect(find.text('Criar conta'), findsNothing);
        await route(tester, AppRoutes.account);
        expect(find.text('AS'), findsOneWidget);
        await tap(tester, find.text('Sair da conta'));
        expect(auth.currentIdentity, isNull);
        expect(find.text('Encontrar meu professor'), findsOneWidget);
        expect(
          tester.state<NavigatorState>(find.byType(Navigator)).canPop(),
          isFalse,
        );
      },
    );
  }
  testWidgets(
    'sem verificação, não acessa a área privada mesmo com perfil completo',
    (tester) async {
      final auth = FakeAuthRepository();
      final profiles = FakeProfileRepository();
      await auth.createAccount('ana@example.com', 'Senha123!');
      await profiles.complete(auth.currentIdentity!, studentDraft());
      await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
      await tester.pumpAndSettle();
      expect(find.text('Falta só uma confirmação'), findsOneWidget);
      await tap(tester, find.text('Já verifiquei meu e-mail'));
      expect(find.text('O que vamos\naprender hoje?'), findsOneWidget);
    },
  );
  testWidgets('erro ao carregar perfil não abre Home nem define perfil local', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final profiles = FakeProfileRepository();
    await auth.signIn('ana@example.com', 'Senha123!');
    profiles.error = const AppFailure('Sem conexão');
    await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar sua conta'), findsOneWidget);
    expect(find.text('O que vamos\naprender hoje?'), findsNothing);
  });
  testWidgets('perfil ausente oferece retomada sem pedir nova senha', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    await auth.signIn('ana@example.com', 'Senha123!');
    await tester.pumpWidget(testApp(auth: auth));
    await tester.pumpAndSettle();
    expect(find.text('Concluir cadastro'), findsWidgets);
    expect(find.byKey(const ValueKey('Senha')), findsNothing);
    expect(
      tester
          .widget<TextField>(
            find.descendant(
              of: find.byKey(const ValueKey('E-mail')),
              matching: find.byType(TextField),
            ),
          )
          .readOnly,
      isTrue,
    );
  });
  testWidgets(
    'formulário aluno valida, exige consentimento e conclui cadastro',
    (tester) async {
      final auth = FakeAuthRepository();
      final profiles = FakeProfileRepository();
      await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
      await tester.pumpAndSettle();
      await route(tester, AppRoutes.registration, arguments: UserRole.student);
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isFalse,
      );
      await tap(tester, find.text('Concluir cadastro'));
      expect(auth.creates, 0);
      await enter(tester, 'Nome completo', 'Ana Silva');
      await enter(tester, 'E-mail', 'ana@example.com');
      await enter(tester, 'Senha', 'Senha123!');
      await enter(tester, 'Confirmação de senha', 'Senha123!');
      await selectState(tester, 'Bahia (BA)');
      await selectCity(tester, 'Salvador', query: 'salva');
      await tap(tester, find.byType(CheckboxListTile));
      await tap(tester, find.text('Concluir cadastro'));
      expect(auth.creates, 1);
      expect(profiles.bundle!.user.role, UserRole.student);
      expect(profiles.bundle!.user.city, 'Salvador');
      expect(profiles.bundle!.user.state, 'BA');
      expect(find.text('Falta só uma confirmação'), findsOneWidget);
    },
  );
  testWidgets('professor percorre duas etapas antes de criar conta', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final profiles = FakeProfileRepository();
    await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();
    await route(tester, AppRoutes.registration, arguments: UserRole.teacher);
    await enter(tester, 'Nome completo', 'Ana Silva');
    await enter(tester, 'E-mail', 'ana@example.com');
    await enter(tester, 'Senha', 'Senha123!');
    await enter(tester, 'Confirmação de senha', 'Senha123!');
    await selectState(tester, 'Pernambuco (PE)');
    await selectCity(tester, 'Terra Nova', query: 'terra n');
    await tap(tester, find.text('Próxima etapa'));
    expect(auth.creates, 0);
    expect(find.text('Etapa 2 de 2 • Dados profissionais'), findsOneWidget);
    await enter(
      tester,
      'Matérias (separadas por vírgula)',
      'Matemática, Física',
    );
    await enter(tester, 'Formação acadêmica', 'Licenciatura');
    await enter(tester, 'Qualificações', 'Ensino médio');
    await enter(
      tester,
      'Descrição profissional',
      'Aulas personalizadas de matemática e física para o ensino médio.',
    );
    await enter(tester, 'Hora-aula (R\$)', '80,50');
    expect(find.text('Disponibilidade'), findsOneWidget);
    expect(find.text('Disponibilidade inicial'), findsNothing);
    // Sem períodos, o cadastro é bloqueado com mensagem clara.
    await tap(tester, find.byType(CheckboxListTile));
    await tap(tester, find.text('Concluir cadastro'));
    expect(auth.creates, 0);
    expect(
      find.text('Adicione pelo menos um período de disponibilidade.'),
      findsOneWidget,
    );
    await tap(tester, find.byKey(const ValueKey('adicionar-periodo')));
    await pickTime(tester, startButton(1), 8, 0);
    await pickTime(tester, endButton(1), 12, 0);
    await tap(tester, find.byKey(const ValueKey('adicionar-periodo')));
    await pickTime(tester, startButton(2), 14, 30);
    await pickTime(tester, endButton(2), 18, 0);
    await tap(tester, find.text('Concluir cadastro'));
    expect(auth.creates, 1);
    final teacher = profiles.bundle!.teacher!;
    expect(teacher.subjects, ['Matemática', 'Física']);
    expect(teacher.city, 'Terra Nova');
    expect(teacher.state, 'PE');
    expect(teacher.availabilitySlots.map((s) => s.toMap()), [
      {'weekday': 1, 'startMinute': 480, 'endMinute': 720},
      {'weekday': 2, 'startMinute': 870, 'endMinute': 1080},
    ]);
    expect(teacher.availability, 'Seg 08:00–12:00; Ter 14:30–18:00');
    expect(find.text('Falta só uma confirmação'), findsOneWidget);
  });
  testWidgets(
    'professor antigo: cidade inválida é corrigida e o texto de disponibilidade é preservado',
    (tester) async {
      final auth = FakeAuthRepository()
        ..identity = const AuthIdentity(
          uid: 'uid-1',
          email: 'ana@example.com',
          emailVerified: true,
        );
      final profiles = FakeProfileRepository()
        ..bundle = ProfileBundle(
          const UserProfile(
            uid: 'uid-1',
            fullName: 'Ana Silva',
            email: 'ana@example.com',
            role: UserRole.teacher,
            city: 'Terra nova++++++++++++',
            state: 'BA',
          ),
          sampleTeacher(
            'uid-1',
            name: 'Ana Silva',
            city: 'Terra nova++++++++++++',
            availability: 'Segunda à tarde',
          ),
        );
      await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
      await tester.pumpAndSettle();
      // O painel mostra o texto antigo e orienta a cadastrar os horários.
      expect(find.text('Segunda à tarde'), findsOneWidget);
      await route(tester, AppRoutes.account);
      expect(
        find.textContaining('não está na lista oficial de BA'),
        findsOneWidget,
      );
      expect(find.textContaining('“Segunda à tarde”'), findsOneWidget);
      await tap(tester, find.text('Salvar alterações'));
      expect(profiles.writes, 0);
      expect(find.text('Selecione a cidade na lista de BA.'), findsOneWidget);
      await selectCity(tester, 'Terra Nova');
      await tap(tester, find.text('Salvar alterações'));
      expect(profiles.writes, 1);
      final saved = profiles.bundle!;
      expect(saved.user.city, 'Terra Nova');
      expect(saved.teacher!.city, 'Terra Nova');
      expect(saved.teacher!.availability, 'Segunda à tarde');
      expect(saved.teacher!.availabilitySlots, isEmpty);
      expect(
        saved.teacher!.editableMap().containsKey('availabilitySlots'),
        isFalse,
      );
    },
  );

  testWidgets('dados persistidos reaparecem após montar uma nova sessão', (
    tester,
  ) async {
    final auth = FakeAuthRepository();
    final profiles = FakeProfileRepository();
    auth.identity = const AuthIdentity(
      uid: 'uid-1',
      email: 'ana@example.com',
      emailVerified: true,
    );
    await profiles.complete(auth.identity!, studentDraft());
    await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();
    await route(tester, AppRoutes.account);
    await enter(tester, 'Nome completo', 'Ana Souza');
    await tap(tester, find.text('Salvar alterações'));
    expect(profiles.bundle!.user.fullName, 'Ana Souza');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(testApp(auth: auth, profiles: profiles));
    await tester.pumpAndSettle();
    await route(tester, AppRoutes.account);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('Nome completo')))
          .controller!
          .text,
      'Ana Souza',
    );
  });
}
