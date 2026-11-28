import 'package:firebase_core/firebase_core.dart';

import '../../l10n/l10n.dart';

class AppFailure implements Exception {
  const AppFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

String friendlyError(Object error) {
  if (error is AppFailure) return error.message;
  if (error is FirebaseException) {
    return switch (error.code) {
      'invalid-email' => strings.errorInvalidEmail,
      'weak-password' ||
      'password-does-not-meet-requirements' => strings.errorWeakPassword,
      'email-already-in-use' => strings.errorEmailInUse,
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' ||
      'invalid-login-credentials' => strings.errorInvalidCredential,
      'user-disabled' => strings.errorUserDisabled,
      'network-request-failed' ||
      'unavailable' ||
      'deadline-exceeded' => strings.errorNetwork,
      'too-many-requests' => strings.errorTooManyRequests,
      'operation-not-allowed' ||
      'configuration-not-found' => strings.errorEmailSignInDisabled,
      
      'failed-precondition' => strings.errorIndexBuilding,
      'permission-denied' => strings.errorPermissionDenied,
      'requires-recent-login' ||
      'user-token-expired' ||
      'invalid-user-token' => strings.errorSessionExpired,
      _ => strings.errorGeneric,
    };
  }
  return strings.errorGeneric;
}
