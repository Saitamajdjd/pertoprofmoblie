import 'package:flutter/material.dart';

import '../../../location/presentation/state_city_fields.dart';
import '../../domain/price_band.dart';
import '../../domain/teacher_search_filters.dart';

/// Abre a edição dos filtros e devolve os filtros aplicados, ou `null`.
Future<TeacherSearchFilters?> showSearchFiltersSheet(
  BuildContext context,
  TeacherSearchFilters current,
) => showModalBottomSheet<TeacherSearchFilters>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => SearchFiltersSheet(initial: current),
);

class SearchFiltersSheet extends StatefulWidget {
  const SearchFiltersSheet({required this.initial, super.key});
  final TeacherSearchFilters initial;

  @override
  State<SearchFiltersSheet> createState() => _SearchFiltersSheetState();
}

class _SearchFiltersSheetState extends State<SearchFiltersSheet> {
  final _form = GlobalKey<FormState>();
  late TeacherSearchFilters _draft = widget.initial;

  void _apply() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(context, _draft);
  }

  void _reset() => setState(() {
    _draft = TeacherSearchFilters(
      state: _draft.state,
      city: _draft.city,
      scope: _draft.scope,
      subject: _draft.subject,
    );
  });

  Widget _section(String title, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Filtros', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 20),
            _section(
              'Onde',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final scope in SearchScope.values)
                        ChoiceChip(
                          label: Text(switch (scope) {
                            SearchScope.city => 'Cidade',
                            SearchScope.state => 'Estado',
                            SearchScope.country => 'Todo o Brasil',
                          }),
                          selected: _draft.scope == scope,
                          onSelected: (_) => setState(
                            () => _draft = _draft.copyWith(scope: scope),
                          ),
                        ),
                    ],
                  ),
                  if (_draft.scope != SearchScope.country) ...[
                    const SizedBox(height: 16),
                    StateCityFields(
                      key: const ValueKey('filtro-localidade'),
                      state: _draft.state,
                      city: _draft.city.isEmpty ? null : _draft.city,
                      useLabels: false,
                      showCity: _draft.scope == SearchScope.city,
                      onChanged: (state, city) => setState(
                        () => _draft = _draft.copyWith(
                          state: state,
                          city: city ?? '',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            _section(
              'Modalidade',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final mode in ModeFilter.values)
                    ChoiceChip(
                      label: Text(mode.label),
                      selected: _draft.mode == mode,
                      onSelected: (_) =>
                          setState(() => _draft = _draft.copyWith(mode: mode)),
                    ),
                ],
              ),
            ),
            _section(
              'Valor da hora-aula',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final band in PriceBand.values)
                    FilterChip(
                      label: Text(band.label),
                      selected: _draft.priceBands.contains(band),
                      onSelected: (selected) => setState(() {
                        final bands = {..._draft.priceBands};
                        selected ? bands.add(band) : bands.remove(band);
                        _draft = _draft.copyWith(priceBands: bands);
                      }),
                    ),
                ],
              ),
            ),
            _section(
              'Ordenar por',
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sort in SearchSort.values)
                    ChoiceChip(
                      label: Text(sort.label),
                      selected: _draft.sort == sort,
                      onSelected: (_) =>
                          setState(() => _draft = _draft.copyWith(sort: sort)),
                    ),
                ],
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _apply,
                child: const Text('Aplicar filtros'),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _reset,
                child: const Text('Limpar modalidade, preço e ordenação'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
