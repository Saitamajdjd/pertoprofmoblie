import 'package:firebase_auth/firebase_auth.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/features/auth/application/auth_providers.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'support/fakes.dart';

void main() {
  late ProviderContainer container;
  late FakeAuthRepository auth;
  late FakeProfileRepository profiles;
  setUp(() {
    auth = FakeAuthRepository();
    profiles = FakeProfileRepository();
    container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
      ],
    );
  });
  tearDown(() {
    container.dispose();
    auth.changes.close();
  });
  test('cadastro aluno cria conta, grava perfil e envia verificação', () async {
    expect(
      await container
          .read(authControllerProvider.notifier)
          .register('ana@example.com', 'Senha123!', studentDraft()),
      isTrue,
    );
    expect(auth.creates, 1);
    expect(profiles.writes, 1);
    expect(auth.verifications, 1);
    expect(profiles.bundle!.user.role.name, 'student');
    expect(container.read(authControllerProvider).busy, isFalse);
  });
  test(
    'cadastro professor mantém dados profissionais e avaliações zeradas',
    () async {
      expect(
        await container
            .read(authControllerProvider.notifier)
            .register('ana@example.com', 'Senha123!', teacherDraft()),
        isTrue,
      );
      expect(profiles.bundle!.user.role.name, 'teacher');
      expect(profiles.bundle!.teacher!.hourlyRate, 80.5);
      expect(profiles.bundle!.teacher!.ratingCount, 0);
    },
  );
  test(
    'falha parcial permite retomar com mesmo UID sem duplicar conta',
    () async {
      profiles.error = const AppFailure('Falha ao salvar');
      final controller = container.read(authControllerProvider.notifier);
      expect(
        await controller.register(
          'ana@example.com',
          'Senha123!',
          teacherDraft(),
        ),
        isFalse,
      );
      expect(auth.creates, 1);
      expect(auth.verifications, 0);
      expect(
        container.read(authControllerProvider).error,
        contains('Retome o cadastro'),
      );
      profiles.error = null;
      expect(
        await controller.register('ana@example.com', '', teacherDraft()),
        isTrue,
      );
      expect(auth.creates, 1);
      expect(profiles.writes, 1);
    },
  );
  test('termos não aceitos não criam contas', () async {
    expect(
      await container
          .read(authControllerProvider.notifier)
          .register('ana@example.com', 'Senha123!', studentDraft(terms: false)),
      isFalse,
    );
    expect(auth.creates, 0);
  });
  test('falha no e-mail mantém perfil salvo e permite reenviar', () async {
    auth.verificationError = FirebaseAuthException(
      code: 'network-request-failed',
    );
    final controller = container.read(authControllerProvider.notifier);
    expect(
      await controller.register('ana@example.com', 'Senha123!', studentDraft()),
      isFalse,
    );
    expect(profiles.bundle, isNotNull);
    expect(
      container.read(authControllerProvider).error,
      contains('Perfil salvo'),
    );
    auth.verificationError = null;
    expect(await controller.resendVerification(), isTrue);
    expect(auth.creates, 1);
    expect(profiles.writes, 1);
    expect(auth.verifications, 1);
  });
  test('operação em andamento bloqueia envios concorrentes', () async {
    final barrier = Completer<void>();
    auth.signInBarrier = barrier.future;
    final controller = container.read(authControllerProvider.notifier);
    final first = controller.signIn('ana@example.com', 'Senha123!');
    expect(container.read(authControllerProvider).busy, isTrue);
    expect(await controller.signIn('ana@example.com', 'Senha123!'), isFalse);
    barrier.complete();
    expect(await first, isTrue);
    expect(auth.logins, 1);
  });
  test('login, erro de credencial e logout', () async {
    final controller = container.read(authControllerProvider.notifier);
    auth.error = FirebaseAuthException(code: 'invalid-credential');
    expect(await controller.signIn('ana@example.com', 'Senha123!'), isFalse);
    expect(
      container.read(authControllerProvider).error,
      contains('Confira seu e-mail'),
    );
    auth.error = null;
    expect(await controller.signIn('ana@example.com', 'Senha123!'), isTrue);
    expect(auth.currentIdentity, isNotNull);
    expect(await controller.signOut(), isTrue);
    expect(auth.currentIdentity, isNull);
  });
  test('recuperação não revela se e-mail existe', () async {
    auth.error = FirebaseAuthException(code: 'user-not-found');
    expect(
      await container
          .read(authControllerProvider.notifier)
          .resetPassword('ana@example.com'),
      isTrue,
    );
    expect(
      container.read(authControllerProvider).notice,
      contains('Se houver uma conta'),
    );
  });
  test('verificação só libera quando o Firebase confirma', () async {
    await auth.createAccount('ana@example.com', 'Senha123!');
    auth.verifiedOnReload = false;
    expect(
      await container.read(authControllerProvider.notifier).refreshIdentity(),
      isFalse,
    );
    auth.verifiedOnReload = true;
    expect(
      await container.read(authControllerProvider.notifier).refreshIdentity(),
      isTrue,
    );
  });
  for (final code in [
    'invalid-email',
    'weak-password',
    'email-already-in-use',
    'user-disabled',
    'network-request-failed',
    'too-many-requests',
    'permission-denied',
    'operation-not-allowed',
  ]) {
    test('erro $code tem mensagem amigável sem detalhes internos', () {
      final message = friendlyError(
        FirebaseAuthException(code: code, message: 'internal-sensitive-detail'),
      );
      expect(message, isNot(contains('internal-sensitive-detail')));
      expect(message, isNotEmpty);
    });
  }
}
