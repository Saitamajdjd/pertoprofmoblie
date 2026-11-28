import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/navigation/app_routes.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/appearance.dart';
import 'l10n/l10n.dart';
import 'features/onboarding/presentation/onboarding_screen.dart';
import 'features/profile/domain/user_role.dart';
import 'features/profile/presentation/profile_form_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/presentation/reset_password_screen.dart';
import 'features/auth/presentation/session_gate.dart';
import 'features/profile/presentation/role_selection_screen.dart';

class PertoProfApp extends ConsumerWidget {
  const PertoProfApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    return MaterialApp(
      title: AppConstants.name,
      debugShowCheckedModeBanner: false,
      themeMode: appearance.themeMode,
      theme: AppTheme.build(
        AppPalette.of(isDark: false, colorBlind: appearance.colorBlind),
      ),
      darkTheme: AppTheme.build(
        AppPalette.of(isDark: true, colorBlind: appearance.colorBlind),
      ),
      builder: (context, child) =>
          AppearanceScope(colorBlind: appearance.colorBlind, child: child!),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      initialRoute: AppRoutes.onboarding,
      onGenerateRoute: (settings) {
        final role = settings.arguments is UserRole
            ? settings.arguments! as UserRole
            : null;
        final screen = switch (settings.name) {
          AppRoutes.roleSelection => RoleSelectionScreen(initialRole: role),
          AppRoutes.registration => ProfileFormScreen(role: role),
          AppRoutes.login => const LoginScreen(),
          AppRoutes.resetPassword => const ResetPasswordScreen(),
          AppRoutes.home || AppRoutes.account => const LoginScreen(),
          _ => const OnboardingScreen(),
        };
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => SessionGate(
            signedOut: screen,
            showProfile: settings.name == AppRoutes.account,
          ),
        );
      },
    );
  }
}
