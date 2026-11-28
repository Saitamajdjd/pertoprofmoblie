import '../../../core/text/search_normalizer.dart';
import '../../profile/domain/teacher_profile.dart';
import 'price_band.dart';

/// Abrangência geográfica da busca.
enum SearchScope {
  city('Minha cidade'),
  state('Meu estado'),
  country('Todo o Brasil');

  const SearchScope(this.label);
  final String label;
}

enum SearchSort {
  rating('Melhor avaliação'),
  priceAsc('Menor preço'),
  priceDesc('Maior preço');

  const SearchSort(this.label);
  final String label;
}

/// Modalidade pedida pelo aluno. `both` no perfil atende as duas.
enum ModeFilter {
  any('Qualquer'),
  inPerson('Presencial'),
  online('Online');

  const ModeFilter(this.label);
  final String label;

  /// Valores de `teachers.teachingMode` aceitos para esta escolha.
  List<String>? get teachingModes => switch (this) {
    ModeFilter.any => null,
    ModeFilter.inPerson => [TeachingMode.inPerson.name, TeachingMode.both.name],
    ModeFilter.online => [TeachingMode.online.name, TeachingMode.both.name],
  };
}

class TeacherSearchFilters {
  const TeacherSearchFilters({
    required this.state,
    required this.city,
    this.scope = SearchScope.city,
    this.subject = '',
    this.mode = ModeFilter.any,
    this.priceBands = const {},
    this.sort = SearchSort.rating,
  });

  final SearchScope scope;
  final String state, city, subject;
  final ModeFilter mode;

  /// Vazio = qualquer preço.
  final Set<PriceBand> priceBands;
  final SearchSort sort;

  String get subjectKey => normalizeKey(subject);

  /// Token consultado com `array-contains` em `teachers.searchKeys`.
  String get searchKey {
    final subjectPart = subjectKey.isEmpty ? '*' : subjectKey;
    return switch (scope) {
      SearchScope.country => 'br|$subjectPart',
      SearchScope.state => 'uf:$state|$subjectPart',
      SearchScope.city => 'cidade:$state:${normalizeKey(city)}|$subjectPart',
    };
  }

  /// Chaves de `priceBand` para `whereIn`, ou `null` quando não há filtro.
  List<String>? get priceBandKeys =>
      priceBands.isEmpty || priceBands.length == PriceBand.values.length
      ? null
      : (PriceBand.values
            .where(priceBands.contains)
            .map((b) => b.key)
            .toList());

  /// Busca complementar: quem dá aula online (inclusive "presencial e online")
  /// em todo o Brasil, com a mesma matéria, preço e ordenação. `null` quando a
  /// busca já é nacional ou o aluno pediu apenas aulas presenciais.
  TeacherSearchFilters? get onlineElsewhere =>
      scope == SearchScope.country || mode == ModeFilter.inPerson
      ? null
      : copyWith(scope: SearchScope.country, mode: ModeFilter.online);

  /// O professor está dentro da região desta busca (já aparece nos
  /// resultados principais, então não se repete na seção online).
  bool covers(TeacherProfile teacher) => switch (scope) {
    SearchScope.country => true,
    SearchScope.state => teacher.state == state,
    SearchScope.city =>
      teacher.state == state &&
          normalizeKey(teacher.city) == normalizeKey(city),
  };

  bool get hasRefinements =>
      subjectKey.isNotEmpty ||
      mode != ModeFilter.any ||
      priceBandKeys != null ||
      sort != SearchSort.rating;

  String get locationLabel => switch (scope) {
    SearchScope.country => 'todo o Brasil',
    SearchScope.state => state,
    SearchScope.city => '$city · $state',
  };

  TeacherSearchFilters copyWith({
    SearchScope? scope,
    String? state,
    String? city,
    String? subject,
    ModeFilter? mode,
    Set<PriceBand>? priceBands,
    SearchSort? sort,
  }) => TeacherSearchFilters(
    scope: scope ?? this.scope,
    state: state ?? this.state,
    city: city ?? this.city,
    subject: subject ?? this.subject,
    mode: mode ?? this.mode,
    priceBands: priceBands ?? this.priceBands,
    sort: sort ?? this.sort,
  );

  @override
  bool operator ==(Object other) =>
      other is TeacherSearchFilters &&
      other.scope == scope &&
      other.state == state &&
      other.city == city &&
      other.subjectKey == subjectKey &&
      other.mode == mode &&
      other.priceBands.length == priceBands.length &&
      other.priceBands.containsAll(priceBands) &&
      other.sort == sort;

  @override
  int get hashCode => Object.hash(
    scope,
    state,
    city,
    subjectKey,
    mode,
    Object.hashAllUnordered(priceBands),
    sort,
  );
}

/// Uma página de resultados. [cursor] é opaco para a UI (DocumentSnapshot).
class TeacherSearchPage {
  const TeacherSearchPage({
    required this.teachers,
    required this.cursor,
    required this.hasMore,
  });
  final List<TeacherProfile> teachers;
  final Object? cursor;
  final bool hasMore;
}
