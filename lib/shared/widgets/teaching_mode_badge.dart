import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../features/profile/domain/teacher_profile.dart';

/// Cor, ícone e texto de cada modalidade. A cor nunca aparece sozinha.
extension TeachingModeStyle on TeachingMode {
  Color get color => switch (this) {
    TeachingMode.inPerson => AppColors.modeInPerson,
    TeachingMode.online => AppColors.modeOnline,
    TeachingMode.both => AppColors.modeBoth,
  };

  IconData get icon => switch (this) {
    TeachingMode.inPerson => Icons.groups_rounded,
    TeachingMode.online => Icons.laptop_rounded,
    TeachingMode.both => Icons.devices_other_rounded,
  };
}

/// Fundo da etiqueta: a cor da modalidade bem clara sobre a superfície.
Color teachingModeBackground(TeachingMode mode) =>
    Color.alphaBlend(mode.color.withValues(alpha: 0.14), AppColors.surface);

/// Etiqueta de modalidade: verde (presencial), azul (online) e roxo (ambas).
class TeachingModeBadge extends StatelessWidget {
  const TeachingModeBadge({required this.mode, this.label, super.key});
  final TeachingMode mode;

  /// Texto alternativo (padrão: o nome da modalidade).
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = mode.color;
    return Container(
      key: ValueKey('modalidade-${mode.name}'),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: teachingModeBackground(mode),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(mode.icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label ?? mode.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
