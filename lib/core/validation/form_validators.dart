abstract final class FormValidators {
  static const states = [
    'AC',
    'AL',
    'AP',
    'AM',
    'BA',
    'CE',
    'DF',
    'ES',
    'GO',
    'MA',
    'MT',
    'MS',
    'MG',
    'PA',
    'PB',
    'PR',
    'PE',
    'PI',
    'RJ',
    'RN',
    'RS',
    'RO',
    'RR',
    'SC',
    'SP',
    'SE',
    'TO',
  ];

  static String? requiredText(String? value, {int min = 2, int max = 120}) {
    final text = value?.trim() ?? '';
    if (text.length < min) return 'Preencha com pelo menos $min caracteres.';
    if (text.length > max) return 'Use no máximo $max caracteres.';
    return null;
  }

  static String? fullName(String? value) {
    final error = requiredText(value);
    if (error != null) return error;
    if (value!.trim().split(RegExp(r'\s+')).length < 2) {
      return 'Informe seu nome e sobrenome.';
    }
    return null;
  }

  static String? email(String? value) {
    final email = value?.trim() ?? '';
    if (email.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      return 'Informe um e-mail válido.';
    }
    return null;
  }

  static String? password(String? value) {
    if ((value?.length ?? 0) < 8) return 'Use pelo menos 8 caracteres.';
    if (value!.length > 128) return 'Use no máximo 128 caracteres.';
    return null;
  }

  static String? confirmPassword(String? value, String password) =>
      value == password ? null : 'As senhas precisam ser iguais.';

  static String? state(String? value) =>
      states.contains(value) ? null : 'Selecione seu estado.';

  static double? parseRate(String value) {
    final text = value.trim();
    if (!RegExp(r'^\d{1,5}([,.]\d{1,2})?$').hasMatch(text)) return null;
    final number = double.tryParse(text.replaceAll(',', '.'));
    return number != null && number.isFinite && number > 0 && number <= 10000
        ? number
        : null;
  }

  static String? hourlyRate(String? value) => parseRate(value ?? '') == null
      ? 'Informe um valor entre R\$ 0,01 e R\$ 10.000,00.'
      : null;

  static List<String> parseSubjects(String value) => value
      .split(',')
      .map((item) => item.replaceAll(RegExp(r'\s+'), ' ').trim())
      .where((s) => s.isNotEmpty)
      .toSet()
      .toList();

  static String? subjects(String? value) {
    final items = parseSubjects(value ?? '');
    if (items.isEmpty ||
        items.length > 10 ||
        items.any((s) => s.length < 2 || s.length > 60)) {
      return 'Informe de 1 a 10 matérias, com 2 a 60 caracteres cada.';
    }
    return null;
  }
}
