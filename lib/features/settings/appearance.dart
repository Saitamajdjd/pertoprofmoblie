import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_palette.dart';

/// Preferências visuais do usuário neste aparelho.
@immutable
class AppearanceSettings {
  const AppearanceSettings({
    this.themeMode = ThemeMode.system,
    this.colorBlind = false,
  });

  /// Automático (segue o sistema), claro ou escuro.
  final ThemeMode themeMode;

  /// Paleta que não depende de verde × vermelho.
  final bool colorBlind;

  AppearanceSettings copyWith({ThemeMode? themeMode, bool? colorBlind}) =>
      AppearanceSettings(
        themeMode: themeMode ?? this.themeMode,
        colorBlind: colorBlind ?? this.colorBlind,
      );

  @override
  bool operator ==(Object other) =>
      other is AppearanceSettings &&
      other.themeMode == themeMode &&
      other.colorBlind == colorBlind;

  @override
  int get hashCode => Object.hash(themeMode, colorBlind);
}

/// Guarda as preferências no aparelho (não vão para o Firestore).
abstract interface class AppearanceStorage {
  Future<AppearanceSettings> load();
  Future<void> save(AppearanceSettings settings);
}

class SharedPreferencesAppearanceStorage implements AppearanceStorage {
  static const _themeKey = 'appearance.themeMode';
  static const _colorBlindKey = 'appearance.colorBlind';

  @override
  Future<AppearanceSettings> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final mode = ThemeMode.values.asNameMap()[prefs.getString(_themeKey)];
      return AppearanceSettings(
        themeMode: mode ?? ThemeMode.system,
        colorBlind: prefs.getBool(_colorBlindKey) ?? false,
      );
    } on Object {
      // Sem armazenamento disponível: usa o padrão sem interromper o app.
      return const AppearanceSettings();
    }
  }

  @override
  Future<void> save(AppearanceSettings settings) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_themeKey, settings.themeMode.name);
      await prefs.setBool(_colorBlindKey, settings.colorBlind);
    } on Object {
      // A preferência vale nesta sessão mesmo se não puder ser salva.
    }
  }
}

final appearanceStorageProvider = Provider<AppearanceStorage>(
  (ref) => SharedPreferencesAppearanceStorage(),
);

/// Preferências lidas antes de abrir o app (evita piscar o tema errado).
final initialAppearanceProvider = Provider<AppearanceSettings>(
  (ref) => const AppearanceSettings(),
);

final appearanceProvider =
    NotifierProvider<AppearanceController, AppearanceSettings>(
      AppearanceController.new,
    );

class AppearanceController extends Notifier<AppearanceSettings> {
  @override
  AppearanceSettings build() => ref.read(initialAppearanceProvider);

  void _update(AppearanceSettings settings) {
    if (settings == state) return;
    state = settings;
    ref.read(appearanceStorageProvider).save(settings);
  }

  void setThemeMode(ThemeMode mode) => _update(state.copyWith(themeMode: mode));
  void setColorBlind(bool value) => _update(state.copyWith(colorBlind: value));
}

/// Aplica a paleta correspondente ao tema efetivo (claro/escuro do sistema ou
/// escolhido) e redesenha toda a interface quando ela muda, sem perder a
/// navegação nem o que está na tela.
class AppearanceScope extends StatefulWidget {
  const AppearanceScope({
    required this.colorBlind,
    required this.child,
    super.key,
  });
  final bool colorBlind;
  final Widget child;

  @override
  State<AppearanceScope> createState() => _AppearanceScopeState();
}

class _AppearanceScopeState extends State<AppearanceScope> {
  AppPalette? _applied;

  void _rebuildAll() {
    void mark(Element element) {
      element.markNeedsBuild();
      element.visitChildren(mark);
    }

    if (mounted) (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(
      isDark: Theme.of(context).brightness == Brightness.dark,
      colorBlind: widget.colorBlind,
    );
    if (palette != _applied) {
      final firstApply = _applied == null;
      _applied = palette;
      AppColors.use(palette);
      // Telas já montadas leem as cores ao reconstruir.
      if (!firstApply) {
        SchedulerBinding.instance.addPostFrameCallback((_) => _rebuildAll());
      }
    }
    return widget.child;
  }
}
