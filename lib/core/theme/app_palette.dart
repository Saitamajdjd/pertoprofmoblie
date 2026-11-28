import 'package:flutter/material.dart';

/// Paletas do app; as versões para daltonismo evitam depender de verde e vermelho (Okabe–Ito).
@immutable
class AppPalette {
  const AppPalette({
    required this.id,
    required this.brightness,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.accent,
    required this.background,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.border,
    required this.paleBlue,
    required this.paleMint,
    required this.warm,
    required this.danger,
    required this.dangerSurface,
    required this.favorite,
    required this.shadow,
    required this.modeInPerson,
    required this.modeOnline,
    required this.modeBoth,
  });

  final String id;
  final Brightness brightness;
  final Color primary, onPrimary, secondary, accent;
  final Color background, surface, ink, muted, border;
  final Color paleBlue, paleMint, warm;
  final Color danger, dangerSurface, favorite, shadow;
  final Color modeInPerson, modeOnline, modeBoth;

  bool get isDark => brightness == Brightness.dark;

  static const light = AppPalette(
    id: 'light',
    brightness: Brightness.light,
    primary: Color(0xFF163C63),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF2563A5),
    // Mais escuro que 0xFF087B70 para atingir contraste 4,5:1 no fundo menta.
    accent: Color(0xFF07766B),
    background: Color(0xFFF6F8FC),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF142D46),
    muted: Color(0xFF536579),
    border: Color(0xFFDBE3ED),
    paleBlue: Color(0xFFEAF1FB),
    paleMint: Color(0xFFE3F3EE),
    warm: Color(0xFFFFF1D9),
    danger: Color(0xFF8A2C2C),
    dangerSurface: Color(0xFFF3E8E8),
    favorite: Color(0xFFC2185B),
    shadow: Color(0x09142D46),
    modeInPerson: Color(0xFF1E6B34),
    modeOnline: Color(0xFF1D5FB4),
    modeBoth: Color(0xFF6E3FA3),
  );

  static const dark = AppPalette(
    id: 'dark',
    brightness: Brightness.dark,
    primary: Color(0xFF9CC7F2),
    onPrimary: Color(0xFF0B2238),
    secondary: Color(0xFF8AB8EE),
    accent: Color(0xFF5ED3BD),
    background: Color(0xFF0E151D),
    surface: Color(0xFF17212C),
    ink: Color(0xFFE7EEF6),
    muted: Color(0xFFA5B5C6),
    border: Color(0xFF2C3A4A),
    paleBlue: Color(0xFF1D3046),
    paleMint: Color(0xFF15362F),
    warm: Color(0xFF3B3018),
    danger: Color(0xFFFF9A8F),
    dangerSurface: Color(0xFF3D1F1F),
    favorite: Color(0xFFF48FB1),
    shadow: Color(0x33000000),
    modeInPerson: Color(0xFF7FD691),
    modeOnline: Color(0xFF8CB9F6),
    modeBoth: Color(0xFFCDA8F5),
  );

  static const lightColorBlind = AppPalette(
    id: 'light-cb',
    brightness: Brightness.light,
    primary: Color(0xFF163C63),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF5B3A9E),
    accent: Color(0xFF0B5FA5),
    background: Color(0xFFF6F8FC),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF142D46),
    muted: Color(0xFF536579),
    border: Color(0xFFDBE3ED),
    paleBlue: Color(0xFFEDEFF7),
    paleMint: Color(0xFFE1EEFA),
    warm: Color(0xFFFFF1D9),
    danger: Color(0xFFA34100),
    dangerSurface: Color(0xFFFBE8DA),
    favorite: Color(0xFFA34100),
    shadow: Color(0x09142D46),
    modeInPerson: Color(0xFF00684F),
    modeOnline: Color(0xFF0B5A99),
    modeBoth: Color(0xFF9A3F7A),
  );

  static const darkColorBlind = AppPalette(
    id: 'dark-cb',
    brightness: Brightness.dark,
    primary: Color(0xFF9CC7F2),
    onPrimary: Color(0xFF0B2238),
    secondary: Color(0xFFC3A6F0),
    accent: Color(0xFF7CC0F5),
    background: Color(0xFF0E151D),
    surface: Color(0xFF17212C),
    ink: Color(0xFFE7EEF6),
    muted: Color(0xFFA5B5C6),
    border: Color(0xFF2C3A4A),
    paleBlue: Color(0xFF232A45),
    paleMint: Color(0xFF16304A),
    warm: Color(0xFF3B3018),
    danger: Color(0xFFF5B060),
    dangerSurface: Color(0xFF3D2C14),
    favorite: Color(0xFFF5B060),
    shadow: Color(0x33000000),
    modeInPerson: Color(0xFF4FD1A8),
    modeOnline: Color(0xFF7CC0F5),
    modeBoth: Color(0xFFE49AC6),
  );

  static AppPalette of({required bool isDark, required bool colorBlind}) =>
      switch ((isDark, colorBlind)) {
        (false, false) => AppPalette.light,
        (true, false) => AppPalette.dark,
        (false, true) => AppPalette.lightColorBlind,
        (true, true) => AppPalette.darkColorBlind,
      };

  static const all = [light, dark, lightColorBlind, darkColorBlind];
}
