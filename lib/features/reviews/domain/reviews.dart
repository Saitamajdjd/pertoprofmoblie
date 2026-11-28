import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';

/// Avaliação pública do professor feita por um aluno (`teacherReviews/{contractId}`).
/// Não guarda a identidade do aluno; o professor avaliado não pode lê-la.
class TeacherReview {
  const TeacherReview({
    required this.contractId,
    required this.teacherId,
    required this.rating,
    required this.comment,
    this.createdAt,
  });
  final String contractId, teacherId, comment;
  final int rating;
  final DateTime? createdAt;

  factory TeacherReview.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    return TeacherReview(
      contractId: doc.id,
      teacherId: data[CommonFields.teacherId] as String,
      rating: (data[CommonFields.rating] as num).toInt(),
      comment: data[CommonFields.comment] as String? ?? '',
      createdAt: (data[CommonFields.createdAt] as Timestamp?)?.toDate(),
    );
  }
}

/// Avaliação privada do aluno feita por um professor
/// (`studentEvaluations/{contractId}`): só professores podem ler.
class StudentEvaluation {
  const StudentEvaluation({
    required this.contractId,
    required this.studentId,
    required this.teacherId,
    required this.teacherName,
    required this.rating,
    required this.punctuality,
    required this.communication,
    required this.commitment,
    required this.comment,
    this.createdAt,
  });
  final String contractId, studentId, teacherId, teacherName, comment;
  final int rating, punctuality, communication, commitment;
  final DateTime? createdAt;

  factory StudentEvaluation.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    int score(String key) => (data[key] as num).toInt();
    return StudentEvaluation(
      contractId: doc.id,
      studentId: data[CommonFields.studentId] as String,
      teacherId: data[CommonFields.teacherId] as String,
      teacherName: data[EvaluationFields.teacherName] as String? ?? '',
      rating: score(CommonFields.rating),
      punctuality: score(EvaluationFields.punctuality),
      communication: score(EvaluationFields.communication),
      commitment: score(EvaluationFields.commitment),
      comment: data[CommonFields.comment] as String? ?? '',
      createdAt: (data[CommonFields.createdAt] as Timestamp?)?.toDate(),
    );
  }
}

/// Notas da avaliação privada do aluno.
class StudentScores {
  const StudentScores({
    required this.rating,
    required this.punctuality,
    required this.communication,
    required this.commitment,
  });
  final int rating, punctuality, communication, commitment;

  bool get isComplete => [
    rating,
    punctuality,
    communication,
    commitment,
  ].every((v) => v >= 1 && v <= 5);
}

enum ReportTarget { teacherReview, studentEvaluation, message }
