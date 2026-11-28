import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/core/logging/app_logger.dart';

void main() {
  setUp(AppLogger.clear);

  test('registra origem, tipo e código, sem a mensagem (dados pessoais)', () {
    AppLogger.error(
      'action',
      FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
        message: 'ana@example.com não pode ler users/uid-1 — “Oi, tudo bem?”',
      ),
    );
    AppLogger.error('action', const AppFailure('Conversa com Ana Silva'));
    final text = AppLogger.entries.map((e) => e.toString()).join('\n');
    expect(
      text,
      contains('action: FirebaseException (cloud_firestore/permission-denied)'),
    );
    expect(text, contains('action: AppFailure'));
    for (final secret in [
      'ana@example.com',
      'uid-1',
      'Oi, tudo bem',
      'Ana Silva',
    ]) {
      expect(text, isNot(contains(secret)), reason: secret);
    }
  });

  test('guarda só os últimos eventos', () {
    for (var i = 0; i < AppLogger.capacity + 10; i++) {
      AppLogger.error('teste', StateError('x'));
    }
    expect(AppLogger.entries, hasLength(AppLogger.capacity));
  });
}
