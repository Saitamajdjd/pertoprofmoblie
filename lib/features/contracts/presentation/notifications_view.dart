import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../../lessons/presentation/lesson_reminder_host.dart';
import '../../lessons/presentation/lesson_widgets.dart';
import '../application/contracts_providers.dart';
import '../domain/app_notification.dart';
import 'chat_screen.dart';
import 'contracts_view.dart';

/// Notificações internas, atualizadas em tempo real. Não são push: avisos no
/// aparelho com o app fechado exigem servidor (ver ROADMAP §4.2).
class NotificationsView extends ConsumerWidget {
  const NotificationsView({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    AppNotification n,
  ) async {
    final uid = ref.read(currentUidProvider);
    if (!n.read) {
      // Falha ao marcar como lida não impede abrir o destino.
      ref.read(contractsRepositoryProvider).markRead(uid, [n.id]).ignore();
    }
    if (n.type == NotificationType.proposalCancelled && n.proposalId != null) {
      // Cancelamento: abre a aula (motivo, quem cancelou e quando).
      openLessonById(context, n.contractId, n.proposalId!);
    } else if (n.type.opensChat) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatScreen(contractId: n.contractId),
        ),
      );
    } else {
      openContract(context, n.contractId);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifications = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsProvider);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.m,
          runSpacing: AppSpacing.s,
          children: [
            Text(l10n.noticesTitle, style: text.headlineMedium),
            if (unread > 0)
              TextButton.icon(
                onPressed: () => runAction(
                  context,
                  () => ref
                      .read(contractsRepositoryProvider)
                      .markRead(
                        ref.read(currentUidProvider),
                        notifications.value!
                            .where((n) => !n.read)
                            .map((n) => n.id),
                      ),
                ),
                icon: const Icon(Icons.done_all_rounded),
                label: Text(l10n.markAllRead),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          unread == 0 ? l10n.allCaughtUp : l10n.unreadCount(unread),
          style: text.bodySmall?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: AppSpacing.l),
        const LessonRemindersSection(),
        AsyncValueView<List<AppNotification>>(
          value: notifications,
          onRetry: () => ref.invalidate(notificationsProvider),
          loadingLabel: l10n.loadingNotices,
          errorTitle: l10n.noticesErrorTitle,
          data: (list) => list.isEmpty
              ? EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: l10n.noNotices,
                  description: l10n.noNoticesDescription,
                )
              : CardList(
                  children: [
                    for (final n in list)
                      _NotificationTile(
                        notification: n,
                        onTap: () => _open(context, ref, n),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});
  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: n.read ? AppColors.surface : AppColors.paleBlue,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.smallRadius),
          onTap: onTap,
          child: Semantics(
            label:
                '${n.read ? '' : context.l10n.unreadPrefix}${n.type.title}, ${n.actorName}',
            button: true,
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: AppColors.paleMint,
                    child: Icon(n.type.icon, color: AppColors.accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.type.title,
                          style: text.titleSmall?.copyWith(
                            fontWeight: n.read
                                ? FontWeight.w500
                                : FontWeight.w800,
                          ),
                        ),
                        Text(n.actorName, style: text.bodyMedium),
                        if (n.createdAt != null)
                          Text(
                            formatDateTime(n.createdAt!),
                            style: text.labelSmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!n.read)
                    Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: CircleAvatar(
                        radius: 5,
                        backgroundColor: AppColors.secondary,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
