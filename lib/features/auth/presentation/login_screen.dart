import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/validation/form_validators.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/page_body.dart';
import '../application/auth_providers.dart';
import 'widgets/auth_feedback.dart';
import 'widgets/password_field.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Entrar')),
    body: PageBody(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BrandMark(),
              const SizedBox(height: 28),
              Text(
                'Bom ter você de volta',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const Text('Entre para continuar sua jornada de aprendizado.'),
              const SizedBox(height: 28),
              TextFormField(
                controller: _email,
                validator: FormValidators.email,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'E-mail'),
              ),
              const SizedBox(height: 16),
              PasswordField(
                controller: _password,
                label: 'Senha',
                validator: (value) => value == null || value.isEmpty
                    ? 'Informe sua senha.'
                    : null,
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  ref.read(authControllerProvider.notifier).clearFeedback();
                  Navigator.pushNamed(context, AppRoutes.resetPassword);
                },
                child: const Text('Esqueci minha senha'),
              ),
              const AuthFeedback(),
              AuthSubmitButton(
                label: 'Entrar',
                onPressed: () {
                  if (_form.currentState!.validate()) {
                    ref
                        .read(authControllerProvider.notifier)
                        .signIn(_email.text, _password.text);
                  }
                },
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () {
                    ref.read(authControllerProvider.notifier).clearFeedback();
                    Navigator.pushNamed(context, AppRoutes.roleSelection);
                  },
                  child: const Text('Criar conta'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
