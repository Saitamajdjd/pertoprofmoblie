import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../profile/domain/user_role.dart';
import '../application/teacher_detail_providers.dart';
import 'teacher_actions.dart';
import 'teacher_profile_view.dart';

/// Detalhes de um professor, lidos do Firestore no momento da abertura.
/// O identificador só trafega internamente (não aparece na tela nem na URL).
class TeacherDetailScreen extends ConsumerWidget {
  const TeacherDetailScreen({required this.teacherId, super.key});
  final String teacherId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(teacherDetailProvider(teacherId));
    // Favoritos, contratação e avaliações publicadas são recursos de alunos.
    final student = ref.watch(currentRoleProvider) == UserRole.student;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Professor'),
        toolbarHeight: AppTokens.toolbarHeight(context),
        actions: [if (student) FavoriteButton(teacherId: teacherId)],
      ),
      body: PageBody(
        child: detail.when(
          skipLoadingOnRefresh: false,
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Carregando perfil do professor',
              ),
            ),
          ),
          error: (error, _) => LoadErrorView(
            error: error,
            title: 'Não foi possível carregar o perfil',
            onRetry: () => ref.invalidate(teacherDetailProvider(teacherId)),
          ),
          data: (teacher) {
            if (teacher == null) {
              return _Unavailable(
                icon: Icons.person_off_outlined,
                title: 'Professor não encontrado',
                description:
                    'Este perfil não existe mais ou foi removido pelo professor.',
              );
            }
            // Perfis pausados não são apresentados como disponíveis.
            if (!teacher.active) {
              return _Unavailable(
                icon: Icons.pause_circle_outline_rounded,
                title: 'Perfil indisponível no momento',
                description:
                    '${teacher.publicName} pausou o perfil e não está aceitando novos alunos agora.',
              );
            }
            return TeacherProfileView(
              teacher: teacher,
              action: student ? HireButton(teacher: teacher) : null,
              footer: student ? TeacherReviewsSection(teacher: teacher) : null,
            );
          },
        ),
      ),
    );
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({
    required this.icon,
    required this.title,
    required this.description,
  });
  final IconData icon;
  final String title, description;

  @override
  Widget build(BuildContext context) => EmptyState(
    icon: icon,
    title: title,
    description: description,
    action: TextButton(
      onPressed: () => Navigator.maybePop(context),
      child: const Text('Voltar para a busca'),
    ),
  );
}
