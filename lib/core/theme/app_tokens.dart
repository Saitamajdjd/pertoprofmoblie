import 'package:flutter/material.dart';

import 'app_colors.dart';

abstract final class AppSpacing {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 12.0;
  static const l = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
}

abstract final class AppTokens {
  static const radius = 20.0;
  static const smallRadius = 14.0;
  static const pagePadding = AppSpacing.xl;
  static const contentWidth = 640.0;

  /// Altura mínima comum para alinhar botões lado a lado.
  static const buttonHeight = 48.0;
  static const motion = Duration(milliseconds: 180);
  static double toolbarHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(22) + 24).clamp(
        kToolbarHeight,
        double.infinity,
      );
  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: AppColors.shadow,
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
  ];

  static Duration animationDuration(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : motion;
}
