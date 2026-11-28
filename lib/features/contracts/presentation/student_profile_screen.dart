import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/page_body.dart';
import '../../reviews/domain/reviews.dart';
import '../../reviews/presentation/review_sheets.dart';
import '../application/contracts_providers.dart';
import '../domain/contract.dart';

/// Perfil do aluno para o professor da solicitação/contratação. Mostra apenas
/// o que o aluno compartilhou ao solicitar (sem e-mail, telefone ou ids) e as
/// avaliações privadas feitas por outros professores (o aluno não as vê).
class StudentProfileScreen extends ConsumerWidget {
  const StudentProfileScreen({required this.contract, super.key});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = contract.student;
    final text = Theme.of(context).textTheme;
    final evaluations = ref.watch(
      studentEvaluationsProvider(contract.studentId),
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Aluno'),
        toolbarHeight: AppTokens.toolbarHeight(context),
      ),
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppColors.paleBlue,
                  child: Text(
                    s.name
                        .trim()
                        .split(RegExp(r'\s+'))
                        .take(2)
                        .map((w) => w[0])
                        .join()
                        .toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: text.headlineSmall),
                      Text(
                        '${s.city} · ${s.state}',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _Section(
              title: 'Apresentação',
              child: Text(
                s.bio.isEmpty
                    ? 'O aluno não escreveu uma apresentação.'
                    : s.bio,
              ),
            ),
            _Section(
              title: 'Matérias de interesse',
              child: s.interests.isEmpty
                  ? const Text('Não informadas.')
                  : Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final i in s.interests) Chip(label: Text(i)),
                      ],
                    ),
            ),
            _Section(
              title: 'Objetivos de aprendizagem',
              child: Text(s.goals.isEmpty ? 'Não informados.' : s.goals),
            ),
            _Section(
              title: 'Avaliações de professores',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Visíveis apenas para professores. O aluno não tem acesso.',
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 8),
                  evaluations.when(
                    loading: () => const LinearProgressIndicator(),
                    error: (error, _) => LoadErrorView(
                      error: error,
                      compact: true,
                      onRetry: () => ref.invalidate(
                        studentEvaluationsProvider(contract.studentId),
                      ),
                    ),
                    data: (list) => list.isEmpty
                        ? const Text('Este aluno ainda não recebeu avaliações.')
                        : CardList(
                            children: [
                              for (final e in list)
                                _EvaluationTile(evaluation: e),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EvaluationTile extends ConsumerWidget {
  const _EvaluationTile({required this.evaluation});
  final StudentEvaluation evaluation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final e = evaluation;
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
          Text(
            '${'★' * e.rating}${'☆' * (5 - e.rating)}  por ${e.teacherName}',
            style: text.titleSmall,
          ),
          Text(
            'Pontualidade ${e.punctuality}/5 · Comunicação ${e.communication}/5 · '
            'Comprometimento ${e.commitment}/5',
            style: text.bodySmall,
          ),
          if (e.comment.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(e.comment),
          ],
          Row(
            children: [
              if (e.createdAt != null)
                Expanded(
                  child: Text(
                    formatDate(e.createdAt!),
                    style: text.labelSmall?.copyWith(color: AppColors.muted),
                  ),
                )
              else
                const Spacer(),
              TextButton(
                onPressed: () => reportContent(
                  context,
                  ref,
                  target: ReportTarget.studentEvaluation,
                  targetId: e.contractId,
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

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}
