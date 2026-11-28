import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/async_action.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/contract.dart';
import '../domain/content_moderation.dart';
import '../domain/reviews.dart';

/// Seletor de 1 a 5 estrelas acessível.
class StarRating extends StatelessWidget {
  const StarRating({
    required this.value,
    required this.onChanged,
    required this.label,
    super.key,
  });
  final int value;
  final ValueChanged<int> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.labelLarge),
      Wrap(
        children: [
          for (var star = 1; star <= 5; star++)
            IconButton(
              key: ValueKey('$label-$star'),
              tooltip: '$label: $star de 5',
              onPressed: () => onChanged(star),
              icon: Icon(
                star <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                color: AppColors.accent,
              ),
            ),
        ],
      ),
    ],
  );
}

Future<bool> showReviewTeacherSheet(
  BuildContext context,
  Contract contract,
) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ReviewSheet(contract: contract, teacherReview: true),
    ) ??
    false;

Future<bool> showEvaluateStudentSheet(
  BuildContext context,
  Contract contract,
) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _ReviewSheet(contract: contract, teacherReview: false),
    ) ??
    false;

class _ReviewSheet extends ConsumerStatefulWidget {
  const _ReviewSheet({required this.contract, required this.teacherReview});
  final Contract contract;

  /// `true`: aluno avalia professor; `false`: professor avalia aluno (privada).
  final bool teacherReview;

  @override
  ConsumerState<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends ConsumerState<_ReviewSheet> {
  final _comment = TextEditingController();
  int _rating = 0, _punctuality = 0, _communication = 0, _commitment = 0;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final complete = widget.teacherReview
        ? _rating > 0
        : [
            _rating,
            _punctuality,
            _communication,
            _commitment,
          ].every((v) => v > 0);
    final problem = !complete
        ? 'Escolha as notas antes de enviar.'
        : validateComment(_comment.text);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final repo = ref.read(reviewsRepositoryProvider);
    final uid = ref.read(currentUidProvider);
    final ok = await runAction(
      context,
      () => widget.teacherReview
          ? repo.reviewTeacher(widget.contract, uid, _rating, _comment.text)
          : repo.evaluateStudent(
              widget.contract,
              uid,
              StudentScores(
                rating: _rating,
                punctuality: _punctuality,
                communication: _communication,
                commitment: _commitment,
              ),
              _comment.text,
            ),
      success: 'Avaliação enviada. Obrigado!',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final name = widget.teacherReview
        ? widget.contract.teacher.publicName
        : widget.contract.student.name;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.teacherReview ? 'Avaliar $name' : 'Avaliar o aluno $name',
            style: text.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            widget.teacherReview
                ? 'Sua nota e seu comentário ficam visíveis para outros alunos, sem o seu nome. '
                      'O professor vê apenas a média e a quantidade de avaliações.'
                : 'Esta avaliação é privada: visível apenas para professores. '
                      'O aluno não tem acesso a ela.',
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          StarRating(
            label: widget.teacherReview ? 'Nota geral' : 'Experiência geral',
            value: _rating,
            onChanged: (v) => setState(() => _rating = v),
          ),
          if (!widget.teacherReview) ...[
            StarRating(
              label: 'Pontualidade',
              value: _punctuality,
              onChanged: (v) => setState(() => _punctuality = v),
            ),
            StarRating(
              label: 'Comunicação',
              value: _communication,
              onChanged: (v) => setState(() => _communication = v),
            ),
            StarRating(
              label: 'Comprometimento',
              value: _commitment,
              onChanged: (v) => setState(() => _commitment = v),
            ),
          ],
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('avaliacao-comentario'),
            controller: _comment,
            maxLength: 1000,
            maxLines: 4,
            minLines: 2,
            decoration: const InputDecoration(
              labelText: 'Comentário (opcional)',
              helperText:
                  'Seja respeitoso. Não inclua contatos ou dados pessoais.',
              helperMaxLines: 3,
            ),
          ),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              child: const Text('Enviar avaliação'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Denúncia de conteúdo inadequado (moderação pelo console do Firebase).
Future<void> reportContent(
  BuildContext context,
  WidgetRef ref, {
  required ReportTarget target,
  required String targetId,
}) async {
  final reason = await askText(
    context,
    title: 'Denunciar conteúdo',
    label: 'Motivo',
    hint: 'Ex.: ofensivo, discriminatório, expõe dados pessoais',
    confirmLabel: 'Enviar denúncia',
    minLength: 3,
    maxLength: 500,
  );
  if (reason == null || !context.mounted) return;
  await runAction(
    context,
    () => ref
        .read(reviewsRepositoryProvider)
        .report(
          reporterId: ref.read(currentUidProvider),
          target: target,
          targetId: targetId,
          reason: reason,
        ),
    success: 'Denúncia enviada para análise da moderação.',
  );
}
