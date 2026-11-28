import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/text/search_normalizer.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../profile/domain/teacher_profile.dart';
import '../../profile/domain/user_profile.dart';
import '../application/teacher_search_controller.dart';
import '../domain/teacher_search_filters.dart';
import '../../teacher_detail/presentation/teacher_actions.dart';
import 'widgets/saved_searches_sheet.dart';
import 'widgets/search_filters_sheet.dart';
import 'widgets/teacher_card.dart';

/// Aba Início do aluno: busca real de professores no Firestore.
class TeacherSearchView extends ConsumerStatefulWidget {
  const TeacherSearchView({required this.user, this.onOpenTeacher, super.key});
  final UserProfile user;
  final ValueChanged<TeacherProfile>? onOpenTeacher;

  @override
  ConsumerState<TeacherSearchView> createState() => _TeacherSearchViewState();
}

class _TeacherSearchViewState extends ConsumerState<TeacherSearchView> {
  final _subject = TextEditingController();

  TeacherSearchController get _controller =>
      ref.read(teacherSearchProvider.notifier);

  TeacherSearchFilters get _filters =>
      ref.read(teacherSearchProvider).filters ??
      TeacherSearchFilters(state: widget.user.state, city: widget.user.city);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final current = ref.read(teacherSearchProvider).filters;
      if (current == null) {
        _controller.search(_filters);
      } else {
        _subject.text = current.subject;
      }
    });
  }

  @override
  void dispose() {
    _subject.dispose();
    super.dispose();
  }

  void _search(TeacherSearchFilters filters) {
    FocusScope.of(context).unfocus();
    _controller.search(filters);
  }

  void _searchSubject(String subject) {
    _subject.text = subject;
    _search(_filters.copyWith(subject: cleanText(subject)));
  }

  Future<void> _openFilters() async {
    final result = await showSearchFiltersSheet(context, _filters);
    if (result != null && mounted) _search(result);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final state = ref.watch(teacherSearchProvider);
    final filters = state.filters ?? _filters;
    final activeSubject = filters.subjectKey;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Olá, ${widget.user.fullName.split(' ').first}!',
          style: text.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 6),
        Text('O que vamos\naprender hoje?', style: text.headlineMedium),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: _openFilters,
            icon: const Icon(Icons.location_on_outlined, size: 20),
            label: Text('Professores em ${filters.locationLabel}'),
          ),
        ),
        const SizedBox(height: 16),
        Text('Pesquisar matéria', style: text.labelLarge),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('busca-materia'),
          controller: _subject,
          textInputAction: TextInputAction.search,
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: _searchSubject,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: 'Matéria',
            helperText: 'Digite o nome completo, como “Matemática”.',
            helperMaxLines: 10,
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _subject.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar pesquisa',
                    onPressed: () => _searchSubject(''),
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Matérias populares', style: text.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final subject in AppConstants.subjects)
              FilterChip(
                label: Text(subject),
                selected: normalizeKey(subject) == activeSubject,
                onSelected: (selected) =>
                    _searchSubject(selected ? subject : ''),
                materialTapTargetSize: MaterialTapTargetSize.padded,
              ),
          ],
        ),
        const SizedBox(height: 28),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text('Professores', style: text.titleLarge),
            Wrap(
              spacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Os resultados não se atualizam sozinhos: refaz a mesma busca
                // (por exemplo, para ver um professor que acabou de se cadastrar).
                IconButton(
                  key: const ValueKey('atualizar-busca'),
                  tooltip: 'Atualizar resultados',
                  onPressed: state.status == SearchStatus.loading
                      ? null
                      : _controller.retry,
                  icon: const Icon(Icons.refresh_rounded),
                ),
                SavedSearchesButton(current: filters),
                Badge(
                  isLabelVisible: _refinementCount(filters) > 0,
                  label: Text('${_refinementCount(filters)}'),
                  child: OutlinedButton.icon(
                    onPressed: _openFilters,
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Filtros'),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        _Results(
          state: state,
          onRetry: _controller.retry,
          onLoadMore: _controller.loadMore,
          onLoadMoreOnline: _controller.loadMoreOnline,
          onOpenTeacher: widget.onOpenTeacher,
          onBroaden: _broaden(filters),
          onClear: filters.hasRefinements
              ? () {
                  _subject.clear();
                  _search(
                    TeacherSearchFilters(
                      state: filters.state,
                      city: filters.city,
                      scope: filters.scope,
                    ),
                  );
                }
              : null,
        ),
      ],
    );
  }

  int _refinementCount(TeacherSearchFilters f) =>
      (f.mode != ModeFilter.any ? 1 : 0) +
      (f.priceBandKeys != null ? 1 : 0) +
      (f.sort != SearchSort.rating ? 1 : 0);

  (String, VoidCallback)? _broaden(TeacherSearchFilters f) => switch (f.scope) {
    SearchScope.city => (
      'Buscar em todo o estado (${f.state})',
      () => _search(f.copyWith(scope: SearchScope.state)),
    ),
    SearchScope.state => (
      'Buscar em todo o Brasil',
      () => _search(f.copyWith(scope: SearchScope.country)),
    ),
    SearchScope.country => null,
  };
}

/// Resultados em uma única lista: primeiro os da região escolhida, depois os
/// professores de outras cidades que atendem online (busca complementar do
/// controlador, inalterada). A modalidade aparece em cada cartão.
class _Results extends StatelessWidget {
  const _Results({
    required this.state,
    required this.onRetry,
    required this.onLoadMore,
    required this.onLoadMoreOnline,
    required this.onBroaden,
    required this.onClear,
    this.onOpenTeacher,
  });
  final TeacherSearchState state;
  final VoidCallback onRetry, onLoadMore, onLoadMoreOnline;
  final (String, VoidCallback)? onBroaden;
  final VoidCallback? onClear;
  final ValueChanged<TeacherProfile>? onOpenTeacher;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final online = state.online;
    final onlineTeachers = online.status == SearchStatus.ready
        ? online.teachers
        : const <TeacherProfile>[];
    final onlineLoading = online.status == SearchStatus.loading;
    switch (state.status) {
      case SearchStatus.idle:
      case SearchStatus.loading:
        return const Padding(
          padding: EdgeInsets.symmetric(vertical: 32),
          child: Center(
            child: CircularProgressIndicator(
              semanticsLabel: 'Buscando professores',
            ),
          ),
        );
      case SearchStatus.error:
        return EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Não foi possível buscar agora',
          description: state.error ?? 'Tente novamente em instantes.',
          // A nova tentativa volta ao estado "carregando" (sem pedidos
          // duplicados enquanto a busca está em andamento).
          action: RetryButton(onRetry: onRetry),
        );
      case SearchStatus.ready:
        break;
    }
    final teachers = [...state.teachers, ...onlineTeachers];
    if (teachers.isEmpty && onlineLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Buscando professores',
          ),
        ),
      );
    }
    if (teachers.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'Nenhum professor encontrado',
        description:
            'Ainda não há professores com esses critérios. '
            'Amplie a região ou ajuste os filtros.',
        action: Column(
          children: [
            if (onBroaden != null)
              FilledButton(
                onPressed: onBroaden!.$2,
                child: Text(onBroaden!.$1),
              ),
            if (onClear != null)
              TextButton(
                onPressed: onClear,
                child: const Text('Limpar filtros'),
              ),
          ],
        ),
      );
    }
    final count = teachers.length;
    final hasMore =
        state.hasMore || (onlineTeachers.isNotEmpty && online.hasMore);
    final loadingMore = state.loadingMore || online.loadingMore;
    final error = state.loadMoreError ?? online.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            '$count${hasMore ? '+' : ''} '
            '${count == 1 ? 'professor encontrado' : 'professores encontrados'}',
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ),
        if (state.teachers.isEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Nenhum professor nesta região; estes atendem online de outras cidades.',
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          if (onBroaden != null)
            TextButton(onPressed: onBroaden!.$2, child: Text(onBroaden!.$1)),
        ],
        const SizedBox(height: 12),
        for (final teacher in teachers)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: TeacherCard(
              teacher: teacher,
              onTap: onOpenTeacher == null
                  ? null
                  : () => onOpenTeacher!(teacher),
              action: FavoriteButton(teacherId: teacher.userId),
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (onlineLoading)
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: LinearProgressIndicator(
              semanticsLabel: 'Buscando também professores online',
            ),
          ),
        if (hasMore)
          Center(
            child: loadingMore
                ? const CircularProgressIndicator(
                    semanticsLabel: 'Carregando mais professores',
                  )
                : OutlinedButton(
                    // Completa primeiro a região escolhida; depois, os online.
                    onPressed: state.hasMore ? onLoadMore : onLoadMoreOnline,
                    child: const Text('Carregar mais professores'),
                  ),
          ),
      ],
    );
  }
}
