/// Nomes de coleções e campos usados no Firestore e em `firestore.rules`.
/// Não renomeie sem migração; `test/firestore_schema_test.dart` valida a compatibilidade.
library;

abstract final class Collections {
  static const users = 'users';
  static const teachers = 'teachers';
  static const contracts = 'contracts';
  static const contractLocks = 'contractLocks';
  static const studentProfiles = 'studentProfiles';
  static const teacherReviews = 'teacherReviews';
  static const studentEvaluations = 'studentEvaluations';
  static const reports = 'reports';
}

abstract final class Subcollections {
  static const favorites = 'favorites';
  static const notifications = 'notifications';
  static const messages = 'messages';

  /// Também usada nas consultas collection group da agenda.
  static const proposals = 'proposals';
}

abstract final class CommonFields {
  static const createdAt = 'createdAt';
  static const updatedAt = 'updatedAt';
  static const studentId = 'studentId';
  static const teacherId = 'teacherId';
  static const contractId = 'contractId';
  static const proposalId = 'proposalId';
  static const status = 'status';
  static const city = 'city';
  static const state = 'state';
  static const comment = 'comment';
  static const rating = 'rating';
}

abstract final class UserFields {
  static const uid = 'uid';
  static const fullName = 'fullName';
  static const email = 'email';
  static const role = 'role';
  static const termsVersion = 'termsVersion';
  static const termsAcceptedAt = 'termsAcceptedAt';
}

abstract final class TeacherFields {
  static const userId = 'userId';
  static const publicName = 'publicName';
  static const subjects = 'subjects';
  static const education = 'education';
  static const qualifications = 'qualifications';
  static const bio = 'bio';
  static const hourlyRate = 'hourlyRate';
  static const teachingMode = 'teachingMode';
  static const availability = 'availability';
  static const availabilitySlots = 'availabilitySlots';
  static const active = 'active';
  static const cityNorm = 'cityNorm';
  static const searchKeys = 'searchKeys';
  static const priceBand = 'priceBand';
  static const ratingAverage = 'ratingAverage';
  static const ratingCount = 'ratingCount';
  static const ratingSum = 'ratingSum';
  static const lastReviewId = 'lastReviewId';
}

abstract final class AvailabilityFields {
  static const weekday = 'weekday';
  static const startMinute = 'startMinute';
  static const endMinute = 'endMinute';
}

abstract final class ContractFields {
  static const studentSnapshot = 'studentSnapshot';
  static const teacherSnapshot = 'teacherSnapshot';
  static const message = 'message';
  static const endRequestedBy = 'endRequestedBy';
  static const endRequestedAt = 'endRequestedAt';

  /// `accepted` ou `expired` (24 h sem resposta).
  static const endResolution = 'endResolution';
  static const respondedAt = 'respondedAt';
  static const completedAt = 'completedAt';
  static const closedBy = 'closedBy';
  static const closedReason = 'closedReason';
  static const studentReadAt = 'studentReadAt';
  static const teacherReadAt = 'teacherReadAt';
}

/// Cópia de perfil gravada na contratação.
abstract final class SnapshotFields {
  static const name = 'name';
  static const publicName = 'publicName';
  static const bio = 'bio';
  static const interests = 'interests';
  static const goals = 'goals';
}

abstract final class ProposalFields {
  static const proposedBy = 'proposedBy';
  static const startAt = 'startAt';
  static const endAt = 'endAt';
  static const meetingUrl = 'meetingUrl';
  static const mode = 'mode';
  static const note = 'note';
  static const version = 'version';
  static const responseNote = 'responseNote';
  static const respondedAt = 'respondedAt';
  static const cancelledBy = 'cancelledBy';
  static const cancelledAt = 'cancelledAt';
  static const studentConfirmedAt = 'studentConfirmedAt';
  static const teacherConfirmedAt = 'teacherConfirmedAt';
}

abstract final class MessageFields {
  static const senderId = 'senderId';
  static const type = 'type';
  static const text = 'text';
}

abstract final class NotificationFields {
  static const type = 'type';
  static const actorId = 'actorId';
  static const actorName = 'actorName';
  static const read = 'read';
}

abstract final class EvaluationFields {
  static const teacherName = 'teacherName';
  static const punctuality = 'punctuality';
  static const communication = 'communication';
  static const commitment = 'commitment';
}

abstract final class ReportFields {
  static const reporterId = 'reporterId';
  static const targetType = 'targetType';
  static const targetId = 'targetId';
  static const reason = 'reason';
}
