import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/logging/app_logger.dart';
import 'core/services/firebase_bootstrap.dart';
import 'core/services/startup_error_app.dart';
import 'features/settings/appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.installGlobalHandlers();
  try {
    await FirebaseBootstrap.initialize();
    // Lido antes de abrir para não piscar o tema errado.
    final storage = SharedPreferencesAppearanceStorage();
    final appearance = await storage.load();
    runApp(
      ProviderScope(
        overrides: [
          appearanceStorageProvider.overrideWithValue(storage),
          initialAppearanceProvider.overrideWithValue(appearance),
        ],
        child: const PertoProfApp(),
      ),
    );
  } catch (error) {
    AppLogger.error('startup', error);
    runApp(const StartupErrorApp());
  }
}
