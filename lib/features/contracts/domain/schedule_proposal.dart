import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';
import '../../../l10n/l10n.dart';
import '../../profile/domain/teacher_profile.dart';
import 'chat_message.dart';

/// Modalidade de uma aula: presencial ou online (nunca "ambas").
const lessonModes = [TeachingMode.online, TeachingMode.inPerson];

TeachingMode? _parseLessonMode(Object? value) {
  final mode = TeachingMode.values.asNameMap()[value];
  return lessonModes.contains(mode) ? mode : null;
}

/// pending ─> accepted (confirmada) | declined | changeRequested
/// changeRequested ─(proponente edita, versão +1)─> pending
enum ProposalStatus {
  pending,
  accepted,
  declined,
  changeRequested,

  /// Aula confirmada cancelada por uma das partes antes do início.
  cancelled;

  /// Texto exibido (o valor gravado no Firestore é [name]).
  String get label => switch (this) {
    pending => strings.proposalStatusPending,
    accepted => strings.proposalStatusAccepted,
    declined => strings.proposalStatusDeclined,
    changeRequested => strings.proposalStatusChangeRequested,
    cancelled => strings.proposalStatusCancelled,
  };
}

class ScheduleProposal {
  const ScheduleProposal({
    required this.id,
    required this.contractId,
    required this.studentId,
    required this.teacherId,
    required this.proposedBy,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.version,
    this.meetingUrl,
    this.note = '',
    this.responseNote,
    this.respondedAt,
    this.mode,
    this.cancelledBy,
    this.cancelledAt,
    this.studentConfirmedAt,
    this.teacherConfirmedAt,
  });

  /// Presença confirmada por cada parte (opcional; não confirmar não cancela).
  final DateTime? studentConfirmedAt, teacherConfirmedAt;

  DateTime? confirmedAtOf(String uid) => uid == studentId
      ? studentConfirmedAt
      : uid == teacherId
      ? teacherConfirmedAt
      : null;

  /// [contractId] é o documento pai (`contracts/{contractId}/proposals/{id}`).
  final String id, contractId, studentId, teacherId, proposedBy, note;
  final DateTime startAt, endAt;
  final ProposalStatus status;
  final int version;
  final String? meetingUrl, responseNote;
  final DateTime? respondedAt;

  /// Presencial ou online. Propostas antigas não têm o campo: veja
  /// [effectiveMode].
  final TeachingMode? mode;

  /// Quem cancelou a aula e quando (aulas canceladas a partir desta versão).
  final String? cancelledBy;
  final DateTime? cancelledAt;

  /// Modalidade informada ou, em propostas antigas, online se houver link.
  TeachingMode? get effectiveMode =>
      mode ?? (meetingUrl != null ? TeachingMode.online : null);

  factory ScheduleProposal.fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data()!;
    DateTime? time(String key) => (data[key] as Timestamp?)?.toDate();
    return ScheduleProposal(
      id: doc.id,
      contractId: doc.reference.parent.parent?.id ?? '',
      studentId: data[CommonFields.studentId] as String,
      teacherId: data[CommonFields.teacherId] as String,
      proposedBy: data[ProposalFields.proposedBy] as String,
      startAt: time(ProposalFields.startAt)!,
      endAt: time(ProposalFields.endAt)!,
      status: ProposalStatus.values.byName(data[CommonFields.status] as String),
      version: (data[ProposalFields.version] as num).toInt(),
      meetingUrl: data[ProposalFields.meetingUrl] as String?,
      note: data[ProposalFields.note] as String? ?? '',
      responseNote: data[ProposalFields.responseNote] as String?,
      respondedAt: time(ProposalFields.respondedAt),
      mode: _parseLessonMode(data[ProposalFields.mode]),
      cancelledBy: data[ProposalFields.cancelledBy] as String?,
      cancelledAt: time(ProposalFields.cancelledAt),
      studentConfirmedAt: time(ProposalFields.studentConfirmedAt),
      teacherConfirmedAt: time(ProposalFields.teacherConfirmedAt),
    );
  }

  bool isResponder(String uid) =>
      uid != proposedBy && (uid == studentId || uid == teacherId);

  /// Uma proposta vencida (início no passado) não pode mais ser confirmada.
  bool isExpired([DateTime? now]) => !startAt.isAfter(now ?? DateTime.now());

  bool canRespond(String uid, [DateTime? now]) =>
      isResponder(uid) && status == ProposalStatus.pending && !isExpired(now);

  bool canEdit(String uid) =>
      uid == proposedBy &&
      (status == ProposalStatus.pending ||
          status == ProposalStatus.changeRequested);

  bool overlaps(DateTime start, DateTime end) =>
      start.isBefore(endAt) && startAt.isBefore(end);
}

/// Dados editáveis de uma proposta.
class ProposalInput {
  const ProposalInput({
    required this.startAt,
    required this.endAt,
    this.meetingUrl,
    this.note = '',
    this.mode = TeachingMode.online,
  });
  final DateTime startAt, endAt;
  final String? meetingUrl;
  final String note;

  /// [TeachingMode.online] ou [TeachingMode.inPerson].
  final TeachingMode mode;
}

const maxLessonDuration = Duration(hours: 12);

/// Motivo gravado nas aulas futuras canceladas ao encerrar a contratação.
const contractEndedReason = 'Contratação encerrada.';

/// Limite de aulas criadas de uma vez na repetição semanal.
const maxRepeatedLessons = 12;

/// Motivo gravado nas aulas futuras canceladas pela exclusão de uma conta.
const accountDeletedLessonReason = 'Conta excluída.';

/// Validação espelhada de firestore.rules (validTimes/validUrl).
String? validateProposal(ProposalInput input, {DateTime? now}) {
  final current = now ?? DateTime.now();
  if (!input.startAt.isAfter(current)) {
    return 'Escolha uma data e um horário no futuro.';
  }
  if (!input.endAt.isAfter(input.startAt)) {
    return 'O horário de término precisa ser depois do início.';
  }
  if (input.endAt.difference(input.startAt) > maxLessonDuration) {
    return 'Uma aula pode durar no máximo 12 horas.';
  }
  final url = input.meetingUrl;
  if (url != null && url.isNotEmpty && !isValidMeetingUrl(url)) {
    return 'Informe um link válido, começando com https://';
  }
  if (!lessonModes.contains(input.mode)) {
    return 'Escolha se a aula será online ou presencial.';
  }
  if (input.note.length > 300) {
    return 'Use no máximo 300 caracteres na observação.';
  }
  return null;
}
