import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../contracts/domain/contract.dart';
import '../../contracts/domain/schedule_proposal.dart';
import '../../profile/domain/teacher_profile.dart';

/// Última agenda carregada, para consulta sem internet.
///
/// Guarda só o necessário para listar as aulas (datas, situação, modalidade,
/// link e o nome da outra parte), separada por usuário, e é apagada ao sair
/// da conta ou excluí-la — o app não mantém o cache completo do Firestore no
/// navegador por privacidade.
class CachedAgenda {
  const CachedAgenda({
    required this.lessons,
    required this.contracts,
    required this.savedAt,
  });
  final List<ScheduleProposal> lessons;
  final Map<String, Contract> contracts;
  final DateTime savedAt;
}

final agendaCacheStoreProvider = Provider<AgendaCacheStore>(
  (ref) => SharedPreferencesAgendaCacheStore(),
);

abstract interface class AgendaCacheStore {
  Future<CachedAgenda?> load(String uid);
  Future<void> save(String uid, CachedAgenda agenda);
  Future<void> clear();
}

Map<String, Object?> _lessonJson(ScheduleProposal p) => {
  'id': p.id,
  'contractId': p.contractId,
  'studentId': p.studentId,
  'teacherId': p.teacherId,
  'proposedBy': p.proposedBy,
  'startAt': p.startAt.millisecondsSinceEpoch,
  'endAt': p.endAt.millisecondsSinceEpoch,
  'status': p.status.name,
  'version': p.version,
  'meetingUrl': p.meetingUrl,
  'mode': p.mode?.name,
  'note': p.note,
  'cancelledBy': p.cancelledBy,
};

ScheduleProposal? _lessonFrom(Object? raw) {
  if (raw is! Map) return null;
  try {
    DateTime at(String key) =>
        DateTime.fromMillisecondsSinceEpoch(raw[key] as int);
    return ScheduleProposal(
      id: raw['id'] as String,
      contractId: raw['contractId'] as String,
      studentId: raw['studentId'] as String,
      teacherId: raw['teacherId'] as String,
      proposedBy: raw['proposedBy'] as String,
      startAt: at('startAt'),
      endAt: at('endAt'),
      status: ProposalStatus.values.byName(raw['status'] as String),
      version: raw['version'] as int,
      meetingUrl: raw['meetingUrl'] as String?,
      mode: TeachingMode.values.asNameMap()[raw['mode']],
      note: raw['note'] as String? ?? '',
      cancelledBy: raw['cancelledBy'] as String?,
    );
  } on Object {
    return null;
  }
}

Map<String, Object?> _contractJson(Contract c) => {
  'id': c.id,
  'studentId': c.studentId,
  'teacherId': c.teacherId,
  'status': c.status.name,
  'studentName': c.student.name,
  'teacherName': c.teacher.publicName,
};

Contract? _contractFrom(Object? raw) {
  if (raw is! Map) return null;
  try {
    return Contract(
      id: raw['id'] as String,
      studentId: raw['studentId'] as String,
      teacherId: raw['teacherId'] as String,
      status: ContractStatus.values.byName(raw['status'] as String),
      student: StudentSnapshot(
        name: raw['studentName'] as String,
        city: '',
        state: '',
      ),
      teacher: TeacherSnapshot(
        publicName: raw['teacherName'] as String,
        city: '',
        state: '',
      ),
    );
  } on Object {
    return null;
  }
}

String encodeAgenda(CachedAgenda agenda) => jsonEncode({
  'savedAt': agenda.savedAt.millisecondsSinceEpoch,
  'lessons': [for (final l in agenda.lessons) _lessonJson(l)],
  'contracts': [for (final c in agenda.contracts.values) _contractJson(c)],
});

CachedAgenda? decodeAgenda(String raw) {
  try {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return CachedAgenda(
      savedAt: DateTime.fromMillisecondsSinceEpoch(data['savedAt'] as int),
      lessons: [for (final l in data['lessons'] as List) ?_lessonFrom(l)],
      contracts: {
        for (final contract in [
          for (final c in data['contracts'] as List) ?_contractFrom(c),
        ])
          contract.id: contract,
      },
    );
  } on Object {
    return null;
  }
}

class SharedPreferencesAgendaCacheStore implements AgendaCacheStore {
  static const _prefix = 'agenda.cache.';

  @override
  Future<CachedAgenda?> load(String uid) async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(
        '$_prefix$uid',
      );
      return raw == null ? null : decodeAgenda(raw);
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(String uid, CachedAgenda agenda) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        '$_prefix$uid',
        encodeAgenda(agenda),
      );
    } on Object {
      // Sem armazenamento: sem consulta offline nesta sessão.
    }
  }

  @override
  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
        await prefs.remove(key);
      }
    } on Object {
      // Nada a limpar.
    }
  }
}

class MemoryAgendaCacheStore implements AgendaCacheStore {
  final data = <String, String>{};

  @override
  Future<CachedAgenda?> load(String uid) async =>
      data[uid] == null ? null : decodeAgenda(data[uid]!);

  @override
  Future<void> save(String uid, CachedAgenda agenda) async =>
      data[uid] = encodeAgenda(agenda);

  @override
  Future<void> clear() async => data.clear();
}
