import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../../contracts/application/contracts_providers.dart';
import '../../search/presentation/widgets/teacher_card.dart';
import '../../teacher_detail/application/teacher_detail_providers.dart';
import '../../teacher_detail/presentation/teacher_actions.dart';
import '../../teacher_detail/presentation/teacher_detail_screen.dart';

class FavoritesView extends ConsumerWidget {
  const FavoritesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.favoritesTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.l),
        AsyncValueView<List<String>>(
          value: ref.watch(favoriteIdsProvider),
          onRetry: () => ref.invalidate(favoriteIdsProvider),
          loadingLabel: l10n.loadingFavorites,
          data: (list) => list.isEmpty
              ? EmptyState(
                  icon: Icons.favorite_border_rounded,
                  title: l10n.noFavorites,
                  description: l10n.noFavoritesDescription,
                )
              : CardList(
                  children: [
                    for (final id in list) _FavoriteItem(teacherId: id),
                  ],
                ),
        ),
      ],
    );
  }
}

class _FavoriteItem extends ConsumerWidget {
  const _FavoriteItem({required this.teacherId});
  final String teacherId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final detail = ref.watch(teacherDetailProvider(teacherId));
    void open() => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TeacherDetailScreen(teacherId: teacherId),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.l),
      child: detail.when(
        loading: () => const LinearProgressIndicator(),
        error: (error, _) => _Unavailable(
          teacherId: teacherId,
          message: friendlyError(error),
          onRetry: () => ref.invalidate(teacherDetailProvider(teacherId)),
        ),
        data: (teacher) {
          if (teacher == null) {
            return _Unavailable(
              teacherId: teacherId,
              message: l10n.teacherGone,
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!teacher.active)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    l10n.pausedProfile,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.secondary,
                    ),
                  ),
                ),
              Opacity(
                opacity: teacher.active ? 1 : 0.6,
                child: TeacherCard(
                  teacher: teacher,
                  onTap: open,
                  action: FavoriteButton(teacherId: teacherId),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Unavailable extends ConsumerWidget {
  const _Unavailable({
    required this.teacherId,
    required this.message,
    this.onRetry,
  });
  final String teacherId, message;

  /// Se não foi removido, permite tentar de novo.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.person_off_outlined),
      title: Text(l10n.teacherUnavailable),
      subtitle: Text(message),
      trailing: onRetry != null
          ? TextButton(onPressed: onRetry, child: Text(l10n.retry))
          : TextButton(
              onPressed: () => runAction(
                context,
                () => ref
                    .read(favoritesRepositoryProvider)
                    .remove(ref.read(currentUidProvider), teacherId),
              ),
              child: Text(l10n.remove),
            ),
    );
  }
}
