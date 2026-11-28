import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/form_field_label.dart';
import '../application/location_providers.dart';
import '../domain/brazil_locations.dart';

class StateCityFields extends ConsumerStatefulWidget {
  const StateCityFields({
    required this.state,
    required this.city,
    required this.onChanged,
    this.enabled = true,
    this.useLabels = true,
    this.showCity = true,
    super.key,
  });

  final String? state, city;
  final bool showCity;
  final void Function(String? state, String? city) onChanged;
  final bool enabled;
  final bool useLabels;

  @override
  ConsumerState<StateCityFields> createState() => _StateCityFieldsState();
}

class _StateCityFieldsState extends ConsumerState<StateCityFields> {
  final _cityField = GlobalKey<FormFieldState<String>>();
  bool _canonicalScheduled = false;

  void _revalidateCity() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = _cityField.currentState;
      if (mounted && field != null && field.hasError) field.validate();
    });
  }

  /// Atualiza cidade antiga sem acento para o nome oficial quando reconhecida.
  void _adoptCanonicalCity(BrazilLocations locations) {
    final canonical = locations.canonicalCity(widget.state, widget.city);
    if (_canonicalScheduled || canonical == null || canonical == widget.city) {
      return;
    }
    _canonicalScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _canonicalScheduled = false;
      if (mounted) widget.onChanged(widget.state, canonical);
    });
  }

  Future<void> _pickCity(BrazilLocations locations) async {
    final uf = widget.state;
    if (uf == null) return;
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => CityPickerSheet(
        state: locations.stateOf(uf)!,
        locations: locations,
        selected: widget.city,
      ),
    );
    if (selected != null && mounted) {
      widget.onChanged(uf, selected);
      _revalidateCity();
    }
  }

  Widget _labeled(String label, Widget child) =>
      widget.useLabels ? FormFieldLabel(label: label, child: child) : child;

  String? _validateCity(BrazilLocations locations) {
    if (widget.state == null) return 'Selecione o estado primeiro.';
    if (widget.city == null || widget.city!.isEmpty) {
      return 'Selecione a cidade.';
    }
    if (!locations.contains(widget.state, widget.city)) {
      return 'Selecione a cidade na lista de ${widget.state}.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(brazilLocationsProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: LinearProgressIndicator(
          semanticsLabel: 'Carregando estados e cidades',
        ),
      ),
      error: (_, _) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Não foi possível carregar a lista de estados e cidades.',
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
            TextButton(
              onPressed: () => ref.invalidate(brazilLocationsProvider),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
      data: (locations) {
        _adoptCanonicalCity(locations);
        final hasState = widget.state != null;
        final legacyCity =
            widget.city != null &&
            widget.city!.isNotEmpty &&
            locations.canonicalCity(widget.state, widget.city) == null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _labeled(
              'Estado',
              DropdownButtonFormField<String>(
                key: const ValueKey('Estado'),
                initialValue: locations.stateOf(widget.state)?.uf,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: widget.useLabels ? null : 'Estado',
                ),
                items: [
                  for (final state in locations.states)
                    DropdownMenuItem(value: state.uf, child: Text(state.label)),
                ],
                validator: (value) =>
                    value == null ? 'Selecione o estado.' : null,
                onChanged: widget.enabled
                    ? (uf) {
                        if (uf != widget.state) widget.onChanged(uf, null);
                      }
                    : null,
              ),
            ),
            if (widget.showCity) const SizedBox(height: 16),
            if (widget.showCity)
              _labeled(
                'Cidade',
                KeyedSubtree(
                  key: const ValueKey('Cidade'),
                  child: FormField<String>(
                    key: _cityField,
                    validator: (_) => _validateCity(locations),
                    builder: (field) {
                      final enabled = widget.enabled && hasState;
                      return Semantics(
                        button: true,
                        enabled: enabled,
                        label: 'Cidade',
                        value: widget.city ?? '',
                        excludeSemantics: true,
                        child: InkWell(
                          onTap: enabled ? () => _pickCity(locations) : null,
                          borderRadius: BorderRadius.circular(14),
                          child: InputDecorator(
                            isEmpty:
                                widget.city == null || widget.city!.isEmpty,
                            decoration: InputDecoration(
                              labelText: widget.useLabels ? null : 'Cidade',
                              enabled: enabled,
                              hintText: hasState
                                  ? 'Toque para escolher a cidade'
                                  : 'Selecione o estado primeiro',
                              errorText: field.errorText,
                              errorMaxLines: 4,
                              helperMaxLines: 4,
                              helperText: legacyCity
                                  ? 'A cidade salva (“${widget.city}”) não está na lista '
                                        'oficial de ${widget.state}. Selecione novamente.'
                                  : null,
                              suffixIcon: const Icon(Icons.search_rounded),
                            ),
                            child: Text(
                              widget.city ?? '',
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class CityPickerSheet extends StatefulWidget {
  const CityPickerSheet({
    required this.state,
    required this.locations,
    this.selected,
    super.key,
  });
  final BrazilState state;
  final BrazilLocations locations;
  final String? selected;

  @override
  State<CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<CityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final results = widget.locations.search(widget.state.uf, _query);
    final height = MediaQuery.sizeOf(context).height * 0.85;
    return SizedBox(
      height: height,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                'Cidades de ${widget.state.label}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: TextField(
                key: const ValueKey('pesquisa-cidade'),
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  labelText: 'Pesquisar cidade',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 4),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${results.length} ${results.length == 1 ? 'cidade' : 'cidades'}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Nenhuma cidade encontrada. Confira a grafia ou o estado selecionado.',
                      ),
                    )
                  : ListView.builder(
                      itemCount: results.length,
                      itemBuilder: (context, index) {
                        final city = results[index];
                        final selected = city == widget.selected;
                        return ListTile(
                          title: Text(city),
                          selected: selected,
                          trailing: selected
                              ? const Icon(Icons.check_rounded)
                              : null,
                          onTap: () => Navigator.pop(context, city),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
