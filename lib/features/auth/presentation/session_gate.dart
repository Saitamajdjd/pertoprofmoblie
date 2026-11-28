import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/text/formatters.dart';
import '../../../shared/widgets/page_body.dart';
import '../../../shared/widgets/teaching_mode_badge.dart';
import '../../account/presentation/account_privacy_card.dart';
import '../../lessons/presentation/teacher_summary_card.dart';
import '../../home/presentation/home_screen.dart';
import '../../profile/domain/teacher_profile.dart';
import '../../profile/domain/user_role.dart';
import '../../profile/presentation/profile_form_screen.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../contracts/domain/contract.dart';
import '../../contracts/presentation/contracts_view.dart';
import '../../contracts/presentation/notifications_view.dart';
import '../../lessons/presentation/agenda_view.dart';
import '../../lessons/presentation/lesson_reminder_host.dart';
import '../../settings/appearance_card.dart';
import '../../teacher_detail/presentation/teacher_detail_screen.dart';
import '../../teacher_detail/presentation/teacher_profile_view.dart';
import '../application/auth_providers.dart';
import 'verify_email_screen.dart';
import 'widgets/auth_feedback.dart';

class SessionGate extends ConsumerWidget {
  const SessionGate({
    required this.signedOut,
    this.showProfile = false,
    super.key,
  });
  final Widget signedOut;
  final bool showProfile;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final identity = ref.watch(identityProvider);
    return identity.when(
      loading: () => const _SessionLoading(),
      error: (error, _) => _SessionError(
        error: error,
        retry: () => ref.invalidate(identityProvider),
      ),
      data: (user) {
        if (user == null) return signedOut;
        final profile = ref.watch(profileProvider);
        // O Auth emite antes de a transação do perfil terminar.
        if (ref.watch(authControllerProvider).busy &&
            (profile.isLoading || profile.value == null)) {
          return const _SessionLoading();
        }
        return profile.when(
          skipLoadingOnRefresh: false,
          loading: () => const _SessionLoading(),
          error: (error, _) => _SessionError(
            error: error,
            retry: () => ref.invalidate(profileProvider),
          ),
          data: (bundle) {
            if (bundle == null ||
                (bundle.user.role == UserRole.teacher &&
                    bundle.teacher == null)) {
              return ProfileFormScreen(
                key: ValueKey('complete-${user.uid}'),
                completion: true,
                profile: bundle,
                role: bundle?.user.role,
              );
            }
            if (!user.emailVerified) {
              return VerifyEmailScreen(email: user.email);
            }
            if (showProfile) {
              return ProfileFormScreen(
                key: ValueKey('edit-${user.uid}'),
                profile: bundle,
                role: bundle.user.role,
              );
            }
            return UserArea(profile: bundle);
          },
        );
      },
    );
  }
}

class UserArea extends ConsumerWidget {
  const UserArea({required this.profile, super.key});
  final ProfileBundle profile;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (profile.user.role == UserRole.student) {
      return HomeScreen(
        user: profile.user,
        onEditProfile: () => Navigator.pushNamed(context, AppRoutes.account),
        onOpenTeacher: (teacher) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => TeacherDetailScreen(teacherId: teacher.userId),
          ),
        ),
      );
    }
    return TeacherHome(profile: profile);
  }
}

class TeacherHome extends ConsumerStatefulWidget {
  const TeacherHome({required this.profile, super.key});
  final ProfileBundle profile;

  @override
  ConsumerState<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends ConsumerState<TeacherHome> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final unread = ref.watch(unreadNotificationsProvider);
    final pending =
        ref
            .watch(myContractsProvider)
            .value
            ?.where((c) => c.status == ContractStatus.pending)
            .length ??
        0;
    Widget badge(int count, IconData icon) => Badge(
      isLabelVisible: count > 0,
      label: Text('$count'),
      child: Icon(icon),
    );
    return Scaffold(
      body: LessonReminderHost(
        child: IndexedStack(
          index: _tab,
          children: [
            PageBody(
              child: _TeacherDashboard(
                profile: widget.profile,
                onOpenTab: (tab) => setState(() => _tab = tab),
              ),
            ),
            const PageBody(child: ContractsView(requestsOnly: true)),
            const PageBody(child: ContractsView()),
            const PageBody(child: AgendaView()),
            const PageBody(child: NotificationsView()),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() => _tab = index),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Painel',
          ),
          NavigationDestination(
            icon: badge(pending, Icons.inbox_outlined),
            selectedIcon: const Icon(Icons.inbox_rounded),
            label: 'Solicitações',
          ),
          const NavigationDestination(
            icon: Icon(Icons.handshake_outlined),
            selectedIcon: Icon(Icons.handshake_rounded),
            label: 'Contratações',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_outlined),
            selectedIcon: Icon(Icons.event_rounded),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: badge(unread, Icons.notifications_none_rounded),
            selectedIcon: const Icon(Icons.notifications_rounded),
            label: 'Avisos',
          ),
        ],
      ),
    );
  }
}

class _TeacherDashboard extends ConsumerWidget {
  const _TeacherDashboard({required this.profile, required this.onOpenTab});
  final ProfileBundle profile;
  final ValueChanged<int> onOpenTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final teacher = profile.teacher!;
    final migration = ref.watch(teacherSearchMigrationProvider);
    final contracts =
        ref.watch(myContractsProvider).value ?? const <Contract>[];
    final pending = contracts
        .where((c) => c.status == ContractStatus.pending)
        .length;
    final active = contracts
        .where((c) => c.status == ContractStatus.accepted)
        .length;
    final searchStatus = !teacher.active
        ? 'Seu perfil está pausado e não aparece nas buscas.'
        : migration.hasError
        ? 'Não foi possível publicar seu perfil na busca. Abra “Ver e editar meu perfil” e salve novamente.'
        : 'Seu perfil aparece nas buscas dos alunos de ${teacher.city} · ${teacher.state}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TermsUpdateBanner(),
        Text(
          'Painel do professor',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 16),
        CircleAvatar(radius: 32, child: Text(profile.user.initials)),
        const SizedBox(height: 16),
        Text(
          'Olá, ${teacher.publicName}!',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        const Text('Seu espaço para ensinar e criar novas conexões.'),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                teacher.active && !migration.hasError
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(searchStatus)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            ActionChip(
              avatar: const Icon(Icons.inbox_outlined, size: 18),
              label: Text(
                '$pending ${pending == 1 ? 'solicitação nova' : 'solicitações novas'}',
              ),
              onPressed: () => onOpenTab(1),
            ),
            ActionChip(
              avatar: const Icon(Icons.handshake_outlined, size: 18),
              label: Text(
                '$active ${active == 1 ? 'contratação ativa' : 'contratações ativas'}',
              ),
              onPressed: () => onOpenTab(2),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const TeacherSummaryCard(),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  teacher.subjects.join(' • '),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text('${teacher.city} • ${teacher.state}'),
                Text('${formatCurrency(teacher.hourlyRate)} / hora'),
                const SizedBox(height: 8),
                TeachingModeBadge(mode: teacher.teachingMode),
                const SizedBox(height: 12),
                AvailabilityTable(teacher: teacher),
                if (teacher.hasLegacyAvailability) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Cadastre seus dias e horários em “Ver e editar meu perfil” '
                    'para que os alunos vejam sua disponibilidade organizada.',
                  ),
                ],
                const SizedBox(height: 12),
                // O professor só vê média e contagem; avaliações individuais ficam ocultas.
                Text(
                  'Sua reputação: ${ratingSummary(teacher.ratingAverage, teacher.ratingCount)}',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.account),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Ver e editar meu perfil'),
            ),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Como os alunos veem')),
                    body: PageBody(child: TeacherProfileView(teacher: teacher)),
                  ),
                ),
              ),
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('Pré-visualizar perfil'),
            ),
          ],
        ),
        const AppearanceCard(),
        const AccountPrivacyCard(),
        const AuthFeedback(),
        const LogoutButton(),
      ],
    );
  }
}

class _SessionLoading extends StatelessWidget {
  const _SessionLoading();
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: CircularProgressIndicator(semanticsLabel: 'Carregando sua conta'),
    ),
  );
}

class _SessionError extends StatelessWidget {
  const _SessionError({required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: PageBody(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Não foi possível carregar sua conta',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 16),
          Text(friendlyError(error)),
          const SizedBox(height: 24),
          FilledButton(onPressed: retry, child: const Text('Tentar novamente')),
          const AuthFeedback(),
          const LogoutButton(),
        ],
      ),
    ),
  );
}
