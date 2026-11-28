import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/firestore/firestore_schema.dart';
import '../../contracts/domain/contract.dart';
import '../domain/content_moderation.dart';
import '../domain/reviews.dart';

/// Avaliações nos dois sentidos e denúncias. Sem Cloud Functions, a média do
/// professor é atualizada pelo próprio aluno na mesma transação da avaliação;
/// as regras só aceitam a soma/contagem corretas para uma avaliação nova.
class ReviewsRepository {
  ReviewsRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _teacherReviews =>
      _db.collection(Collections.teacherReviews);
  CollectionReference<Map<String, dynamic>> get _studentEvaluations =>
      _db.collection(Collections.studentEvaluations);

  /// Visível apenas para alunos (as regras negam ao professor avaliado).
  Stream<List<TeacherReview>> watchTeacherReviews(String teacherId) =>
      _teacherReviews
          .where(CommonFields.teacherId, isEqualTo: teacherId)
          .orderBy(CommonFields.createdAt, descending: true)
          .limit(20)
          .snapshots()
          .map((s) => s.docs.map(TeacherReview.fromSnapshot).toList());

  Future<TeacherReview?> ownTeacherReview(String contractId) async {
    final doc = await _teacherReviews.doc(contractId).get();
    return doc.exists ? TeacherReview.fromSnapshot(doc) : null;
  }

  Future<void> reviewTeacher(
    Contract contract,
    String studentId,
    int rating,
    String comment,
  ) async {
    _checkCompleted(contract, contract.isStudent(studentId));
    if (rating < 1 || rating > 5) {
      throw const AppFailure('Escolha uma nota de 1 a 5 estrelas.');
    }
    final problem = validateComment(comment);
    if (problem != null) throw AppFailure(problem);
    final reviewRef = _teacherReviews.doc(contract.id);
    final teacherRef = _db
        .collection(Collections.teachers)
        .doc(contract.teacherId);
    await _db.runTransaction((tx) async {
      if ((await tx.get(reviewRef)).exists) {
        throw const AppFailure('Você já avaliou esta contratação.');
      }
      final teacher = (await tx.get(teacherRef)).data();
      if (teacher == null) throw const AppFailure('Professor não encontrado.');
      final count = (teacher[TeacherFields.ratingCount] as num).toInt();
      final average = (teacher[TeacherFields.ratingAverage] as num).toDouble();
      final sum =
          (teacher[TeacherFields.ratingSum] as num?)?.toInt() ??
          (average * count).round();
      tx.set(reviewRef, {
        CommonFields.teacherId: contract.teacherId,
        CommonFields.rating: rating,
        CommonFields.comment: comment.trim(),
        CommonFields.createdAt: FieldValue.serverTimestamp(),
      });
      tx.update(teacherRef, {
        TeacherFields.ratingSum: sum + rating,
        TeacherFields.ratingCount: count + 1,
        TeacherFields.ratingAverage: (sum + rating) / (count + 1),
        TeacherFields.lastReviewId: contract.id,
      });
    });
  }

  /// Avaliações privadas de um aluno (somente professores leem).
  Stream<List<StudentEvaluation>> watchStudentEvaluations(String studentId) =>
      _studentEvaluations
          .where(CommonFields.studentId, isEqualTo: studentId)
          .orderBy(CommonFields.createdAt, descending: true)
          .limit(20)
          .snapshots()
          .map((s) => s.docs.map(StudentEvaluation.fromSnapshot).toList());

  Future<StudentEvaluation?> evaluationFor(String contractId) async {
    final doc = await _studentEvaluations.doc(contractId).get();
    return doc.exists ? StudentEvaluation.fromSnapshot(doc) : null;
  }

  Future<void> evaluateStudent(
    Contract contract,
    String teacherId,
    StudentScores scores,
    String comment,
  ) async {
    _checkCompleted(contract, contract.isTeacher(teacherId));
    if (!scores.isComplete) {
      throw const AppFailure('Dê uma nota de 1 a 5 em todos os itens.');
    }
    final problem = validateComment(comment);
    if (problem != null) throw AppFailure(problem);
    final ref = _studentEvaluations.doc(contract.id);
    await _db.runTransaction((tx) async {
      if ((await tx.get(ref)).exists) {
        throw const AppFailure('Você já avaliou este aluno nesta contratação.');
      }
      tx.set(ref, {
        CommonFields.studentId: contract.studentId,
        CommonFields.teacherId: teacherId,
        EvaluationFields.teacherName: contract.teacher.publicName,
        CommonFields.rating: scores.rating,
        EvaluationFields.punctuality: scores.punctuality,
        EvaluationFields.communication: scores.communication,
        EvaluationFields.commitment: scores.commitment,
        CommonFields.comment: comment.trim(),
        CommonFields.createdAt: FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> report({
    required String reporterId,
    required ReportTarget target,
    required String targetId,
    required String reason,
  }) async {
    final clean = reason.trim();
    if (clean.length < 3 || clean.length > 500) {
      throw const AppFailure(
        'Descreva o motivo da denúncia (3 a 500 caracteres).',
      );
    }
    await _db.collection(Collections.reports).add({
      ReportFields.reporterId: reporterId,
      ReportFields.targetType: target.name,
      ReportFields.targetId: targetId,
      ReportFields.reason: clean,
      CommonFields.createdAt: FieldValue.serverTimestamp(),
    });
  }

  static void _checkCompleted(Contract contract, bool isAuthor) {
    if (!isAuthor) {
      throw const AppFailure('Você não participa desta contratação.');
    }
    if (contract.status != ContractStatus.completed) {
      throw const AppFailure(
        'As avaliações são liberadas quando a contratação é concluída.',
      );
    }
  }
}
