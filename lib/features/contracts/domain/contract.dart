import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore/firestore_schema.dart';
import '../../../l10n/l10n.dart';

/// Ciclo de vida da contratação (mesma máquina de estados de firestore.rules):
///
/// pending ─┬─> accepted ──(pedido + confirmação da outra parte)──> completed
///          ├─> declined   (professor)
///          └─> cancelled  (aluno)
///
/// "Aceita" e "em andamento" são o mesmo estado (`accepted`): após o aceite a
/// contratação está ativa até as duas partes confirmarem o encerramento.
/// Um pedido de encerramento sem confirmação mantém `accepted` (discordância).
enum ContractStatus {
  pending,
  accepted,
  declined,
  cancelled,
  completed;

  /// Texto exibido (o valor gravado no Firestore é [name]).
  String get label => switch (this) {
    pending => strings.contractStatusPending,
    accepted => strings.contractStatusAccepted,
    declined => strings.contractStatusDeclined,
    cancelled => strings.contractStatusCancelled,
    completed => strings.contractStatusCompleted,
  };

  bool get isOpen => this == pending || this == accepted;
}

/// Nome gravado no lugar do participante que excluiu a conta (dado salvo no
/// Firestore e conferido pelas regras: não traduzir nem alterar).
const deletedUserName = 'Usuário removido';

/// Motivo gravado na contratação encerrada pela exclusão de uma conta.
const accountDeletedReason = 'accountDeleted';

/// Prazo para a outra parte responder a um pedido de encerramento; sem
/// resposta, a contratação é encerrada automaticamente.
const endResponseWindow = Duration(hours: 24);

/// Como o encerramento foi concluído (`contracts.endResolution`).
enum EndResolution { accepted, expired }

/// Dados que o aluno compartilha com o professor ao solicitar a contratação.
class StudentSnapshot {
  const StudentSnapshot({
    required this.name,
    required this.city,
    required this.state,
    this.bio = '',
    this.interests = const [],
    this.goals = '',
  });
  final String name, city, state, bio, goals;
  final List<String> interests;

  /// Cópia sem dados pessoais (conta excluída).
  static const anonymized = StudentSnapshot(
    name: deletedUserName,
    city: '',
    state: '',
  );

  factory StudentSnapshot.fromMap(Map<String, dynamic> data) => StudentSnapshot(
    name: data[SnapshotFields.name] as String,
    city: data[CommonFields.city] as String,
    state: data[CommonFields.state] as String,
    bio: data[SnapshotFields.bio] as String? ?? '',
    interests: List<String>.from(
      data[SnapshotFields.interests] as List? ?? const [],
    ),
    goals: data[SnapshotFields.goals] as String? ?? '',
  );

  Map<String, dynamic> toMap() => {
    SnapshotFields.name: name,
    CommonFields.city: city,
    CommonFields.state: state,
    SnapshotFields.bio: bio,
    SnapshotFields.interests: interests,
    SnapshotFields.goals: goals,
  };
}

class TeacherSnapshot {
  const TeacherSnapshot({
    required this.publicName,
    required this.city,
    required this.state,
  });
  final String publicName, city, state;

  /// Cópia sem dados pessoais (conta excluída).
  static const anonymized = TeacherSnapshot(
    publicName: deletedUserName,
    city: '',
    state: '',
  );

  factory TeacherSnapshot.fromMap(Map<String, dynamic> data) => TeacherSnapshot(
    publicName: data[SnapshotFields.publicName] as String,
    city: data[CommonFields.city] as String,
    state: data[CommonFields.state] as String,
  );

  Map<String, dynamic> toMap() => {
    SnapshotFields.publicName: publicName,
    CommonFields.city: city,
    CommonFields.state: state,
  };
}

class Contract {
  const Contract({
    required this.id,
    required this.studentId,
    required this.teacherId,
    required this.status,
    required this.student,
    required this.teacher,
    this.message = '',
    this.endRequestedBy,
    this.createdAt,
    this.respondedAt,
    this.completedAt,
    this.closedReason,
    this.studentReadAt,
    this.teacherReadAt,
    this.endRequestedAt,
    this.endResolution,
  });

  /// Início do prazo de 24 h do pedido de encerramento (`null` em pedidos
  /// antigos, sem prazo, ou enquanto o servidor ainda não gravou a hora).
  final DateTime? endRequestedAt;
  final EndResolution? endResolution;

  /// Limite para a outra parte responder ao pedido de encerramento.
  DateTime? get endDeadline => endRequestedAt?.add(endResponseWindow);

  /// Pedido sem resposta além do prazo: a contratação deve ser encerrada.
  bool endExpired(DateTime now) =>
      status == ContractStatus.accepted &&
      endRequestedBy != null &&
      endDeadline != null &&
      !now.isBefore(endDeadline!);

  /// Até quando cada parte leu o chat (indicador de mensagem lida).
  final DateTime? studentReadAt, teacherReadAt;

  DateTime? readAtOf(String uid) =>
      isStudent(uid) ? studentReadAt : teacherReadAt;

  final String id, studentId, teacherId, message;
  final ContractStatus status;
  final StudentSnapshot student;
  final TeacherSnapshot teacher;
  final String? endRequestedBy;
  final DateTime? createdAt, respondedAt, completedAt;

  /// `accountDeleted` quando uma das partes excluiu a conta.
  final String? closedReason;

  bool get closedByAccountDeletion => closedReason == accountDeletedReason;

  /// A mesma contratação com os dados de [uid] anonimizados (o que fica
  /// gravado e o nome usado nos avisos enviados durante a exclusão).
  Contract anonymizedFor(String uid) => Contract(
    id: id,
    studentId: studentId,
    teacherId: teacherId,
    status: status,
    student: isStudent(uid) ? StudentSnapshot.anonymized : student,
    teacher: isTeacher(uid) ? TeacherSnapshot.anonymized : teacher,
    message: message,
    endRequestedBy: endRequestedBy,
    createdAt: createdAt,
    respondedAt: respondedAt,
    completedAt: completedAt,
    closedReason: closedReason,
    studentReadAt: studentReadAt,
    teacherReadAt: teacherReadAt,
    endRequestedAt: endRequestedAt,
    endResolution: endResolution,
  );

  factory Contract.fromSnapshot(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    DateTime? time(String key) => (data[key] as Timestamp?)?.toDate();
    return Contract(
      id: doc.id,
      studentId: data[CommonFields.studentId] as String,
      teacherId: data[CommonFields.teacherId] as String,
      status: ContractStatus.values.byName(data[CommonFields.status] as String),
      student: StudentSnapshot.fromMap(
        Map<String, dynamic>.from(data[ContractFields.studentSnapshot] as Map),
      ),
      teacher: TeacherSnapshot.fromMap(
        Map<String, dynamic>.from(data[ContractFields.teacherSnapshot] as Map),
      ),
      message: data[ContractFields.message] as String? ?? '',
      endRequestedBy: data[ContractFields.endRequestedBy] as String?,
      createdAt: time(CommonFields.createdAt),
      respondedAt: time(ContractFields.respondedAt),
      completedAt: time(ContractFields.completedAt),
      closedReason: data[ContractFields.closedReason] as String?,
      studentReadAt: time(ContractFields.studentReadAt),
      teacherReadAt: time(ContractFields.teacherReadAt),
      endRequestedAt: time(ContractFields.endRequestedAt),
      endResolution: EndResolution.values
          .asNameMap()[data[ContractFields.endResolution]],
    );
  }

  bool isStudent(String uid) => uid == studentId;
  bool isTeacher(String uid) => uid == teacherId;
  bool isParty(String uid) => isStudent(uid) || isTeacher(uid);

  String otherPartyId(String uid) => isStudent(uid) ? teacherId : studentId;
  String otherPartyName(String uid) =>
      isStudent(uid) ? teacher.publicName : student.name;
  String nameOf(String uid) =>
      isStudent(uid) ? student.name : teacher.publicName;

  /// Chat e propostas só funcionam com a contratação ativa (mesma regra do Firestore).
  bool get chatOpen => status == ContractStatus.accepted;
  bool get chatVisible =>
      status == ContractStatus.accepted || status == ContractStatus.completed;

  bool endRequestedByOther(String uid) =>
      endRequestedBy != null && endRequestedBy != uid;
}
