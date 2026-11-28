import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PertoProf',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    home: Builder(
      builder: (context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 64),
                    const SizedBox(height: 24),
                    Text(
                      'Conexão com o PertoProf indisponível',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'A inicialização do Firebase não foi concluída. Verifique a conexão e a configuração do projeto pertoprof e recarregue o aplicativo.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
