import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/async_action.dart';
import '../../auth/application/auth_providers.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/contract.dart';
import '../../contracts/presentation/contracts_view.dart';
import '../../profile/domain/teacher_profile.dart';
import '../../reviews/domain/reviews.dart';
import '../../reviews/presentation/review_sheets.dart';

/// Coração de favorito com atualização imediata (stream do Firestore).
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({required this.teacherId, super.key});
  final String teacherId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ids = ref.watch(favoriteIdsProvider).value ?? const [];
    final favorite = ids.contains(teacherId);
    return IconButton(
      key: ValueKey('favorito-$teacherId'),
      tooltip: favorite ? 'Remover dos favoritos' : 'Adicionar aos favoritos',
      isSelected: favorite,
      onPressed: () {
        final repo = ref.read(favoritesRepositoryProvider);
        final uid = ref.read(currentUidProvider);
        runAction(
          context,
          () =>
              favorite ? repo.remove(uid, teacherId) : repo.add(uid, teacherId),
        );
      },
      icon: const Icon(Icons.favorite_border_rounded),
      selectedIcon: Icon(Icons.favorite_rounded, color: AppColors.favorite),
    );
  }
}

/// "Contratar professor" ou acesso à solicitação/contratação já existente.
class HireButton extends ConsumerWidget {
  const HireButton({required this.teacher, super.key});
  final TeacherProfile teacher;

  Future<void> _hire(BuildContext context, WidgetRef ref) async {
    final message = await askText(
      context,
      title: 'Contratar ${teacher.publicName}',
      label: 'Mensagem para o professor (opcional)',
      hint: 'Ex.: matéria, objetivo, melhores dias',
      confirmLabel: 'Enviar solicitação',
      maxLength: 500,
    );
    if (message == null || !context.mounted) return;
    final user = ref.read(profileProvider).value?.user;
    if (user == null) return;
    final public = await ref.read(studentPublicProfileProvider.future);
    if (!context.mounted) return;
    final sent = await runAction(
      context,
      () => ref
          .read(contractsRepositoryProvider)
          .requestContract(
            studentId: user.uid,
            student: StudentSnapshot(
              name: user.fullName,
              city: user.city,
              state: user.state,
              bio: public.bio,
              interests: public.interests,
              goals: public.goals,
            ),
            teacher: teacher,
            message: message,
          ),
      success:
          'Solicitação enviada. Você será avisado quando o professor responder.',
    );
    if (sent) ref.invalidate(openContractIdProvider(teacher.userId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = ref.watch(openContractIdProvider(teacher.userId));
    return SizedBox(
      width: double.infinity,
      child: open.when(
        loading: () => const FilledButton(
          onPressed: null,
          child: Text('Contratar professor'),
        ),
        error: (_, _) => FilledButton.icon(
          onPressed: () =>
              ref.invalidate(openContractIdProvider(teacher.userId)),
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Tentar novamente'),
        ),
        data: (contractId) => contractId == null
            ? FilledButton.icon(
                key: const ValueKey('contratar'),
                onPressed: () => _hire(context, ref),
                icon: const Icon(Icons.handshake_outlined),
                label: const Text('Contratar professor'),
              )
            : OutlinedButton.icon(
                onPressed: () => openContract(context, contractId),
                icon: const Icon(Icons.assignment_outlined),
                label: const Text(
                  'Ver solicitação ou contratação em andamento',
                ),
              ),
      ),
    );
  }
}

/// Avaliações publicadas (visíveis para alunos; sem identidade do avaliador).
class TeacherReviewsSection extends ConsumerWidget {
  const TeacherReviewsSection({required this.teacher, super.key});
  final TeacherProfile teacher;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final reviews = ref.watch(teacherReviewsProvider(teacher.userId));
    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('Comentários de alunos', style: text.titleLarge),
          ),
          // A média e a quantidade ficam no cabeçalho do perfil, só com dados reais.
          const SizedBox(height: 10),
          reviews.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) =>
                const Text('Não foi possível carregar as avaliações.'),
            data: (list) => list.isEmpty
                ? const Text('Nenhum comentário publicado até agora.')
                : Column(
                    children: [for (final r in list) _ReviewTile(review: r)],
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReviewTile extends ConsumerWidget {
  const _ReviewTile({required this.review});
  final TeacherReview review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            label: 'Nota ${review.rating} de 5',
            excludeSemantics: true,
            child: Text(
              '${'★' * review.rating}${'☆' * (5 - review.rating)}',
              style: text.titleMedium?.copyWith(color: AppColors.accent),
            ),
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(review.comment),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  review.createdAt == null
                      ? ''
                      : 'Aluno · ${formatDate(review.createdAt!)}',
                  style: text.labelSmall?.copyWith(color: AppColors.muted),
                ),
              ),
              TextButton(
                onPressed: () => reportContent(
                  context,
                  ref,
                  target: ReportTarget.teacherReview,
                  targetId: review.contractId,
                ),
                child: const Text('Denunciar'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
