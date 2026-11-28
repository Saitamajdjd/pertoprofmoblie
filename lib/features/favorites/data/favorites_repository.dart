import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';

/// Guarda só o id e a data; os dados vêm de `teachers/{id}`.
class FavoritesRepository {
  FavoritesRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _favorites(String uid) => _db
      .collection(Collections.users)
      .doc(uid)
      .collection(Subcollections.favorites);

  Stream<List<String>> watchIds(String uid) => _favorites(uid)
      .orderBy(CommonFields.createdAt, descending: true)
      .limit(100)
      .snapshots()
      .map((s) => s.docs.map((d) => d.id).toList());

  Future<void> add(String uid, String teacherId) =>
      _favorites(uid).doc(teacherId).set({
        CommonFields.teacherId: teacherId,
        CommonFields.createdAt: FieldValue.serverTimestamp(),
      });

  Future<void> remove(String uid, String teacherId) =>
      _favorites(uid).doc(teacherId).delete();
}
