import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/page_body.dart';
import '../../../shared/widgets/primary_button.dart';
import '../domain/user_role.dart';
import 'widgets/role_selection_card.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({this.initialRole, super.key});
  final UserRole? initialRole;

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  UserRole? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialRole;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Perfil'),
        toolbarHeight: AppTokens.toolbarHeight(context),
      ),
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Como você quer\nse conectar?', style: text.headlineMedium),
            const SizedBox(height: 12),
            Text(
              'Escolha seu perfil para começar sua jornada no PertoProf.',
              style: text.bodyLarge?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            RoleSelectionCard(
              title: 'Sou aluno',
              description: 'Quero encontrar um professor particular.',
              icon: Icons.backpack_outlined,
              selected: _selected == UserRole.student,
              onTap: () => setState(() => _selected = UserRole.student),
            ),
            const SizedBox(height: 16),
            RoleSelectionCard(
              title: 'Sou professor',
              description: 'Quero divulgar minhas aulas e encontrar alunos.',
              icon: Icons.school_outlined,
              selected: _selected == UserRole.teacher,
              onTap: () => setState(() => _selected = UserRole.teacher),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: _selected == null
                  ? 'Selecione um perfil'
                  : 'Continuar como ${_selected!.label}',
              onPressed: _selected == null
                  ? null
                  : () => Navigator.pushNamed(
                      context,
                      AppRoutes.registration,
                      arguments: _selected,
                    ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, AppRoutes.login),
                child: const Text('Já tenho conta. Entrar'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
