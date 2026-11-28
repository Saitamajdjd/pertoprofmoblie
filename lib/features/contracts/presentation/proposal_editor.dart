import 'package:flutter/material.dart';

import '../../../core/text/formatters.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/teaching_mode_badge.dart';
import '../../profile/domain/teacher_profile.dart';
import '../domain/schedule_proposal.dart';

/// Editor de proposta (dia/mês/ano, início, término, link e observação).
/// Devolve os dados validados ou `null` se o usuário desistir.
Future<ProposalInput?> showProposalEditor(
  BuildContext context, {
  required bool asTeacher,
  ScheduleProposal? initial,
  List<({DateTime start, DateTime end})> suggestions = const [],
}) => showModalBottomSheet<ProposalInput>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => ProposalEditor(
    asTeacher: asTeacher,
    initial: initial,
    suggestions: suggestions,
  ),
);

class ProposalEditor extends StatefulWidget {
  const ProposalEditor({
    required this.asTeacher,
    this.initial,
    this.suggestions = const [],
    super.key,
  });
  final bool asTeacher;
  final ScheduleProposal? initial;

  /// Horários livres na disponibilidade do professor (toque preenche; pode
  /// ser editado antes de enviar).
  final List<({DateTime start, DateTime end})> suggestions;

  @override
  State<ProposalEditor> createState() => _ProposalEditorState();
}

class _ProposalEditorState extends State<ProposalEditor> {
  DateTime? _day;
  TimeOfDay? _start, _end;
  late final _url = TextEditingController(
    text: widget.initial?.meetingUrl ?? '',
  );
  late final _note = TextEditingController(text: widget.initial?.note ?? '');
  late TeachingMode _mode =
      widget.initial?.effectiveMode ?? TeachingMode.online;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _day = DateUtils.dateOnly(initial.startAt);
      _start = TimeOfDay.fromDateTime(initial.startAt);
      _end = TimeOfDay.fromDateTime(initial.endAt);
    }
  }

  @override
  void dispose() {
    _url.dispose();
    _note.dispose();
    super.dispose();
  }

  DateTime _at(TimeOfDay time) =>
      DateTime(_day!.year, _day!.month, _day!.day, time.hour, time.minute);

  Future<void> _pickDay() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Dia da aula',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
    );
    if (picked != null) setState(() => _day = picked);
  }

  Future<void> _pickTime({required bool start}) async {
    // Sugestão inicial: 08:00 para o início e uma hora depois para o término.
    final fallback = start
        ? const TimeOfDay(hour: 8, minute: 0)
        : TimeOfDay(
            hour: ((_start?.hour ?? 8) + 1) % 24,
            minute: _start?.minute ?? 0,
          );
    final picked = await showTimePicker(
      context: context,
      initialTime: (start ? _start : _end) ?? fallback,
      helpText: start ? 'Início' : 'Término',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) setState(() => start ? _start = picked : _end = picked);
  }

  void _submit() {
    if (_day == null || _start == null || _end == null) {
      setState(
        () => _error = 'Escolha o dia e os horários de início e término.',
      );
      return;
    }
    final input = ProposalInput(
      startAt: _at(_start!),
      endAt: _at(_end!),
      meetingUrl: widget.asTeacher
          ? _url.text.trim()
          : widget.initial?.meetingUrl,
      note: _note.text.trim(),
      mode: _mode,
    );
    final error = validateProposal(input);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, input);
  }

  String _time(TimeOfDay? t) => t == null
      ? '--:--'
      : '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.initial == null ? 'Propor horário' : 'Editar proposta',
            style: text.titleLarge,
          ),
          if (widget.asTeacher && widget.initial == null) ...[
            const SizedBox(height: 12),
            Text(context.l10n.suggestionsTitle, style: text.titleSmall),
            const SizedBox(height: 8),
            if (widget.suggestions.isEmpty)
              Text(context.l10n.suggestionsEmpty, style: text.bodySmall)
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (i, s) in widget.suggestions.indexed)
                    ActionChip(
                      key: ValueKey('sugestao-$i'),
                      avatar: const Icon(Icons.auto_awesome_outlined, size: 18),
                      label: Text(
                        '${formatDate(s.start)} ${formatTime(s.start)}–${formatTime(s.end)}',
                      ),
                      onPressed: () => setState(() {
                        _day = DateUtils.dateOnly(s.start);
                        _start = TimeOfDay.fromDateTime(s.start);
                        _end = TimeOfDay.fromDateTime(s.end);
                        _error = null;
                      }),
                    ),
                ],
              ),
          ],
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const ValueKey('proposta-dia'),
            onPressed: _pickDay,
            icon: const Icon(Icons.calendar_today_outlined),
            label: Text(_day == null ? 'Escolher dia' : formatLongDate(_day!)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const ValueKey('proposta-inicio'),
                onPressed: () => _pickTime(start: true),
                icon: const Icon(Icons.schedule_rounded),
                label: Text('Início  ${_time(_start)}'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('proposta-fim'),
                onPressed: () => _pickTime(start: false),
                icon: const Icon(Icons.schedule_rounded),
                label: Text('Término  ${_time(_end)}'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Modalidade', style: text.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<TeachingMode>(
            key: const ValueKey('proposta-modalidade'),
            showSelectedIcon: false,
            segments: [
              for (final mode in lessonModes)
                ButtonSegment(
                  value: mode,
                  icon: Icon(mode.icon),
                  label: Text(mode.label),
                ),
            ],
            selected: {_mode},
            onSelectionChanged: (value) => setState(() => _mode = value.first),
          ),
          if (widget.asTeacher) ...[
            const SizedBox(height: 16),
            TextField(
              key: const ValueKey('proposta-link'),
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              decoration: const InputDecoration(
                labelText: 'Link da reunião (opcional)',
                hintText: 'https://',
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('proposta-observacao'),
            controller: _note,
            maxLength: 300,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(
              labelText: 'Observação (opcional)',
            ),
          ),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submit,
              child: Text(
                widget.initial == null
                    ? 'Enviar proposta'
                    : 'Salvar alterações',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
