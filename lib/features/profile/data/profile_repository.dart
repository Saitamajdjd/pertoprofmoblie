import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/firestore/firestore_schema.dart';
import '../../../core/text/search_normalizer.dart';
import '../../auth/domain/auth_identity.dart';
import '../../legal/domain/legal_documents.dart';
import '../domain/profile_draft.dart';
import '../domain/teacher_profile.dart';
import '../domain/user_profile.dart';
import '../domain/user_role.dart';

abstract interface class ProfileRepository {
  Future<ProfileBundle?> load(String uid);
  Future<void> complete(AuthIdentity identity, ProfileDraft draft);
  Future<void> update(AuthIdentity identity, ProfileDraft draft);

  /// Grava os campos de busca em perfis de professor criados antes da Etapa A.
  /// Retorna `true` quando houve migração.
  Future<bool> ensureSearchFields(AuthIdentity identity);
}

class FirestoreProfileRepository implements ProfileRepository {
  FirestoreProfileRepository(this._db);
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String uid) =>
      _db.collection(Collections.users).doc(uid);
  DocumentReference<Map<String, dynamic>> _teacher(String uid) =>
      _db.collection(Collections.teachers).doc(uid);

  @override
  Future<ProfileBundle?> load(String uid) async {
    // Server confirms existence: a missing cache entry must never start registration.
    final userDoc = await _user(
      uid,
    ).get(const GetOptions(source: Source.server));
    if (!userDoc.exists) return null;
    final user = UserProfile.fromMap(userDoc.data()!);
    if (user.uid != uid) {
      throw const AppFailure('O perfil não corresponde à sessão atual.');
    }
    TeacherProfile? teacher;
    if (user.role == UserRole.teacher) {
      final doc = await _teacher(
        uid,
      ).get(const GetOptions(source: Source.server));
      if (doc.exists) teacher = TeacherProfile.fromMap(doc.data()!);
    }
    return ProfileBundle(user, teacher);
  }

  @override
  Future<void> complete(AuthIdentity identity, ProfileDraft draft) async {
    draft.validate();
    final userRef = _user(identity.uid);
    final teacherRef = _teacher(identity.uid);
    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(userRef);
      final existingTeacher = draft.role == UserRole.teacher
          ? await transaction.get(teacherRef)
          : null;
      if (existing.exists) {
        if (existing.data()![UserFields.role] != draft.role.name) {
          throw const AppFailure(
            'O tipo da conta já foi definido e não pode ser alterado.',
          );
        }
        if (draft.role == UserRole.student || existingTeacher!.exists) return;
        transaction.update(userRef, {
          UserFields.fullName: draft.fullName.trim(),
          CommonFields.city: cleanText(draft.city),
          CommonFields.state: draft.state,
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(userRef, {
          UserFields.uid: identity.uid,
          UserFields.fullName: draft.fullName.trim(),
          UserFields.email: identity.email,
          UserFields.role: draft.role.name,
          CommonFields.city: cleanText(draft.city),
          CommonFields.state: draft.state,
          CommonFields.createdAt: FieldValue.serverTimestamp(),
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
          UserFields.termsVersion: legalDocumentsVersion,
          UserFields.termsAcceptedAt: FieldValue.serverTimestamp(),
        });
      }
      if (draft.role == UserRole.teacher && !existingTeacher!.exists) {
        transaction.set(teacherRef, {
          ...draft.teacher!.editableMap(),
          TeacherFields.userId: identity.uid,
          TeacherFields.active: true,
          TeacherFields.ratingAverage: 0,
          TeacherFields.ratingCount: 0,
          CommonFields.createdAt: FieldValue.serverTimestamp(),
          CommonFields.updatedAt: FieldValue.serverTimestamp(),
        });
      }
    });
  }

  @override
  Future<void> update(AuthIdentity identity, ProfileDraft draft) async {
    draft.validate(requireTerms: false);
    final userRef = _user(identity.uid);
    final userChanges = {
      UserFields.fullName: draft.fullName.trim(),
      CommonFields.city: cleanText(draft.city),
      CommonFields.state: draft.state,
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    };
    if (draft.role != UserRole.teacher) {
      await userRef.update(userChanges);
      return;
    }
    final teacherRef = _teacher(identity.uid);
    await _db.runTransaction((transaction) async {
      final current = await transaction.get(teacherRef);
      transaction.update(userRef, userChanges);
      transaction.update(teacherRef, {
        ...draft.teacher!.editableMap(),
        // Perfis anteriores à busca não têm `active`; a pausa existente é preservada.
        if (current.data()?[TeacherFields.active] is! bool)
          TeacherFields.active: true,
        CommonFields.updatedAt: FieldValue.serverTimestamp(),
      });
    });
  }

  @override
  Future<bool> ensureSearchFields(AuthIdentity identity) async {
    final ref = _teacher(identity.uid);
    final snapshot = await ref.get(const GetOptions(source: Source.server));
    final data = snapshot.data();
    if (data == null) return false;
    final stored = TeacherProfile.fromMap(data);
    // Cidades antigas podem ter espaços duplicados; a chave exige o texto limpo.
    final city = cleanText(stored.city);
    final expected = TeacherProfile.fromMap({
      ...data,
      CommonFields.city: city,
    }).searchFields();
    final upToDate =
        city == stored.city &&
        data[TeacherFields.active] is bool &&
        data[TeacherFields.cityNorm] == expected[TeacherFields.cityNorm] &&
        data[TeacherFields.priceBand] == expected[TeacherFields.priceBand] &&
        _sameList(
          data[TeacherFields.searchKeys],
          expected[TeacherFields.searchKeys] as List<String>,
        );
    if (upToDate) return false;
    final batch = _db.batch();
    batch.update(ref, {
      ...expected,
      if (city != stored.city) CommonFields.city: city,
      if (data[TeacherFields.active] is! bool) TeacherFields.active: true,
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
    if (city != stored.city) {
      batch.update(_user(identity.uid), {
        CommonFields.city: city,
        CommonFields.updatedAt: FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
    return true;
  }

  static bool _sameList(Object? stored, List<String> expected) =>
      stored is List &&
      stored.length == expected.length &&
      Iterable<int>.generate(
        expected.length,
      ).every((i) => stored[i] == expected[i]);
}
