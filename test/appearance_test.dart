import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/theme/app_colors.dart';
import 'package:perto_prof/core/theme/app_palette.dart';
import 'package:perto_prof/features/settings/appearance.dart';
import 'support/fakes.dart';
import 'support/interactions.dart';

double _linear(double v) =>
    v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
List<double> _rgb(Color c) => [c.r, c.g, c.b].map(_linear).toList();
double _luminance(Color c) {
  final [r, g, b] = _rgb(c);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

/// Razão de contraste WCAG 2.x.
double contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Simulação de protanopia/deuteranopia (Viénot, Brettel & Mollon, 1999).
const _protanopia = [
  [0.11238, 0.88762, 0.0],
  [0.11238, 0.88762, 0.0],
  [0.00401, -0.00401, 1.0],
];
const _deuteranopia = [
  [0.29275, 0.70725, 0.0],
  [0.29275, 0.70725, 0.0],
  [-0.02234, 0.02234, 1.0],
];
double separation(Color a, Color b, List<List<double>> m) {
  List<double> sim(Color c) {
    final v = _rgb(c);
    return [for (final row in m) row[0] * v[0] + row[1] * v[1] + row[2] * v[2]];
  }

  final x = sim(a), y = sim(b);
  return math.sqrt(
    [
      for (var i = 0; i < 3; i++) math.pow(x[i] - y[i], 2),
    ].reduce((s, v) => s + v),
  );
}

class MemoryAppearanceStorage implements AppearanceStorage {
  AppearanceSettings saved = const AppearanceSettings();
  int saves = 0;
  @override
  Future<AppearanceSettings> load() async => saved;
  @override
  Future<void> save(AppearanceSettings settings) async {
    saved = settings;
    saves++;
  }
}

void main() {
  group('paletas', () {
    for (final p in AppPalette.all) {
      test('${p.id}: textos com contraste mínimo de 4,5:1 (WCAG AA)', () {
        final pairs = {
          'texto/fundo': (p.ink, p.background),
          'texto/superfície': (p.ink, p.surface),
          'secundário/superfície': (p.muted, p.surface),
          'secundário/fundo': (p.muted, p.background),
          'principal/superfície': (p.primary, p.surface),
          'botão': (p.onPrimary, p.primary),
          'link/superfície': (p.secondary, p.surface),
          'destaque/superfície': (p.accent, p.surface),
          'destaque/menta': (p.accent, p.paleMint),
          'erro/fundo de erro': (p.danger, p.dangerSurface),
          'texto/pendente': (p.ink, p.warm),
          'texto/azul claro': (p.ink, p.paleBlue),
          'aula agendada': (p.secondary, p.paleBlue),
          'aula concluída': (p.muted, p.background),
          // Etiquetas de modalidade: cor sobre o próprio fundo claro (14%).
          for (final (name, color) in [
            ('presencial', p.modeInPerson),
            ('online', p.modeOnline),
            ('presencial e online', p.modeBoth),
          ]) ...{
            'modalidade $name/superfície': (color, p.surface),
            'modalidade $name/etiqueta': (
              color,
              Color.alphaBlend(color.withValues(alpha: 0.14), p.surface),
            ),
          },
        };
        for (final entry in pairs.entries) {
          expect(
            contrast(entry.value.$1, entry.value.$2),
            greaterThanOrEqualTo(4.5),
            reason: '${p.id} ${entry.key}',
          );
        }
      });
    }

    test('daltonismo: positivo e negativo bem mais distinguíveis', () {
      for (final (normal, cb) in [
        (AppPalette.light, AppPalette.lightColorBlind),
        (AppPalette.dark, AppPalette.darkColorBlind),
      ]) {
        for (final matrix in [_protanopia, _deuteranopia]) {
          final before = separation(normal.accent, normal.danger, matrix);
          final after = separation(cb.accent, cb.danger, matrix);
          expect(after, greaterThan(before * 1.5), reason: cb.id);
          expect(after, greaterThan(0.35), reason: cb.id);
        }
      }
    });

    test('paleta escolhida conforme tema e daltonismo', () {
      expect(AppPalette.of(isDark: false, colorBlind: false), AppPalette.light);
      expect(AppPalette.of(isDark: true, colorBlind: false), AppPalette.dark);
      expect(
        AppPalette.of(isDark: false, colorBlind: true),
        AppPalette.lightColorBlind,
      );
      expect(
        AppPalette.of(isDark: true, colorBlind: true),
        AppPalette.darkColorBlind,
      );
    });
  });

  test('preferências são salvas no aparelho', () {
    final storage = MemoryAppearanceStorage();
    final container = ProviderContainer(
      overrides: [appearanceStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);
    final controller = container.read(appearanceProvider.notifier);
    controller.setThemeMode(ThemeMode.dark);
    controller.setColorBlind(true);
    controller.setColorBlind(true); // sem mudança, não salva de novo
    expect(
      container.read(appearanceProvider),
      const AppearanceSettings(themeMode: ThemeMode.dark, colorBlind: true),
    );
    expect(storage.saved, container.read(appearanceProvider));
    expect(storage.saves, 2);
  });

  testWidgets('modo noturno e daltonismo mudam o app sem perder a tela', (
    tester,
  ) async {
    final storage = MemoryAppearanceStorage();
    final session = await studentSession();
    await tester.pumpWidget(
      testApp(
        auth: session.auth,
        profiles: session.profiles,
        search: session.search,
        directory: session.directory,
        extra: [appearanceStorageProvider.overrideWithValue(storage)],
      ),
    );
    await tester.pumpAndSettle();
    expect(AppColors.palette, AppPalette.light);
    await tapVisible(tester, find.text('Perfil').last);
    await tapVisible(tester, find.byKey(const ValueKey('tema-dark')));
    expect(AppColors.palette, AppPalette.dark);
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(
      Theme.of(tester.element(find.byWidget(scaffold))).scaffoldBackgroundColor,
      AppPalette.dark.background,
    );
    // Continua na aba Perfil (navegação preservada).
    expect(find.text('Seu perfil'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('daltonismo')));
    expect(AppColors.palette, AppPalette.darkColorBlind);
    await tapVisible(tester, find.byKey(const ValueKey('tema-light')));
    expect(AppColors.palette, AppPalette.lightColorBlind);
    expect(storage.saved.colorBlind, isTrue);
    expect(storage.saved.themeMode, ThemeMode.light);
    expect(tester.takeException(), isNull);
  });

  testWidgets('modo automático segue o tema escuro do sistema', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    expect(AppColors.palette, AppPalette.dark);
    expect(find.text('Encontrar meu professor'), findsOneWidget);
  });
}
