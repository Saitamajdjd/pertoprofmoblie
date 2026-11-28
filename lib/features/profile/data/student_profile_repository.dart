import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/firestore/firestore_schema.dart';

/// Apresentação do aluno que ele decide compartilhar com professores ao
/// solicitar uma contratação (`studentProfiles/{uid}`, legível só pelo dono).
class StudentPublicProfile {
  const StudentPublicProfile({
    this.bio = '',
    this.interests = const [],
    this.goals = '',
  });
  final String bio, goals;
  final List<String> interests;

  static const empty = StudentPublicProfile();

  bool get isEmpty => bio.isEmpty && goals.isEmpty && interests.isEmpty;

  String? validate() {
    if (bio.length > 500 || goals.length > 500) {
      return 'Use no máximo 500 caracteres na apresentação e nos objetivos.';
    }
    if (interests.length > 10 ||
        interests.any((i) => i.length < 2 || i.length > 60)) {
      return 'Informe até 10 matérias de interesse, com 2 a 60 caracteres cada.';
    }
    return null;
  }
}

class StudentProfileRepository {
  StudentProfileRepository(this._db);
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection(Collections.studentProfiles).doc(uid);

  Future<StudentPublicProfile> load(String uid) async {
    final data = (await _doc(uid).get()).data();
    if (data == null) return StudentPublicProfile.empty;
    return StudentPublicProfile(
      bio: data[SnapshotFields.bio] as String? ?? '',
      interests: List<String>.from(
        data[SnapshotFields.interests] as List? ?? const [],
      ),
      goals: data[SnapshotFields.goals] as String? ?? '',
    );
  }

  Future<void> save(String uid, StudentPublicProfile profile) async {
    final error = profile.validate();
    if (error != null) throw AppFailure(error);
    await _doc(uid).set({
      SnapshotFields.bio: profile.bio.trim(),
      SnapshotFields.interests: profile.interests,
      SnapshotFields.goals: profile.goals.trim(),
      CommonFields.updatedAt: FieldValue.serverTimestamp(),
    });
  }
}
