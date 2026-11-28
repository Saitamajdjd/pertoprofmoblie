import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/widgets/page_body.dart';
import '../application/auth_providers.dart';
import 'widgets/auth_feedback.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({required this.email, super.key});
  final String email;
  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  DateTime? _lastSent;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Confirme seu e-mail')),
    body: PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.mark_email_unread_outlined, size: 64),
          const SizedBox(height: 24),
          Text(
            'Falta só uma confirmação',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(
            'Abra o link de verificação enviado para ${widget.email}. Depois, volte aqui e confirme. Confira também o spam.',
          ),
          const AuthFeedback(),
          const SizedBox(height: 24),
          AuthSubmitButton(
            label: 'Já verifiquei meu e-mail',
            onPressed: () =>
                ref.read(authControllerProvider.notifier).refreshIdentity(),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: ref.watch(authControllerProvider).busy
                ? null
                : () async {
                    if (_lastSent != null &&
                        DateTime.now().difference(_lastSent!).inSeconds < 60) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Aguarde um minuto antes de reenviar.'),
                        ),
                      );
                      return;
                    }
                    if (await ref
                            .read(authControllerProvider.notifier)
                            .resendVerification() &&
                        mounted) {
                      setState(() => _lastSent = DateTime.now());
                    }
                  },
            child: const Text('Reenviar e-mail'),
          ),
          const LogoutButton(),
        ],
      ),
    ),
  );
}
