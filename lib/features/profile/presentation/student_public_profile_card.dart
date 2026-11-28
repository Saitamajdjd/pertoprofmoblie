import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/validation/form_validators.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../contracts/application/contracts_providers.dart';
import '../data/student_profile_repository.dart';

/// O aluno controla o que é compartilhado com professores: apresentação,
/// matérias de interesse e objetivos. Esses dados (com nome, cidade e estado)
/// só são enviados ao professor quando o aluno solicita uma contratação.
class StudentPublicProfileCard extends ConsumerWidget {
  const StudentPublicProfileCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(studentPublicProfileProvider);
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Apresentação para professores', style: text.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Compartilhada junto com seu nome, cidade e estado apenas com os professores '
            'para quem você enviar uma solicitação. Seu e-mail nunca é compartilhado.',
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          profile.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => LoadErrorView(
              error: error,
              compact: true,
              retrying: profile.isLoading,
              onRetry: () => ref.invalidate(studentPublicProfileProvider),
            ),
            data: (p) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.isEmpty)
                  const Text('Você ainda não escreveu sua apresentação.')
                else ...[
                  if (p.bio.isNotEmpty) Text(p.bio),
                  if (p.interests.isNotEmpty)
                    Text('Interesses: ${p.interests.join(', ')}'),
                  if (p.goals.isNotEmpty) Text('Objetivos: ${p.goals}'),
                ],
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    final saved = await showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      showDragHandle: true,
                      builder: (_) => _Editor(initial: p),
                    );
                    if (saved == true) {
                      ref.invalidate(studentPublicProfileProvider);
                    }
                  },
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text('Editar apresentação'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor({required this.initial});
  final StudentPublicProfile initial;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  late final _bio = TextEditingController(text: widget.initial.bio);
  late final _interests = TextEditingController(
    text: widget.initial.interests.join(', '),
  );
  late final _goals = TextEditingController(text: widget.initial.goals);

  @override
  void dispose() {
    _bio.dispose();
    _interests.dispose();
    _goals.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final profile = StudentPublicProfile(
      bio: _bio.text.trim(),
      interests: _interests.text.trim().isEmpty
          ? const []
          : FormValidators.parseSubjects(_interests.text),
      goals: _goals.text.trim(),
    );
    final ok = await runAction(
      context,
      () => ref
          .read(studentProfileRepositoryProvider)
          .save(ref.read(currentUidProvider), profile),
      success: 'Apresentação salva.',
    );
    if (ok && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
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
          'Apresentação para professores',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('aluno-bio'),
          controller: _bio,
          maxLength: 500,
          maxLines: 4,
          minLines: 2,
          decoration: const InputDecoration(labelText: 'Sobre você'),
        ),
        TextField(
          key: const ValueKey('aluno-interesses'),
          controller: _interests,
          decoration: const InputDecoration(
            labelText: 'Matérias de interesse (separadas por vírgula)',
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('aluno-objetivos'),
          controller: _goals,
          maxLength: 500,
          maxLines: 3,
          minLines: 1,
          decoration: const InputDecoration(
            labelText: 'Objetivos de aprendizagem',
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: FilledButton(onPressed: _save, child: const Text('Salvar')),
        ),
      ],
    ),
  );
}
