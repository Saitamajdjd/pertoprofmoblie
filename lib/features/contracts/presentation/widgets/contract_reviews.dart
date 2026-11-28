import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/async_value_view.dart';
import '../../../reviews/domain/reviews.dart';
import '../../../reviews/presentation/review_sheets.dart';
import '../../application/contracts_providers.dart';
import '../../domain/contract.dart';

/// Avaliação do professor pelo aluno (liberada na contratação concluída).
class ReviewTeacherAction extends ConsumerWidget {
  const ReviewTeacherAction({required this.contract, super.key});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = ownTeacherReviewProvider(contract.id);
    return AsyncValueView<TeacherReview?>(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      loadingLabel: l10n.loading,
      data: (existing) => existing != null
          ? _Done(
              title: l10n.yourReviewOf(contract.teacher.publicName),
              body:
                  '${'★' * existing.rating}${'☆' * (5 - existing.rating)}'
                  '${existing.comment.isEmpty ? '' : '\n“${existing.comment}”'}',
            )
          : FilledButton.icon(
              onPressed: () async {
                final sent = await showReviewTeacherSheet(context, contract);
                if (sent) ref.invalidate(provider);
              },
              icon: const Icon(Icons.star_outline_rounded),
              label: Text(l10n.reviewTeacher),
            ),
    );
  }
}

/// Avaliação privada do aluno pelo professor (visível só para professores).
class EvaluateStudentAction extends ConsumerWidget {
  const EvaluateStudentAction({required this.contract, super.key});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = ownStudentEvaluationProvider(contract.id);
    return AsyncValueView<StudentEvaluation?>(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      loadingLabel: l10n.loading,
      data: (existing) => existing != null
          ? _Done(
              title: l10n.studentEvaluationDone,
              body: l10n.studentEvaluationDoneBody,
            )
          : FilledButton.icon(
              onPressed: () async {
                final sent = await showEvaluateStudentSheet(context, contract);
                if (sent) ref.invalidate(provider);
              },
              icon: const Icon(Icons.rate_review_outlined),
              label: Text(l10n.evaluateStudent),
            ),
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({required this.title, required this.body});
  final String title, body;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.l),
    decoration: BoxDecoration(
      color: AppColors.paleMint,
      borderRadius: BorderRadius.circular(AppTokens.smallRadius),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.xs),
        Text(body),
      ],
    ),
  );
}
