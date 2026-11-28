import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/availability_slot.dart';

/// Disponibilidade semanal: cada período tem dia, "De" e "Até" escolhidos no
/// seletor de horário nativo. Participa da validação do [Form] ao redor.
class AvailabilityEditor extends StatefulWidget {
  const AvailabilityEditor({
    required this.slots,
    required this.onChanged,
    required this.required,
    this.legacyText,
    this.enabled = true,
    super.key,
  });

  final List<AvailabilitySlotDraft> slots;
  final ValueChanged<List<AvailabilitySlotDraft>> onChanged;

  /// Exige ao menos um período (falso apenas para perfis antigos que ainda
  /// têm a disponibilidade em texto livre).
  final bool required;

  /// Texto livre de perfis antigos, exibido sem conversão automática.
  final String? legacyText;
  final bool enabled;

  @override
  State<AvailabilityEditor> createState() => _AvailabilityEditorState();
}

class _AvailabilityEditorState extends State<AvailabilityEditor> {
  final _field = GlobalKey<FormFieldState<void>>();

  void _update(List<AvailabilitySlotDraft> slots) {
    widget.onChanged(slots);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final field = _field.currentState;
      if (mounted && field != null && field.hasError) field.validate();
    });
  }

  void _add() {
    final last = widget.slots.isEmpty ? null : widget.slots.last.weekday;
    final weekday = last == null ? DateTime.monday : (last % 7) + 1;
    _update([...widget.slots, AvailabilitySlotDraft(weekday: weekday)]);
  }

  void _replace(int index, AvailabilitySlotDraft slot) =>
      _update([...widget.slots]..[index] = slot);

  void _remove(int index) => _update([...widget.slots]..removeAt(index));

  Future<void> _pickTime(int index, {required bool start}) async {
    final slot = widget.slots[index];
    final current = start ? slot.startMinute : slot.endMinute;
    final fallback = start
        ? 8 * 60
        : ((slot.startMinute ?? 8 * 60) + 60).clamp(0, 23 * 60 + 59);
    final minutes = current ?? fallback;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      helpText: start ? 'De' : 'Até',
      cancelText: 'Cancelar',
      confirmText: 'Confirmar',
      initialEntryMode: TimePickerEntryMode.dial,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    final value = picked.hour * 60 + picked.minute;
    _replace(
      index,
      start
          ? slot.copyWith(startMinute: value)
          : slot.copyWith(endMinute: value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final canAdd =
        widget.enabled && widget.slots.length < AvailabilitySlot.maxSlots;
    return FormField<void>(
      key: _field,
      validator: (_) =>
          validateAvailability(widget.slots, required: widget.required),
      builder: (field) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Disponibilidade', style: text.titleMedium)),
              IconButton.filledTonal(
                key: const ValueKey('adicionar-periodo'),
                tooltip: 'Adicionar período',
                onPressed: canAdd ? _add : null,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            widget.slots.isEmpty
                ? 'Use o botão + para informar os dias e horários em que você dá aula.'
                : 'Toque em “De” e “Até” para escolher os horários.',
            style: text.bodySmall?.copyWith(color: AppColors.muted),
          ),
          if (widget.legacyText != null && widget.legacyText!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warm,
                borderRadius: BorderRadius.circular(AppTokens.smallRadius),
              ),
              child: Text(
                'Disponibilidade cadastrada anteriormente: '
                '“${widget.legacyText}”. Ela continua no seu perfil até você '
                'cadastrar os períodos acima.',
                style: text.bodySmall,
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (var i = 0; i < widget.slots.length; i++)
            _SlotCard(
              key: ValueKey('periodo-$i'),
              number: i + 1,
              slot: widget.slots[i],
              enabled: widget.enabled,
              onWeekday: (day) =>
                  _replace(i, widget.slots[i].copyWith(weekday: day)),
              onStart: () => _pickTime(i, start: true),
              onEnd: () => _pickTime(i, start: false),
              onRemove: () => _remove(i),
            ),
          if (field.hasError)
            Semantics(
              liveRegion: true,
              child: Text(
                field.errorText!,
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  const _SlotCard({
    required this.number,
    required this.slot,
    required this.enabled,
    required this.onWeekday,
    required this.onStart,
    required this.onEnd,
    required this.onRemove,
    super.key,
  });

  final int number;
  final AvailabilitySlotDraft slot;
  final bool enabled;
  final ValueChanged<int> onWeekday;
  final VoidCallback onStart, onEnd, onRemove;

  Widget _timeButton(
    BuildContext context, {
    required String label,
    required int? minute,
    required VoidCallback onPressed,
  }) {
    final value = minute == null
        ? '--:--'
        : AvailabilitySlot.formatMinute(minute);
    return Semantics(
      button: true,
      label:
          '$label, período $number: '
          '${minute == null ? 'não escolhido' : value}',
      excludeSemantics: true,
      child: OutlinedButton.icon(
        key: ValueKey('${label == 'De' ? 'de' : 'ate'}-$number'),
        onPressed: enabled ? onPressed : null,
        icon: const Icon(Icons.schedule_rounded, size: 18),
        label: Text('$label  $value'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Período $number',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'Remover período $number',
                onPressed: enabled ? onRemove : null,
                icon: const Icon(Icons.delete_outline_rounded),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: DropdownButtonFormField<int>(
              // A chave inclui o valor: após remover um período, os cartões
              // seguintes mudam de índice e o seletor precisa refletir o dia certo.
              key: ValueKey('dia-$number-${slot.weekday}'),
              initialValue: slot.weekday,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Dia'),
              items: [
                for (final entry in AvailabilitySlot.weekdayNames.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: enabled
                  ? (day) {
                      if (day != null) onWeekday(day);
                    }
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              _timeButton(
                context,
                label: 'De',
                minute: slot.startMinute,
                onPressed: onStart,
              ),
              _timeButton(
                context,
                label: 'Até',
                minute: slot.endMinute,
                onPressed: onEnd,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
