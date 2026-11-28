import 'package:flutter/material.dart';

import '../../../../core/text/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../shared/widgets/teaching_mode_badge.dart';
import '../../../profile/domain/teacher_profile.dart';

/// Resumo público de um professor nos resultados da busca.
class TeacherCard extends StatelessWidget {
  const TeacherCard({
    required this.teacher,
    this.onTap,
    this.action,
    super.key,
  });
  final TeacherProfile teacher;
  final VoidCallback? onTap;

  /// Ação no canto superior (ex.: favoritar). Fica fora do resumo semântico
  /// do cartão para continuar acessível a leitores de tela.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    if (action == null) return _card(context);
    return Stack(
      children: [
        _card(context),
        Positioned(top: 8, right: onTap == null ? 8 : 36, child: action!),
      ],
    );
  }

  Widget _card(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rating = ratingSummary(teacher.ratingAverage, teacher.ratingCount);
    final price = formatCurrency(teacher.hourlyRate);
    return Semantics(
      button: onTap != null,
      label:
          '${teacher.publicName}. ${teacher.subjects.join(', ')}. '
          '${teacher.city}, ${teacher.state}. ${teacher.teachingMode.label}. '
          '$price por hora. $rating.',
      excludeSemantics: true,
      // Fundo e sombra por fora; Material transparente por dentro para o
      // efeito de toque ficar visível sobre o fundo branco.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radius),
          border: Border.all(color: AppColors.border),
          boxShadow: AppTokens.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppTokens.radius),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 25,
                        backgroundColor: AppColors.paleMint,
                        child: Text(
                          teacher.initials,
                          style: TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(teacher.publicName, style: text.titleMedium),
                            Text(
                              '${teacher.city} · ${teacher.state}',
                              style: text.bodySmall?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Espaço para a ação sobreposta não cobrir o nome.
                      if (action != null) const SizedBox(width: 44),
                      if (onTap != null)
                        Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.muted,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TeachingModeBadge(mode: teacher.teachingMode),
                  const SizedBox(height: 12),
                  Text(
                    teacher.subjects.join(' · '),
                    style: text.labelLarge?.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(teacher.education, style: text.bodyMedium),
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(height: 1, color: AppColors.border),
                  ),
                  Wrap(
                    spacing: 20,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            teacher.ratingCount == 0
                                ? Icons.star_outline_rounded
                                : Icons.star_rounded,
                            size: 20,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 4),
                          Flexible(child: Text(rating, style: text.bodySmall)),
                        ],
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: price, style: text.titleMedium),
                            const TextSpan(text: ' / hora'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
