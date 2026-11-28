import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/firebase_bootstrap.dart';
import '../../profile/domain/teacher_profile.dart';
import '../data/teacher_directory_repository.dart';

final teacherDirectoryRepositoryProvider = Provider<TeacherDirectoryRepository>(
  (ref) => FirestoreTeacherDirectoryRepository(FirebaseBootstrap.firestore),
);

/// Perfil atualizado lido do Firestore ao abrir os detalhes (não reaproveita
/// o resultado da busca, que pode estar desatualizado ou pausado).
/// Sem nova tentativa automática (padrão do Riverpod 3): a tela oferece
/// "Tentar novamente", evitando leituras repetidas no Firestore após um erro.
final teacherDetailProvider = FutureProvider.autoDispose
    .family<TeacherProfile?, String>(
      (ref, teacherId) =>
          ref.watch(teacherDirectoryRepositoryProvider).fetch(teacherId),
      retry: (_, _) => null,
    );
