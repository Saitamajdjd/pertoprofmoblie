import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// Necessário para avisar consultas collection group no fake (só em testes).
// ignore: implementation_imports
import 'package:fake_cloud_firestore/src/query_snapshot_stream_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:perto_prof/features/auth/domain/auth_identity.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/lessons/data/agenda_cache.dart';
import 'package:perto_prof/features/lessons/data/reminder_log.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/profile/domain/user_profile.dart';
import 'package:perto_prof/features/profile/domain/user_role.dart';
import 'fakes.dart';

/// Aluna "Ana Silva" (uid-1, Salvador) e professora "Tina Costa" (tina).
const studentUid = 'uid-1';
const teacherUid = 'tina';

final tina = sampleTeacher(
  teacherUid,
  name: 'Tina Costa',
  subjects: ['Matemática'],
  rate: 90,
);

const studentSnapshot = StudentSnapshot(
  name: 'Ana Silva',
  city: 'Salvador',
  state: 'BA',
  bio: 'Estudo para o ENEM.',
  interests: ['Matemática'],
  goals: 'Melhorar em funções',
);

/// O `runTransaction` do fake_cloud_firestore dispara as escritas sem
/// aguardá-las (o Firestore real só retorna após o commit). Esta subclasse
/// espera as escritas pendentes para reproduzir o comportamento real.
class SettlingFakeFirestore extends FakeFirebaseFirestore {
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    final result = await super.runTransaction(
      transactionHandler,
      timeout: timeout,
      maxAttempts: maxAttempts,
    );
    // Microtarefas (e não timers): funcionam também no relógio simulado dos
    // testes de widget, em que Future.delayed só avança com pump().
    for (var i = 0; i < 50; i++) {
      await Future<void>.microtask(() {});
    }
    // O fake só avisa ouvintes do caminho exato da coleção; o Firestore real
    // também atualiza consultas collection group (agenda e lembretes).
    await QuerySnapshotStreamManager().fireSnapshotUpdate<Map<String, dynamic>>(
      this,
      'proposals',
      id: '*',
    );
    return result;
  }
}

/// Firestore em memória com o perfil público da professora.
Future<FakeFirebaseFirestore> seededFirestore() async {
  final db = SettlingFakeFirestore();
  await db.collection('teachers').doc(teacherUid).set({
    ...tina.editableMap(),
    'userId': teacherUid,
    'active': true,
    'ratingAverage': 0,
    'ratingCount': 0,
    'createdAt': Timestamp.now(),
    'updatedAt': Timestamp.now(),
  });
  return db;
}

Future<String> requestAndAccept(ContractsRepository repo) async {
  final id = await repo.requestContract(
    studentId: studentUid,
    student: studentSnapshot,
    teacher: tina,
    message: 'Quero aulas de matemática.',
  );
  await repo.respond(id, teacherUid, accept: true);
  return id;
}

/// App autenticado como a aluna ou como a professora, sobre o mesmo Firestore.
Widget sessionApp(
  FakeFirebaseFirestore db, {
  required bool asTeacher,
  ReminderLog? reminderLog,
  AgendaCacheStore? agendaCache,
  List<Override> extra = const [],
}) {
  final auth = FakeAuthRepository()
    ..identity = AuthIdentity(
      uid: asTeacher ? teacherUid : studentUid,
      email: asTeacher ? 'tina@example.com' : 'ana@example.com',
      emailVerified: true,
    );
  final profiles = FakeProfileRepository()
    ..bundle = asTeacher
        ? ProfileBundle(
            const UserProfile(
              uid: teacherUid,
              fullName: 'Tina Costa',
              email: 'tina@example.com',
              role: UserRole.teacher,
              city: 'Salvador',
              state: 'BA',
            ),
            tina,
          )
        : const ProfileBundle(
            UserProfile(
              uid: studentUid,
              fullName: 'Ana Silva',
              email: 'ana@example.com',
              role: UserRole.student,
              city: 'Salvador',
              state: 'BA',
            ),
            null,
          );
  // Chave única: trocar de sessão monta um ProviderScope novo em vez de
  // reaproveitar o anterior (overrides não mudam em um escopo existente).
  return KeyedSubtree(
    key: UniqueKey(),
    child: testApp(
      auth: auth,
      profiles: profiles,
      search: FakeTeacherSearchRepository([tina]),
      directory: FakeTeacherDirectoryRepository({teacherUid: tina}),
      firestore: db,
      reminderLog: reminderLog,
      agendaCache: agendaCache,
      extra: extra,
    ),
  );
}

DateTime inDays(int days, {int hour = 14, int minute = 0}) {
  final base = DateTime.now().add(Duration(days: days));
  return DateTime(base.year, base.month, base.day, hour, minute);
}
