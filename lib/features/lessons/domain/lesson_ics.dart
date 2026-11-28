import '../../profile/domain/teacher_profile.dart';
import 'lesson.dart';

/// Arquivo de calendário (.ics, RFC 5545) de uma aula, para importar em
/// qualquer agenda do celular ou computador, sem depender do Google Agenda.
/// Horários em UTC (sufixo Z): cada agenda converte para o fuso do aparelho.
String buildLessonIcs(Lesson lesson, {DateTime? now}) {
  String utc(DateTime t) {
    final u = t.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}T'
        '${two(u.hour)}${two(u.minute)}${two(u.second)}Z';
  }

  final online = lesson.mode == TeachingMode.online;
  final url = lesson.meetingUrl;
  final description = [
    '${lesson.otherRole}: ${lesson.otherName}',
    if (lesson.mode != null) 'Modalidade: ${lesson.mode!.label}',
    if (url != null) 'Link da reunião: $url',
    if (lesson.proposal.note.isNotEmpty) 'Observação: ${lesson.proposal.note}',
    'Combinado pelo PertoProf.',
  ].join('\n');
  final lines = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//PertoProf//Aulas//PT-BR',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
    'BEGIN:VEVENT',
    'UID:${lesson.id}@pertoprof',
    'DTSTAMP:${utc(now ?? DateTime.now())}',
    'DTSTART:${utc(lesson.startAt)}',
    'DTEND:${utc(lesson.endAt)}',
    'SUMMARY:${_escape('Aula PertoProf com ${lesson.otherName}')}',
    'DESCRIPTION:${_escape(description)}',
    if (url != null) ...[
      'URL:${_escape(url)}',
      if (online) 'LOCATION:${_escape(url)}',
    ],
    'STATUS:CONFIRMED',
    'BEGIN:VALARM',
    'ACTION:DISPLAY',
    'DESCRIPTION:${_escape('Aula em 30 minutos')}',
    'TRIGGER:-PT30M',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
  ];
  // Linhas terminadas em CRLF e dobradas em 75 caracteres (RFC 5545 §3.1).
  return '${lines.map(_fold).join('\r\n')}\r\n';
}

String _escape(String value) => value
    .replaceAll(r'\', r'\\')
    .replaceAll(';', r'\;')
    .replaceAll(',', r'\,')
    .replaceAll('\n', r'\n');

String _fold(String line) {
  if (line.length <= 75) return line;
  final parts = <String>[];
  var rest = line;
  while (rest.length > 75) {
    parts.add(rest.substring(0, 75));
    rest = rest.substring(75);
  }
  parts.add(rest);
  return parts.join('\r\n ');
}
