import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../../core/firestore/firestore_schema.dart';
import '../../profile/domain/teacher_profile.dart';
import '../domain/teacher_search_filters.dart';

abstract interface class TeacherSearchRepository {
  static const pageSize = 20;

  Future<TeacherSearchPage> search(
    TeacherSearchFilters filters, {
    Object? cursor,
    int pageSize = TeacherSearchRepository.pageSize,
  });
}

/// Consulta `teachers` com filtros de igualdade, o que permite qualquer
/// combinação com os índices de `firestore.indexes.json`. A mesma forma de
/// consulta é exercitada contra o emulador em `test_rules/search.test.cjs`.
class FirestoreTeacherSearchRepository implements TeacherSearchRepository {
  FirestoreTeacherSearchRepository(this._db);
  final FirebaseFirestore _db;

  /// As regras recusam listagens acima de 50 documentos.
  static const maxPageSize = 50;

  Query<Map<String, dynamic>> buildQuery(TeacherSearchFilters filters) {
    Query<Map<String, dynamic>> query = _db
        .collection(Collections.teachers)
        .where(TeacherFields.active, isEqualTo: true)
        .where(TeacherFields.searchKeys, arrayContains: filters.searchKey);
    final modes = filters.mode.teachingModes;
    if (modes != null) {
      query = query.where(TeacherFields.teachingMode, whereIn: modes);
    }
    final bands = filters.priceBandKeys;
    if (bands != null) {
      query = query.where(TeacherFields.priceBand, whereIn: bands);
    }
    return switch (filters.sort) {
      SearchSort.rating => query.orderBy(
        TeacherFields.ratingAverage,
        descending: true,
      ),
      SearchSort.priceAsc => query.orderBy(TeacherFields.hourlyRate),
      SearchSort.priceDesc => query.orderBy(
        TeacherFields.hourlyRate,
        descending: true,
      ),
    };
  }

  @override
  Future<TeacherSearchPage> search(
    TeacherSearchFilters filters, {
    Object? cursor,
    int pageSize = TeacherSearchRepository.pageSize,
  }) async {
    final size = pageSize.clamp(1, maxPageSize);
    var query = buildQuery(filters);
    if (cursor is DocumentSnapshot) query = query.startAfterDocument(cursor);
    final snapshot = await query.limit(size).get();
    final teachers = <TeacherProfile>[];
    for (final doc in snapshot.docs) {
      try {
        teachers.add(TeacherProfile.fromMap(doc.data()));
      } on Object catch (error) {
        // Um documento malformado não deve derrubar a página inteira, mas o
        // descarte fica visível no console de desenvolvimento para diagnóstico.
        if (kDebugMode) {
          debugPrint('Busca: perfil de professor ignorado (${doc.id}): $error');
        }
      }
    }
    return TeacherSearchPage(
      teachers: teachers,
      cursor: snapshot.docs.isEmpty ? cursor : snapshot.docs.last,
      hasMore: snapshot.docs.length == size,
    );
  }
}
