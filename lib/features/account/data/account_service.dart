import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';
import '../../auth/data/auth_repository.dart';
import '../../contracts/data/contracts_repository.dart';
import '../../legal/domain/legal_documents.dart';
import '../../lessons/data/agenda_cache.dart';
import '../../lessons/data/reminder_log.dart';
import '../../profile/domain/user_role.dart';

enum DeletionStep { verifying, contracts, personalData, login }

/// Ordem obrigatória na exclusão (sem Cloud Functions):
/// reautentica antes de apagar dados, anonimiza contratações, apaga
/// o perfil e só depois remove studentEvaluations (exigência das regras).
class AccountService {
  AccountService(
    this._db,
    this._auth,
    this._contracts,
    this._reminders,
    this._agendaCache,
  );
  final FirebaseFirestore _db;
  final AuthRepository _auth;
  final ContractsRepository _contracts;
  final ReminderLog _reminders;
  final AgendaCacheStore _agendaCache;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection(Collections.users).doc(uid);

  Future<void> acceptCurrentTerms(String uid) => _user(uid).update({
    UserFields.termsVersion: legalDocumentsVersion,
    UserFields.termsAcceptedAt: FieldValue.serverTimestamp(),
    CommonFields.updatedAt: FieldValue.serverTimestamp(),
  });

  Future<void> deleteAccount({
    required String uid,
    required UserRole role,
    required String password,
    void Function(DeletionStep step)? onStep,
  }) async {
    onStep?.call(DeletionStep.verifying);
    await _auth.reauthenticate(password);

    onStep?.call(DeletionStep.contracts);
    await _contracts.closeContractsForDeletedAccount(
      uid,
      asTeacher: role == UserRole.teacher,
    );

    onStep?.call(DeletionStep.personalData);
    await _deleteAll(_user(uid).collection(Subcollections.favorites));
    await _deleteAll(_user(uid).collection(Subcollections.notifications));
    if (role == UserRole.teacher) {
      await _db.collection(Collections.teachers).doc(uid).delete();
    } else {
      await _db.collection(Collections.studentProfiles).doc(uid).delete();
    }
    await _user(uid).delete();
    if (role == UserRole.student) {
      await _deleteAll(
        _db
            .collection(Collections.studentEvaluations)
            .where(CommonFields.studentId, isEqualTo: uid),
      );
    }

    onStep?.call(DeletionStep.login);
    await _reminders.save(const {});
    await _agendaCache.clear();
    await _auth.deleteCurrentUser();
  }

  // Lotes de 400 para respeitar o limite do batch.
  Future<void> _deleteAll(Query<Map<String, dynamic>> query) async {
    while (true) {
      final page = await query.limit(400).get();
      if (page.docs.isEmpty) return;
      final batch = _db.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      if (page.docs.length < 400) return;
    }
  }
}
