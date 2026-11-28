String formatCurrency(double value) {
  final parts = value.toStringAsFixed(2).split('.');
  final digits = parts[0].replaceFirst('-', '');
  final grouped = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) grouped.write('.');
    grouped.write(digits[i]);
  }
  return 'R\$ ${value < 0 ? '-' : ''}$grouped,${parts[1]}';
}

String formatRating(double value) =>
    value.toStringAsFixed(1).replaceAll('.', ',');

String ratingSummary(double average, int count) => count == 0
    ? 'Ainda sem avaliações'
    : '${formatRating(average)} · $count ${count == 1 ? 'avaliação' : 'avaliações'}';

const _months = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', //
  'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];
const _weekdays = [
  'segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', //
  'sexta-feira', 'sábado', 'domingo',
];

String _two(int value) => value.toString().padLeft(2, '0');

String formatDate(DateTime date) =>
    '${_two(date.day)}/${_two(date.month)}/${date.year}';

String formatTime(DateTime date) => '${_two(date.hour)}:${_two(date.minute)}';

String formatDateTime(DateTime date) =>
    '${formatDate(date)} às ${formatTime(date)}';

String formatLongDate(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${date.day} de ${_months[date.month - 1]} '
    'de ${date.year}';

String formatMessageTime(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final sameDay =
      date.year == today.year &&
      date.month == today.month &&
      date.day == today.day;
  return sameDay ? formatTime(date) : '${formatDate(date)} ${formatTime(date)}';
}
