import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firestore_provider.dart';
import '../../../core/time/clock.dart';
import '../../auth/application/auth_providers.dart';
import '../../favorites/data/favorites_repository.dart';
import '../../profile/data/student_profile_repository.dart';
import '../../profile/domain/user_role.dart';
import '../../reviews/data/reviews_repository.dart';
import '../../reviews/domain/reviews.dart';
import '../data/contracts_repository.dart';
import '../domain/app_notification.dart';
import '../domain/chat_message.dart';
import '../domain/contract.dart';
import '../domain/schedule_proposal.dart';

final contractsRepositoryProvider = Provider(
  (ref) => ContractsRepository(
    ref.watch(firestoreProvider),
    clock: ref.watch(clockProvider),
  ),
);
final reviewsRepositoryProvider = Provider(
  (ref) => ReviewsRepository(ref.watch(firestoreProvider)),
);
final favoritesRepositoryProvider = Provider(
  (ref) => FavoritesRepository(ref.watch(firestoreProvider)),
);
final studentProfileRepositoryProvider = Provider(
  (ref) => StudentProfileRepository(ref.watch(firestoreProvider)),
);

/// UID da sessão atual (vazio sem login).
final currentUidProvider = Provider<String>(
  (ref) => ref.watch(identityProvider).value?.uid ?? '',
);

final currentRoleProvider = Provider<UserRole?>(
  (ref) => ref.watch(profileProvider).value?.user.role,
);

/// Contratações do usuário (como aluno ou professor), mais recentes primeiro.
final myContractsProvider = StreamProvider.autoDispose<List<Contract>>((ref) {
  final uid = ref.watch(currentUidProvider);
  final role = ref.watch(currentRoleProvider);
  if (uid.isEmpty || role == null) return Stream.value(const []);
  return ref
      .watch(contractsRepositoryProvider)
      .watchContracts(uid, asTeacher: role == UserRole.teacher);
});

final contractProvider = StreamProvider.autoDispose.family<Contract?, String>(
  (ref, id) => ref.watch(contractsRepositoryProvider).watchContract(id),
);

final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>(
      (ref, id) => ref.watch(contractsRepositoryProvider).watchMessages(id),
    );

final proposalsProvider = StreamProvider.autoDispose
    .family<Map<String, ScheduleProposal>, String>(
      (ref, id) => ref.watch(contractsRepositoryProvider).watchProposals(id),
    );

final teacherAgendaProvider =
    StreamProvider.autoDispose<List<ScheduleProposal>>((ref) {
      final uid = ref.watch(currentUidProvider);
      if (uid.isEmpty) return Stream.value(const []);
      return ref.watch(contractsRepositoryProvider).watchTeacherAgenda(uid);
    });

final notificationsProvider = StreamProvider.autoDispose<List<AppNotification>>(
  (ref) {
    final uid = ref.watch(currentUidProvider);
    if (uid.isEmpty) return Stream.value(const []);
    return ref.watch(contractsRepositoryProvider).watchNotifications(uid);
  },
);

final unreadNotificationsProvider = Provider.autoDispose<int>(
  (ref) =>
      ref.watch(notificationsProvider).value?.where((n) => !n.read).length ?? 0,
);

/// Contratação pendente/ativa do aluno atual com um professor (trava).
final openContractIdProvider = FutureProvider.autoDispose
    .family<String?, String>((ref, teacherId) {
      final uid = ref.watch(currentUidProvider);
      if (uid.isEmpty) return null;
      return ref
          .watch(contractsRepositoryProvider)
          .openContractId(uid, teacherId);
    }, retry: (_, _) => null);

final favoriteIdsProvider = StreamProvider.autoDispose<List<String>>((ref) {
  final uid = ref.watch(currentUidProvider);
  if (uid.isEmpty || ref.watch(currentRoleProvider) != UserRole.student) {
    return Stream.value(const []);
  }
  return ref.watch(favoritesRepositoryProvider).watchIds(uid);
});

final teacherReviewsProvider = StreamProvider.autoDispose
    .family<List<TeacherReview>, String>(
      (ref, teacherId) =>
          ref.watch(reviewsRepositoryProvider).watchTeacherReviews(teacherId),
    );

final studentEvaluationsProvider = StreamProvider.autoDispose
    .family<List<StudentEvaluation>, String>(
      (ref, studentId) => ref
          .watch(reviewsRepositoryProvider)
          .watchStudentEvaluations(studentId),
    );

final ownTeacherReviewProvider = FutureProvider.autoDispose
    .family<TeacherReview?, String>(
      (ref, contractId) =>
          ref.watch(reviewsRepositoryProvider).ownTeacherReview(contractId),
      retry: (_, _) => null,
    );

final ownStudentEvaluationProvider = FutureProvider.autoDispose
    .family<StudentEvaluation?, String>(
      (ref, contractId) =>
          ref.watch(reviewsRepositoryProvider).evaluationFor(contractId),
      retry: (_, _) => null,
    );

final studentPublicProfileProvider =
    FutureProvider.autoDispose<StudentPublicProfile>((ref) {
      final uid = ref.watch(currentUidProvider);
      if (uid.isEmpty) return StudentPublicProfile.empty;
      return ref.watch(studentProfileRepositoryProvider).load(uid);
    }, retry: (_, _) => null);
