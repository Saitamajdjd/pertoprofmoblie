import '../../../core/text/search_normalizer.dart';

/// Moderação local de comentários (avaliações). Sem Cloud Functions não há
/// moderação automática no servidor: este filtro barra os casos evidentes e as
/// denúncias (coleção `reports`) cobrem o restante, analisadas pela equipe no
/// console do Firebase.
///
/// A lista é propositalmente curta e deve ser ampliada pela moderação.
const blockedTerms = [
  'idiota',
  'imbecil',
  'otario',
  'burro',
  'burra',
  'retardado',
  'retardada',
  'vagabundo',
  'vagabunda',
  'lixo',
  'nojento',
  'nojenta',
  'babaca',
  'cretino',
  'cretina',
  'vou te pegar',
  'vou te matar',
  'ameaca',
];

final _email = RegExp(r'[^\s@]+@[^\s@]+\.[^\s@]+');
final _phone = RegExp(r'(\+?\d[\d\s().-]{7,}\d)');
final _link = RegExp(r'(https?://|www\.)', caseSensitive: false);

/// `null` quando o comentário pode ser publicado; caso contrário, o motivo.
String? validateComment(String text, {int max = 1000}) {
  final value = text.trim();
  if (value.length > max) return 'Use no máximo $max caracteres.';
  if (value.isEmpty) return null;
  if (_email.hasMatch(value) ||
      _phone.hasMatch(value) ||
      _link.hasMatch(value)) {
    return 'Não inclua e-mail, telefone, links ou outros dados de contato.';
  }
  final normalized =
      ' ${normalizeKey(value).replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')} ';
  for (final term in blockedTerms) {
    if (normalized.contains(' $term ')) {
      return 'Revise o comentário: ele contém termos ofensivos ou ameaçadores.';
    }
  }
  return null;
}
