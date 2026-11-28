import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/firestore/firestore_schema.dart';
import '../../profile/domain/teacher_profile.dart';

/// Leitura do perfil público de um professor (`teachers/{id}`).
/// Esse documento não contém e-mail, telefone ou outros dados privados:
/// eles ficam em `users/{uid}`, que só o próprio dono pode ler.
abstract interface class TeacherDirectoryRepository {
  /// `null` quando o professor não existe.
  Future<TeacherProfile?> fetch(String teacherId);
}

class FirestoreTeacherDirectoryRepository
    implements TeacherDirectoryRepository {
  FirestoreTeacherDirectoryRepository(this._db);
  final FirebaseFirestore _db;

  @override
  Future<TeacherProfile?> fetch(String teacherId) async {
    if (teacherId.isEmpty) return null;
    final snapshot = await _db
        .collection(Collections.teachers)
        .doc(teacherId)
        .get();
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    try {
      return TeacherProfile.fromMap(data);
    } on Object {
      throw const AppFailure(
        'Este perfil está incompleto e não pode ser exibido no momento.',
      );
    }
  }
}
