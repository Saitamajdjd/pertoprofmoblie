import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/async_action.dart';
import '../../application/saved_searches_controller.dart';
import '../../application/teacher_search_controller.dart';
import '../../domain/saved_search.dart';
import '../../domain/teacher_search_filters.dart';

/// Botão "Buscas salvas" com o número de professores novos compatíveis.
class SavedSearchesButton extends ConsumerWidget {
  const SavedSearchesButton({required this.current, super.key});
  final TeacherSearchFilters current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedSearchesProvider);
    final fresh = saved.fold(0, (sum, s) => sum + s.newTeacherIds.length);
    return Badge(
      isLabelVisible: fresh > 0,
      label: Text('$fresh'),
      child: OutlinedButton.icon(
        key: const ValueKey('buscas-salvas'),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          showDragHandle: true,
          builder: (_) => SavedSearchesSheet(current: current),
        ),
        icon: const Icon(Icons.bookmarks_outlined, size: 18),
        label: Text(context.l10n.savedSearches),
      ),
    );
  }
}

/// Lista, aplica, salva, edita e exclui buscas salvas.
class SavedSearchesSheet extends ConsumerWidget {
  const SavedSearchesSheet({required this.current, super.key});
  final TeacherSearchFilters current;

  List<String> _currentIds(WidgetRef ref) {
    final s = ref.read(teacherSearchProvider);
    return [
      for (final t in [...s.teachers, ...s.online.teachers]) t.userId,
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final saved = ref.watch(savedSearchesProvider);
    final controller = ref.read(savedSearchesProvider.notifier);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.savedSearches, style: text.titleLarge),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.savedSearchesHint,
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: AppSpacing.l),
          FilledButton.icon(
            key: const ValueKey('salvar-busca'),
            onPressed: saved.length >= SavedSearch.maxSaved
                ? null
                : () async {
                    final name = await askText(
                      context,
                      title: l10n.saveSearchTitle,
                      label: l10n.saveSearchName,
                      confirmLabel: l10n.saveSearch,
                      minLength: 2,
                      maxLength: 60,
                      initialValue: SavedSearch.suggestedName(current),
                    );
                    if (name == null) return;
                    controller.save(
                      name,
                      current,
                      currentTeacherIds: _currentIds(ref),
                    );
                  },
            icon: const Icon(Icons.bookmark_add_outlined),
            label: Text(l10n.saveCurrentSearch),
          ),
          const SizedBox(height: AppSpacing.m),
          if (saved.isEmpty)
            Text(l10n.noSavedSearches)
          else
            for (final s in saved)
              ListTile(
                key: ValueKey('busca-salva-${s.id}'),
                contentPadding: EdgeInsets.zero,
                leading: Badge(
                  isLabelVisible: s.newTeacherIds.isNotEmpty,
                  label: Text('${s.newTeacherIds.length}'),
                  child: const Icon(Icons.bookmark_outline_rounded),
                ),
                title: Text(s.name),
                subtitle: Text(
                  s.newTeacherIds.isEmpty
                      ? s.filters.locationLabel
                      : l10n.newTeachersFound(s.newTeacherIds.length),
                ),
                onTap: () {
                  controller.markSeen(s.id, s.newTeacherIds);
                  ref.read(teacherSearchProvider.notifier).search(s.filters);
                  Navigator.pop(context);
                },
                trailing: PopupMenuButton<String>(
                  tooltip: l10n.savedSearchOptions,
                  onSelected: (action) async {
                    switch (action) {
                      case 'update':
                        controller.updateFilters(
                          s.id,
                          current,
                          currentTeacherIds: _currentIds(ref),
                        );
                      case 'rename':
                        final name = await askText(
                          context,
                          title: l10n.renameSearch,
                          label: l10n.saveSearchName,
                          confirmLabel: l10n.renameSearch,
                          minLength: 2,
                          maxLength: 60,
                          initialValue: s.name,
                        );
                        if (name != null) controller.rename(s.id, name);
                      case 'delete':
                        controller.delete(s.id);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'update',
                      child: Text(l10n.updateSearchWithCurrent),
                    ),
                    PopupMenuItem(
                      value: 'rename',
                      child: Text(l10n.renameSearch),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(l10n.deleteSearch),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}
