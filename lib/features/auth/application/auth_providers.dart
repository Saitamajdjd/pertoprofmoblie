import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/services/firebase_bootstrap.dart';
import '../../../core/validation/form_validators.dart';
import '../../lessons/data/agenda_cache.dart';
import '../../profile/data/profile_repository.dart';
import '../../profile/domain/profile_draft.dart';
import '../../profile/domain/teacher_profile.dart';
import '../data/auth_repository.dart';
import '../domain/auth_identity.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(FirebaseBootstrap.auth),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => FirestoreProfileRepository(FirebaseBootstrap.firestore),
);
final identityProvider = StreamProvider<AuthIdentity?>(
  (ref) => ref.watch(authRepositoryProvider).watchIdentity(),
);
final profileProvider = FutureProvider<ProfileBundle?>((ref) async {
  final identity = ref.watch(identityProvider).value;
  if (identity == null) return null;
  return ref.watch(profileRepositoryProvider).load(identity.uid);
});

/// Preenche campos de busca em perfis antigos de professor.
final teacherSearchMigrationProvider = FutureProvider.autoDispose<bool>((
  ref,
) async {
  final identity = ref.watch(identityProvider).value;
  if (identity == null || !identity.emailVerified) return false;
  return ref.watch(profileRepositoryProvider).ensureSearchFields(identity);
});

class AuthActionState {
  const AuthActionState({this.busy = false, this.error, this.notice});
  final bool busy;
  final String? error, notice;
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthActionState>(AuthController.new);

class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();
  AuthRepository get _auth => ref.read(authRepositoryProvider);

  Future<bool> _run(Future<void> Function() task, {String? notice}) async {
    if (state.busy) return false;
    state = const AuthActionState(busy: true);
    try {
      await task();
      state = AuthActionState(notice: notice);
      return true;
    } catch (error) {
      state = AuthActionState(error: friendlyError(error));
      return false;
    }
  }

  Future<bool> signIn(String email, String password) => _run(() async {
    if (FormValidators.email(email) != null || password.isEmpty) {
      throw const AppFailure('Confira seu e-mail e sua senha.');
    }
    await _auth.signIn(email, password);
    ref.invalidate(profileProvider);
  });

  Future<bool> register(
    String email,
    String password,
    ProfileDraft draft,
  ) => _run(() async {
    draft.validate();
    if (FormValidators.email(email) != null) {
      throw const AppFailure('Informe um e-mail válido.');
    }
    final existing = _auth.currentIdentity;
    if (existing == null) {
      final passwordError = FormValidators.password(password);
      if (passwordError != null) throw AppFailure(passwordError);
      await _auth.createAccount(email, password);
    } else if (existing.email.toLowerCase() != email.trim().toLowerCase()) {
      throw const AppFailure(
        'Saia da conta atual para cadastrar outro e-mail.',
      );
    }
    final identity = _auth.currentIdentity!;
    try {
      await ref.read(profileRepositoryProvider).complete(identity, draft);
    } catch (error) {
      ref.invalidate(profileProvider);
      throw AppFailure(
        'Sua conta foi criada, mas o perfil ainda precisa ser salvo. '
        'Retome o cadastro com a mesma conta. ${friendlyError(error)}',
      );
    }
    ref.invalidate(profileProvider);
    // Perfil já salvo; falha no e-mail fica para a tela de verificação.
    if (!identity.emailVerified) {
      try {
        await _auth.sendVerification();
      } catch (error) {
        throw AppFailure(
          'Perfil salvo. O envio da verificação falhou: ${friendlyError(error)} '
          'Use Reenviar e-mail na próxima tela.',
        );
      }
    }
  });

  Future<bool> resetPassword(String email) => _run(
    () async {
      if (FormValidators.email(email) != null) {
        throw const AppFailure('Informe um e-mail válido.');
      }
      try {
        await _auth.resetPassword(email);
      } on FirebaseAuthException catch (error) {
        if (error.code != 'user-not-found') rethrow;
      }
    },
    notice:
        'Se houver uma conta com esse e-mail, você receberá as instruções para redefinir sua senha. Confira também o spam.',
  );

  Future<bool> resendVerification() => _run(
    _auth.sendVerification,
    notice: 'E-mail de verificação enviado. Confira também o spam.',
  );
  Future<bool> refreshIdentity() => _run(() async {
    await _auth.reloadIdentity();
    if (_auth.currentIdentity?.emailVerified != true) {
      throw const AppFailure(
        'Seu e-mail ainda não foi verificado. Abra o link enviado e tente novamente.',
      );
    }
    ref.invalidate(profileProvider);
  });
  Future<bool> signOut() => _run(() async {
    await _auth.signOut();
    // Limpa o cache offline da agenda por privacidade.
    await ref.read(agendaCacheStoreProvider).clear();
    ref.invalidate(profileProvider);
  });
  Future<bool> saveProfile(ProfileDraft draft) => _run(() async {
    final identity = _auth.currentIdentity;
    if (identity == null || !identity.emailVerified) {
      throw const AppFailure(
        'Entre e verifique seu e-mail para editar o perfil.',
      );
    }
    await ref.read(profileRepositoryProvider).update(identity, draft);
    ref.invalidate(profileProvider);
  }, notice: 'Perfil atualizado com sucesso.');
  void clearFeedback() {
    if (!state.busy) state = const AuthActionState();
  }
}
