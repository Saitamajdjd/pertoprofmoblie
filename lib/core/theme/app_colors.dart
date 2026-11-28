import 'package:flutter/material.dart';

import 'app_palette.dart';

abstract final class AppColors {
  static AppPalette _palette = AppPalette.light;

  static AppPalette get palette => _palette;
  static void use(AppPalette palette) => _palette = palette;

  static Color get primary => _palette.primary;
  static Color get onPrimary => _palette.onPrimary;
  static Color get secondary => _palette.secondary;
  static Color get accent => _palette.accent;
  static Color get background => _palette.background;
  static Color get surface => _palette.surface;
  static Color get ink => _palette.ink;
  static Color get muted => _palette.muted;
  static Color get border => _palette.border;
  static Color get paleBlue => _palette.paleBlue;
  static Color get paleMint => _palette.paleMint;
  static Color get warm => _palette.warm;
  static Color get danger => _palette.danger;
  static Color get dangerSurface => _palette.dangerSurface;
  static Color get favorite => _palette.favorite;
  static Color get shadow => _palette.shadow;
  static Color get modeInPerson => _palette.modeInPerson;
  static Color get modeOnline => _palette.modeOnline;
  static Color get modeBoth => _palette.modeBoth;
}
