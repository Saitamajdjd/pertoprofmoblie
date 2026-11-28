import 'package:flutter/material.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/teaching_mode_badge.dart';
import '../../profile/domain/availability_slot.dart';
import '../../profile/domain/teacher_profile.dart';

/// Perfil público completo de um professor. Exibe apenas campos de
/// `teachers/{id}` (sem e-mail, telefone ou identificadores internos).
/// Reutilizável na pré-visualização do próprio professor (Etapa F).
class TeacherProfileView extends StatelessWidget {
  const TeacherProfileView({
    required this.teacher,
    this.action,
    this.footer,
    super.key,
  });
  final TeacherProfile teacher;

  /// Ação principal exibida logo após o cabeçalho (ex.: Contratar professor).
  final Widget? action;

  /// Conteúdo extra no fim (ex.: avaliações publicadas).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Header(teacher: teacher),
        if (action != null) ...[const SizedBox(height: 16), action!],
        const SizedBox(height: 20),
        _Fact(
          icon: Icons.payments_outlined,
          label: 'Valor da hora-aula',
          value: formatCurrency(teacher.hourlyRate),
        ),
        _Section(
          title: 'Modalidades oferecidas',
          child: _Modes(teacher: teacher),
        ),
        _Section(
          title: 'Matérias',
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final subject in teacher.subjects)
                Chip(
                  label: Text(subject),
                  backgroundColor: AppColors.paleBlue,
                  side: BorderSide.none,
                ),
            ],
          ),
        ),
        _Section(title: 'Sobre', child: Text(teacher.bio)),
        _Section(title: 'Formação acadêmica', child: Text(teacher.education)),
        _Section(title: 'Qualificações', child: Text(teacher.qualifications)),
        _Section(
          title: 'Disponibilidade',
          child: AvailabilityTable(teacher: teacher),
        ),
        ?footer,
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.teacher});
  final TeacherProfile teacher;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppTokens.cardShadow,
      ),
      child: Row(
        children: [
          // Ainda não há fotos no modelo de dados (Firebase Storage: Etapa J).
          ExcludeSemantics(
            child: CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.paleMint,
              child: Text(
                teacher.initials,
                style: TextStyle(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teacher.publicName,
                  style: text.headlineSmall,
                  semanticsLabel: 'Professor ${teacher.publicName}',
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${teacher.city} · ${teacher.state}',
                        style: text.bodyMedium?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TeachingModeBadge(mode: teacher.teachingMode),
                // Nota e quantidade aparecem apenas quando há avaliações reais.
                if (teacher.ratingCount > 0) ...[
                  const SizedBox(height: 6),
                  Semantics(
                    label:
                        'Avaliação média ${formatRating(teacher.ratingAverage)} '
                        'de 5, ${teacher.ratingCount} '
                        '${teacher.ratingCount == 1 ? 'avaliação' : 'avaliações'}',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.star_rounded,
                          size: 20,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            ratingSummary(
                              teacher.ratingAverage,
                              teacher.ratingCount,
                            ),
                            style: text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cada modalidade oferecida em uma linha, com a cor, o ícone e o texto.
class _Modes extends StatelessWidget {
  const _Modes({required this.teacher});
  final TeacherProfile teacher;

  @override
  Widget build(BuildContext context) {
    final mode = teacher.teachingMode;
    final rows = [
      if (mode != TeachingMode.online)
        (
          TeachingMode.inPerson,
          'Aulas presenciais',
          'Em ${teacher.city} · ${teacher.state}',
        ),
      if (mode != TeachingMode.inPerson)
        (
          TeachingMode.online,
          'Aulas online',
          'Para alunos de qualquer cidade, com link de reunião',
        ),
    ];
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (rowMode, title, subtitle) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: teachingModeBackground(rowMode),
                  child: Icon(rowMode.icon, size: 20, color: rowMode.color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: text.titleSmall),
                      Text(
                        subtitle,
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 150),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.paleMint,
          borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.accent),
            const SizedBox(height: 8),
            Text(
              label,
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
            Text(value, style: text.titleMedium),
          ],
        ),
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
    padding: const EdgeInsets.only(top: 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

/// Períodos agrupados por dia da semana; perfis antigos exibem o texto livre.
class AvailabilityTable extends StatelessWidget {
  const AvailabilityTable({required this.teacher, super.key});
  final TeacherProfile teacher;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (teacher.hasLegacyAvailability) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(teacher.availability),
          const SizedBox(height: 4),
          Text(
            'Descrição informada pelo professor.',
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ],
      );
    }
    final byDay = <int, List<AvailabilitySlot>>{};
    for (final slot in [...teacher.availabilitySlots]..sort()) {
      byDay.putIfAbsent(slot.weekday, () => []).add(slot);
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (final (index, entry) in byDay.entries.indexed) ...[
            if (index > 0) Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      AvailabilitySlot.weekdayNames[entry.key]!,
                      style: text.titleSmall,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      entry.value
                          .map((s) => '${s.startLabel} às ${s.endLabel}')
                          .join('\n'),
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
