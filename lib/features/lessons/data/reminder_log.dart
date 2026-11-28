import 'package:shared_preferences/shared_preferences.dart';

/// Lembretes já exibidos neste aparelho (evita repetir o mesmo aviso ao
/// reabrir o app). Guarda só chaves técnicas, sem nomes nem horários legíveis.
abstract interface class ReminderLog {
  Future<Set<String>> load();
  Future<void> save(Set<String> keys);
}

class SharedPreferencesReminderLog implements ReminderLog {
  static const _key = 'lessons.remindersShown';

  @override
  Future<Set<String>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (prefs.getStringList(_key) ?? const []).toSet();
    } on Object {
      return <String>{};
    }
  }

  @override
  Future<void> save(Set<String> keys) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, keys.toList());
    } on Object {
      // Sem armazenamento: o aviso vale nesta sessão e pode repetir depois.
    }
  }
}

class MemoryReminderLog implements ReminderLog {
  Set<String> saved = {};
  int saves = 0;

  @override
  Future<Set<String>> load() async => {...saved};

  @override
  Future<void> save(Set<String> keys) async {
    saved = {...keys};
    saves++;
  }
}

/// Chaves de aulas que começaram há mais de 2 dias não precisam ser lembradas.
Set<String> pruneReminderKeys(Set<String> keys, DateTime now) {
  final limit = now.subtract(const Duration(days: 2)).millisecondsSinceEpoch;
  return {
    for (final key in keys)
      if ((_startMillis(key) ?? limit) >= limit) key,
  };
}

int? _startMillis(String key) {
  final at = key.lastIndexOf('@');
  final colon = key.lastIndexOf(':');
  if (at < 0 || colon < at) return null;
  return int.tryParse(key.substring(at + 1, colon));
}
