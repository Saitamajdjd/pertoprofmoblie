import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/validation/form_validators.dart';
import '../../../shared/widgets/page_body.dart';
import '../application/auth_providers.dart';
import 'widgets/auth_feedback.dart';

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});
  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Recuperar senha')),
    body: PageBody(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lock_reset_rounded, size: 56),
            const SizedBox(height: 24),
            Text(
              'Vamos recuperar seu acesso',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'Informe o e-mail usado no cadastro para receber as instruções.',
            ),
            const SizedBox(height: 28),
            TextFormField(
              controller: _email,
              validator: FormValidators.email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'E-mail'),
            ),
            const AuthFeedback(),
            const SizedBox(height: 16),
            AuthSubmitButton(
              label: 'Enviar instruções',
              onPressed: () {
                if (_form.currentState!.validate()) {
                  ref
                      .read(authControllerProvider.notifier)
                      .resetPassword(_email.text);
                }
              },
            ),
            Center(
              child: TextButton(
                onPressed: () {
                  ref.read(authControllerProvider.notifier).clearFeedback();
                  Navigator.pushReplacementNamed(context, AppRoutes.login);
                },
                child: const Text('Voltar para o login'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
