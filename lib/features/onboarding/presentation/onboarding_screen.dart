import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/brand_mark.dart';
import '../../../shared/widgets/page_body.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../profile/domain/user_role.dart';
import 'widgets/learning_scene.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _selectRole(BuildContext context, UserRole role) {
    Navigator.pushNamed(context, AppRoutes.roleSelection, arguments: role);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const BrandMark(),
            const SizedBox(height: 20),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).height < 760 ? 240 : 280,
                ),
                child: const LearningScene(),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'APRENDER COMEÇA COM UMA CONEXÃO',
              style: text.labelSmall?.copyWith(
                color: AppColors.accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
              ),
            ),
            const SizedBox(height: 12),
            Text(AppConstants.tagline, style: text.headlineLarge),
            const SizedBox(height: 16),
            Text(
              'Encontre professores particulares por matéria e localização. '
              'Um novo jeito de aprender, no seu ritmo.',
              style: text.bodyLarge?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: 28),
            PrimaryButton(
              label: 'Encontrar meu professor',
              onPressed: () => _selectRole(context, UserRole.student),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => _selectRole(context, UserRole.teacher),
                child: const Text('Sou professor'),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Mais possibilidades. Mais perto.',
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
