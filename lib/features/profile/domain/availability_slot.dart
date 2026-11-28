import '../../../core/firestore/firestore_schema.dart';

/// Período semanal de disponibilidade do professor, gravado em
/// `teachers.availabilitySlots` como `{weekday, startMinute, endMinute}`.
///
/// `weekday` segue a ISO 8601 / [DateTime.weekday] (1 = segunda, 7 = domingo).
/// Horários em minutos desde 00:00, o que evita ambiguidades de fuso e de texto.
class AvailabilitySlot implements Comparable<AvailabilitySlot> {
  const AvailabilitySlot({
    required this.weekday,
    required this.startMinute,
    required this.endMinute,
  });

  final int weekday, startMinute, endMinute;

  /// As regras do Firestore limitam a lista a 20 itens.
  static const maxSlots = 20;

  static const weekdayNames = {
    DateTime.monday: 'Segunda-feira',
    DateTime.tuesday: 'Terça-feira',
    DateTime.wednesday: 'Quarta-feira',
    DateTime.thursday: 'Quinta-feira',
    DateTime.friday: 'Sexta-feira',
    DateTime.saturday: 'Sábado',
    DateTime.sunday: 'Domingo',
  };

  static const weekdayShortNames = {
    DateTime.monday: 'Seg',
    DateTime.tuesday: 'Ter',
    DateTime.wednesday: 'Qua',
    DateTime.thursday: 'Qui',
    DateTime.friday: 'Sex',
    DateTime.saturday: 'Sáb',
    DateTime.sunday: 'Dom',
  };

  bool get isValid =>
      weekday >= 1 &&
      weekday <= 7 &&
      startMinute >= 0 &&
      endMinute <= 24 * 60 &&
      startMinute < endMinute;

  String get weekdayName => weekdayNames[weekday]!;
  String get startLabel => formatMinute(startMinute);
  String get endLabel => formatMinute(endMinute);

  /// `Seg 08:00–12:00`
  String get shortLabel =>
      '${weekdayShortNames[weekday]} $startLabel–$endLabel';

  bool overlaps(AvailabilitySlot other) =>
      weekday == other.weekday &&
      startMinute < other.endMinute &&
      other.startMinute < endMinute;

  Map<String, dynamic> toMap() => {
    AvailabilityFields.weekday: weekday,
    AvailabilityFields.startMinute: startMinute,
    AvailabilityFields.endMinute: endMinute,
  };

  /// Leitura defensiva: dados malformados (por exemplo, escritos por um
  /// cliente adulterado, já que as regras só limitam o tamanho da lista)
  /// são ignorados em vez de derrubar o perfil inteiro.
  static AvailabilitySlot? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final weekday = raw[AvailabilityFields.weekday];
    final start = raw[AvailabilityFields.startMinute];
    final end = raw[AvailabilityFields.endMinute];
    if (weekday is! int || start is! int || end is! int) return null;
    final slot = AvailabilitySlot(
      weekday: weekday,
      startMinute: start,
      endMinute: end,
    );
    return slot.isValid ? slot : null;
  }

  static List<AvailabilitySlot> parseList(Object? raw) {
    if (raw is! List) return const [];
    return raw.map(tryParse).whereType<AvailabilitySlot>().toList()..sort();
  }

  /// Resumo legível gravado em `availability` (compatível com versões antigas
  /// do app, que exibem esse texto). Com 20 períodos fica abaixo de 500 caracteres.
  static String summarize(List<AvailabilitySlot> slots) =>
      ([...slots]..sort()).map((s) => s.shortLabel).join('; ');

  static String formatMinute(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:'
      '${(minute % 60).toString().padLeft(2, '0')}';

  @override
  int compareTo(AvailabilitySlot other) {
    if (weekday != other.weekday) return weekday.compareTo(other.weekday);
    if (startMinute != other.startMinute) {
      return startMinute.compareTo(other.startMinute);
    }
    return endMinute.compareTo(other.endMinute);
  }

  @override
  bool operator ==(Object other) =>
      other is AvailabilitySlot &&
      other.weekday == weekday &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute;

  @override
  int get hashCode => Object.hash(weekday, startMinute, endMinute);
}

/// Período em edição: campos podem estar vazios até o professor escolher.
class AvailabilitySlotDraft {
  const AvailabilitySlotDraft({this.weekday, this.startMinute, this.endMinute});
  final int? weekday, startMinute, endMinute;

  factory AvailabilitySlotDraft.from(AvailabilitySlot slot) =>
      AvailabilitySlotDraft(
        weekday: slot.weekday,
        startMinute: slot.startMinute,
        endMinute: slot.endMinute,
      );

  AvailabilitySlotDraft copyWith({
    int? weekday,
    int? startMinute,
    int? endMinute,
  }) => AvailabilitySlotDraft(
    weekday: weekday ?? this.weekday,
    startMinute: startMinute ?? this.startMinute,
    endMinute: endMinute ?? this.endMinute,
  );

  AvailabilitySlot? get complete =>
      weekday == null || startMinute == null || endMinute == null
      ? null
      : AvailabilitySlot(
          weekday: weekday!,
          startMinute: startMinute!,
          endMinute: endMinute!,
        );
}

/// Valida a lista em edição. Retorna a primeira mensagem de erro, ou `null`.
/// [required] exige pelo menos um período.
String? validateAvailability(
  List<AvailabilitySlotDraft> drafts, {
  required bool required,
}) {
  if (drafts.isEmpty) {
    return required
        ? 'Adicione pelo menos um período de disponibilidade.'
        : null;
  }
  if (drafts.length > AvailabilitySlot.maxSlots) {
    return 'Cadastre no máximo ${AvailabilitySlot.maxSlots} períodos.';
  }
  final slots = <AvailabilitySlot>[];
  for (var i = 0; i < drafts.length; i++) {
    final number = i + 1;
    final draft = drafts[i];
    if (draft.weekday == null) return 'Escolha o dia do período $number.';
    if (draft.startMinute == null) {
      return 'Escolha o horário “De” do período $number.';
    }
    if (draft.endMinute == null) {
      return 'Escolha o horário “Até” do período $number.';
    }
    final slot = draft.complete!;
    if (slot.endMinute <= slot.startMinute) {
      return 'No período $number, o horário “Até” precisa ser depois de “De”.';
    }
    for (var j = 0; j < slots.length; j++) {
      if (slots[j] == slot) {
        return 'Os períodos ${j + 1} e $number são iguais. Remova um deles.';
      }
      if (slots[j].overlaps(slot)) {
        return 'Os períodos ${j + 1} e $number se sobrepõem '
            '(${slot.weekdayName.toLowerCase()}). Ajuste os horários.';
      }
    }
    slots.add(slot);
  }
  return null;
}
