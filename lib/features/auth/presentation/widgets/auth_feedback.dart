import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../application/auth_providers.dart';

class AuthFeedback extends ConsumerWidget {
  const AuthFeedback({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    final message = state.error ?? state.notice;
    if (message == null) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          message,
          style: TextStyle(
            color: state.error == null
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.error,
          ),
        ),
      ),
    );
  }
}

class AuthSubmitButton extends ConsumerWidget {
  const AuthSubmitButton({
    required this.label,
    required this.onPressed,
    super.key,
  });
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(authControllerProvider.select((s) => s.busy));
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: busy ? null : onPressed,
        child: busy
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  semanticsLabel: 'Aguarde',
                ),
              )
            : Text(label),
      ),
    );
  }
}

class LogoutButton extends ConsumerWidget {
  const LogoutButton({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    onPressed: ref.watch(authControllerProvider).busy
        ? null
        : () async {
            final navigator = Navigator.of(context);
            final success = await ref
                .read(authControllerProvider.notifier)
                .signOut();
            if (success && navigator.mounted) {
              navigator.pushNamedAndRemoveUntil('/', (_) => false);
            }
          },
    icon: const Icon(Icons.logout),
    label: const Text('Sair da conta'),
  );
}
