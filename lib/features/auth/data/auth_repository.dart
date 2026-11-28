import 'package:firebase_auth/firebase_auth.dart';
import '../domain/auth_identity.dart';

abstract interface class AuthRepository {
  Stream<AuthIdentity?> watchIdentity();
  AuthIdentity? get currentIdentity;
  Future<void> createAccount(String email, String password);
  Future<void> signIn(String email, String password);
  Future<void> signOut();
  Future<void> resetPassword(String email);
  Future<void> sendVerification();
  Future<void> reloadIdentity();

  /// Exigido pelo Firebase antes de excluir a conta.
  Future<void> reauthenticate(String password);

  Future<void> deleteCurrentUser();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);
  final FirebaseAuth _auth;
  AuthIdentity? _identity(User? user) => user == null
      ? null
      : AuthIdentity(
          uid: user.uid,
          email: user.email ?? '',
          emailVerified: user.emailVerified,
        );
  @override
  AuthIdentity? get currentIdentity => _identity(_auth.currentUser);
  @override
  Stream<AuthIdentity?> watchIdentity() => _auth.userChanges().map(_identity);
  @override
  Future<void> createAccount(String email, String password) async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();
  @override
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> sendVerification() async {
    await _auth.setLanguageCode('pt-BR');
    await _auth.currentUser!.sendEmailVerification();
  }

  @override
  Future<void> reloadIdentity() async {
    await _auth.currentUser?.reload();
    await _auth.currentUser?.getIdToken(true);
  }

  @override
  Future<void> reauthenticate(String password) async {
    final user = _auth.currentUser!;
    await user.reauthenticateWithCredential(
      EmailAuthProvider.credential(email: user.email!, password: password),
    );
  }

  @override
  Future<void> deleteCurrentUser() => _auth.currentUser!.delete();
}
