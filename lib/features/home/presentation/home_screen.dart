import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/page_body.dart';
import '../../account/presentation/account_privacy_card.dart';
import '../../auth/presentation/widgets/auth_feedback.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/presentation/contracts_view.dart';
import '../../contracts/presentation/my_teachers_card.dart';
import '../../contracts/presentation/notifications_view.dart';
import '../../favorites/presentation/favorites_view.dart';
import '../../lessons/presentation/agenda_view.dart';
import '../../lessons/presentation/lesson_reminder_host.dart';
import '../../profile/domain/teacher_profile.dart';
import '../../profile/domain/user_profile.dart';
import '../../profile/presentation/student_public_profile_card.dart';
import '../../search/application/teacher_search_controller.dart';
import '../../search/presentation/teacher_search_view.dart';
import '../../settings/appearance_card.dart';

/// IndexedStack preserva busca e rolagem entre abas.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({
    required this.user,
    required this.onEditProfile,
    this.onOpenTeacher,
    super.key,
  });
  final UserProfile user;
  final VoidCallback onEditProfile;
  final ValueChanged<TeacherProfile>? onOpenTeacher;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsProvider);
    return Scaffold(
      body: LessonReminderHost(
        child: IndexedStack(
          index: _tab,
          children: [
            RefreshIndicator(
              onRefresh: () => ref.read(teacherSearchProvider.notifier).retry(),
              child: PageBody(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TermsUpdateBanner(),
                    const NextLessonsCard(),
                    const MyTeachersCard(),
                    TeacherSearchView(
                      user: widget.user,
                      onOpenTeacher: widget.onOpenTeacher,
                    ),
                  ],
                ),
              ),
            ),
            const PageBody(child: FavoritesView()),
            const PageBody(child: ContractsView()),
            const PageBody(child: NotificationsView()),
            PageBody(
              child: _ProfileTab(
                user: widget.user,
                onEditProfile: widget.onEditProfile,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Início',
          ),
          const NavigationDestination(
            icon: Icon(Icons.favorite_border_rounded),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Favoritos',
          ),
          const NavigationDestination(
            icon: Icon(Icons.handshake_outlined),
            selectedIcon: Icon(Icons.handshake_rounded),
            label: 'Contratações',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
            selectedIcon: const Icon(Icons.notifications_rounded),
            label: 'Avisos',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.user, required this.onEditProfile});
  final UserProfile user;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Seu perfil', style: text.headlineMedium),
        const SizedBox(height: 24),
        Row(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: AppColors.paleBlue,
              child: Text(
                user.initials,
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.fullName, style: text.titleLarge),
                  Text(
                    'Aluno',
                    style: text.bodyMedium?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.mail_outline_rounded),
                title: const Text('E-mail'),
                subtitle: Text(user.email),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.location_on_outlined),
                title: const Text('Localização'),
                subtitle: Text('${user.city} · ${user.state}'),
              ),
              const Divider(height: 1),
              const AgendaShortcut(),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onEditProfile,
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Editar perfil'),
          ),
        ),
        const SizedBox(height: 24),
        const StudentPublicProfileCard(),
        const AppearanceCard(),
        const AccountPrivacyCard(),
        const SizedBox(height: 8),
        const AuthFeedback(),
        const Center(child: LogoutButton()),
      ],
    );
  }
}
