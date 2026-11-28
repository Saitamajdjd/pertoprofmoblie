import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

abstract final class FirebaseBootstrap {
  static late FirebaseApp app;
  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: app);
  static FirebaseFirestore get firestore =>
      FirebaseFirestore.instanceFor(app: app);

  static Future<void> initialize() async {
    const useEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');
    if (useEmulators) {
      app = await Firebase.initializeApp(demoProjectId: 'demo-pertoprof');
      const host = String.fromEnvironment(
        'FIREBASE_EMULATOR_HOST',
        defaultValue: '127.0.0.1',
      );
      await auth.useAuthEmulator(host, 9099);
      firestore.useFirestoreEmulator(host, 8085);
    } else {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options.projectId != 'pertoprof') {
        throw StateError(
          'Configuração pendente: os arquivos Firebase precisam apontar para o projeto pertoprof.',
        );
      }
      app = await Firebase.initializeApp(options: options);
    }
    // Não mantém perfis privados em cache após sair.
    firestore.settings = const Settings(persistenceEnabled: false);
    if (kIsWeb) await auth.setPersistence(Persistence.LOCAL);
    await auth.setLanguageCode('pt-BR');
  }
}
