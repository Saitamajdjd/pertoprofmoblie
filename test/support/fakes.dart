import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/material.dart';
import 'package:perto_prof/core/services/firestore_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:perto_prof/app.dart';
import 'package:perto_prof/features/auth/application/auth_providers.dart';
import 'package:perto_prof/features/auth/data/auth_repository.dart';
import 'package:perto_prof/features/auth/domain/auth_identity.dart';
import 'package:perto_prof/features/lessons/application/lessons_providers.dart';
import 'package:perto_prof/features/lessons/data/agenda_cache.dart';
import 'package:perto_prof/features/lessons/data/reminder_log.dart';
import 'package:perto_prof/features/search/application/saved_searches_controller.dart';
import 'package:perto_prof/features/search/data/saved_search_store.dart';
import 'package:perto_prof/features/profile/data/profile_repository.dart';
import 'package:perto_prof/features/profile/domain/profile_draft.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/profile/domain/user_profile.dart';
import 'package:perto_prof/features/profile/domain/user_role.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/search/application/teacher_search_controller.dart';
import 'package:perto_prof/features/teacher_detail/application/teacher_detail_providers.dart';
import 'package:perto_prof/features/teacher_detail/data/teacher_directory_repository.dart';
import 'package:perto_prof/features/search/data/teacher_search_repository.dart';
import 'package:perto_prof/features/search/domain/teacher_search_filters.dart';

class FakeAuthRepository implements AuthRepository {
  final changes = StreamController<AuthIdentity?>.broadcast(sync: true);
  AuthIdentity? identity;
  Object? error;
  Object? verificationError;
  Future<void>? signInBarrier;
  int creates = 0, verifications = 0, logins = 0;
  bool verifiedOnReload = true;
  @override
  AuthIdentity? get currentIdentity => identity;
  void emit(AuthIdentity? value) {
    identity = value;
    changes.add(value);
  }

  @override
  Stream<AuthIdentity?> watchIdentity() async* {
    yield identity;
    yield* changes.stream;
  }

  void failIfNeeded() {
    if (error != null) throw error!;
  }

  @override
  Future<void> createAccount(String email, String password) async {
    failIfNeeded();
    creates++;
    emit(AuthIdentity(uid: 'uid-1', email: email, emailVerified: false));
  }

  @override
  Future<void> signIn(String email, String password) async {
    if (signInBarrier != null) await signInBarrier;
    failIfNeeded();
    logins++;
    emit(AuthIdentity(uid: 'uid-1', email: email, emailVerified: true));
  }

  @override
  Future<void> signOut() async {
    failIfNeeded();
    emit(null);
  }

  @override
  Future<void> resetPassword(String email) async {
    failIfNeeded();
  }

  @override
  Future<void> sendVerification() async {
    if (verificationError != null) throw verificationError!;
    failIfNeeded();
    verifications++;
  }

  @override
  Future<void> reloadIdentity() async {
    failIfNeeded();
    emit(
      AuthIdentity(
        uid: identity!.uid,
        email: identity!.email,
        emailVerified: verifiedOnReload,
      ),
    );
  }

  /// Senha aceita na reautenticação (exclusão de conta).
  String password = 'Senha@123';
  bool deleted = false;

  @override
  Future<void> reauthenticate(String password) async {
    failIfNeeded();
    if (password != this.password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
  }

  @override
  Future<void> deleteCurrentUser() async {
    failIfNeeded();
    deleted = true;
    emit(null);
  }
}

class FakeProfileRepository implements ProfileRepository {
  ProfileBundle? bundle;
  Object? error;
  int writes = 0;
  void failIfNeeded() {
    if (error != null) throw error!;
  }

  @override
  Future<ProfileBundle?> load(String uid) async {
    failIfNeeded();
    return bundle;
  }

  @override
  Future<void> complete(AuthIdentity identity, ProfileDraft draft) async {
    failIfNeeded();
    writes++;
    bundle = ProfileBundle(
      UserProfile(
        uid: identity.uid,
        fullName: draft.fullName,
        email: identity.email,
        role: draft.role,
        city: draft.city,
        state: draft.state,
      ),
      draft.teacher,
    );
  }

  @override
  Future<void> update(AuthIdentity identity, ProfileDraft draft) =>
      complete(identity, draft);

  int migrations = 0;
  @override
  Future<bool> ensureSearchFields(AuthIdentity identity) async {
    failIfNeeded();
    migrations++;
    return false;
  }
}

/// Aplica a mesma semântica da consulta Firestore sobre uma lista em memória.
class FakeTeacherSearchRepository implements TeacherSearchRepository {
  FakeTeacherSearchRepository([List<TeacherProfile>? teachers])
    : teachers = teachers ?? [];
  List<TeacherProfile> teachers;
  final requests = <TeacherSearchFilters>[];
  Object? error;
  Completer<void>? gate;

  @override
  Future<TeacherSearchPage> search(
    TeacherSearchFilters filters, {
    Object? cursor,
    int pageSize = TeacherSearchRepository.pageSize,
  }) async {
    requests.add(filters);
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    final modes = filters.mode.teachingModes;
    final bands = filters.priceBandKeys;
    final matches = teachers.where((t) {
      return t.active &&
          t.searchKeys.contains(filters.searchKey) &&
          (modes == null || modes.contains(t.teachingMode.name)) &&
          (bands == null || bands.contains(t.priceBand.key));
    }).toList();
    matches.sort(
      (a, b) => switch (filters.sort) {
        SearchSort.rating => b.ratingAverage.compareTo(a.ratingAverage),
        SearchSort.priceAsc => a.hourlyRate.compareTo(b.hourlyRate),
        SearchSort.priceDesc => b.hourlyRate.compareTo(a.hourlyRate),
      },
    );
    final start = cursor as int? ?? 0;
    final page = matches.skip(start).take(pageSize).toList();
    return TeacherSearchPage(
      teachers: page,
      cursor: start + page.length,
      hasMore: page.length == pageSize,
    );
  }
}

/// `teachers/{id}` em memória, com a mesma semântica do Firestore (null = inexistente).
class FakeTeacherDirectoryRepository implements TeacherDirectoryRepository {
  FakeTeacherDirectoryRepository([Map<String, TeacherProfile>? teachers])
    : teachers = teachers ?? {};
  final Map<String, TeacherProfile> teachers;
  final requests = <String>[];
  Object? error;

  @override
  Future<TeacherProfile?> fetch(String teacherId) async {
    requests.add(teacherId);
    if (error != null) throw error!;
    return teachers[teacherId];
  }
}

TeacherProfile sampleTeacher(
  String id, {
  String name = 'Marina Costa',
  List<String> subjects = const ['Matemática'],
  String city = 'Salvador',
  String state = 'BA',
  double rate = 80,
  double rating = 0,
  int ratingCount = 0,
  TeachingMode mode = TeachingMode.both,
  bool active = true,
  List<AvailabilitySlot> slots = const [],
  String availability = 'Segunda a sexta, à tarde',
}) => TeacherProfile(
  userId: id,
  publicName: name,
  subjects: subjects,
  education: 'Licenciatura em Matemática',
  qualifications: 'Ensino médio e pré-vestibular',
  bio: 'Aulas personalizadas com exercícios e acompanhamento semanal.',
  hourlyRate: rate,
  teachingMode: mode,
  availability: slots.isEmpty
      ? availability
      : AvailabilitySlot.summarize(slots),
  availabilitySlots: slots,
  city: city,
  state: state,
  ratingAverage: rating,
  ratingCount: ratingCount,
  active: active,
);

const verifiedStudent = AuthIdentity(
  uid: 'uid-1',
  email: 'ana@example.com',
  emailVerified: true,
);

/// App já autenticado como aluno verificado de Salvador · BA.
Future<
  ({
    FakeAuthRepository auth,
    FakeProfileRepository profiles,
    FakeTeacherSearchRepository search,
    FakeTeacherDirectoryRepository directory,
    Widget app,
  })
>
studentSession({List<TeacherProfile>? teachers}) async {
  final auth = FakeAuthRepository()..identity = verifiedStudent;
  final profiles = FakeProfileRepository();
  await profiles.complete(verifiedStudent, studentDraft());
  final search = FakeTeacherSearchRepository(teachers);
  // Detalhes e busca leem a mesma "coleção" teachers.
  final directory = FakeTeacherDirectoryRepository({
    for (final t in teachers ?? const <TeacherProfile>[]) t.userId: t,
  });
  return (
    auth: auth,
    profiles: profiles,
    search: search,
    directory: directory,
    app: testApp(
      auth: auth,
      profiles: profiles,
      search: search,
      directory: directory,
    ),
  );
}

ProfileDraft studentDraft({bool terms = true}) => ProfileDraft(
  fullName: 'Ana Silva',
  city: 'Salvador',
  state: 'BA',
  role: UserRole.student,
  acceptedTerms: terms,
);
ProfileDraft teacherDraft() => ProfileDraft(
  fullName: 'Ana Silva',
  city: 'Salvador',
  state: 'BA',
  role: UserRole.teacher,
  acceptedTerms: true,
  teacher: const TeacherProfile(
    userId: 'uid-1',
    publicName: 'Ana Silva',
    subjects: ['Matemática'],
    education: 'Licenciatura em Matemática',
    qualifications: 'Ensino fundamental e médio',
    bio: 'Aulas de matemática com atividades personalizadas para cada aluno.',
    hourlyRate: 80.50,
    teachingMode: TeachingMode.both,
    availability: 'Segunda à tarde',
    city: 'Salvador',
    state: 'BA',
  ),
);

/// [firestore] alimenta os repositórios reais da Etapa C (contratações, chat,
/// avaliações, favoritos) com um Firestore em memória.
Widget testApp({
  FakeAuthRepository? auth,
  FakeProfileRepository? profiles,
  FakeTeacherSearchRepository? search,
  FakeTeacherDirectoryRepository? directory,
  FirebaseFirestore? firestore,
  ReminderLog? reminderLog,
  SavedSearchStore? savedSearches,
  AgendaCacheStore? agendaCache,
  List<Override> extra = const [],
}) => ProviderScope(
  overrides: [
    // Lembretes e buscas salvas: em memória (sem SharedPreferences nos testes).
    reminderLogProvider.overrideWithValue(reminderLog ?? MemoryReminderLog()),
    savedSearchStoreProvider.overrideWithValue(
      savedSearches ?? MemorySavedSearchStore(),
    ),
    agendaCacheStoreProvider.overrideWithValue(
      agendaCache ?? MemoryAgendaCacheStore(),
    ),
    ...extra,
    firestoreProvider.overrideWithValue(firestore ?? FakeFirebaseFirestore()),
    teacherDirectoryRepositoryProvider.overrideWithValue(
      directory ?? FakeTeacherDirectoryRepository(),
    ),
    authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
    profileRepositoryProvider.overrideWithValue(
      profiles ?? FakeProfileRepository(),
    ),
    teacherSearchRepositoryProvider.overrideWithValue(
      search ?? FakeTeacherSearchRepository(),
    ),
  ],
  child: const PertoProfApp(),
);
