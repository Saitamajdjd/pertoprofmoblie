import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import 'appearance.dart';

/// Escolha de tema (automático, claro, escuro) e paleta para daltonismo.
class AppearanceCard extends ConsumerWidget {
  const AppearanceCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appearanceProvider);
    final controller = ref.read(appearanceProvider.notifier);
    final text = Theme.of(context).textTheme;
    // Material (e não Container colorido): o interruptor mostra o toque.
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radius),
          side: BorderSide(color: AppColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aparência', style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Vale para este aparelho.',
                style: text.bodySmall?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (mode, label, icon) in const [
                    (
                      ThemeMode.system,
                      'Automático',
                      Icons.brightness_auto_outlined,
                    ),
                    (ThemeMode.light, 'Claro', Icons.light_mode_outlined),
                    (ThemeMode.dark, 'Escuro', Icons.dark_mode_outlined),
                  ])
                    ChoiceChip(
                      key: ValueKey('tema-${mode.name}'),
                      avatar: Icon(icon, size: 18),
                      label: Text(label),
                      selected: settings.themeMode == mode,
                      onSelected: (_) => controller.setThemeMode(mode),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                key: const ValueKey('daltonismo'),
                contentPadding: EdgeInsets.zero,
                value: settings.colorBlind,
                onChanged: controller.setColorBlind,
                title: const Text('Cores para daltonismo'),
                subtitle: const Text(
                  'Troca verde e vermelho por azul e laranja, mais fáceis de distinguir. '
                  'Situações também são indicadas por texto e ícones.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
