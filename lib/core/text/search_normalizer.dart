/// As regras do Firestore conferem que a chave tem o mesmo tamanho do texto
/// exibido; cada acento deve virar exatamente um caractere.
library;

const _accents = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a', 'å': 'a', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', //
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o', //
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', //
  'ç': 'c', 'ñ': 'n',
};

final _spaces = RegExp(r'\s+');

String cleanText(String value) => value.replaceAll(_spaces, ' ').trim();

String normalizeKey(String value) {
  final buffer = StringBuffer();
  for (final char in cleanText(value).toLowerCase().split('')) {
    buffer.write(_accents[char] ?? char);
  }
  return buffer.toString();
}
