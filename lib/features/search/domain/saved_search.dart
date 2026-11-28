import 'price_band.dart';
import 'teacher_search_filters.dart';

/// Busca salva pelo aluno (guardada só no aparelho). [knownTeacherIds] são
/// os professores já vistos nessa busca: os que surgirem depois aparecem
/// como "novos".
class SavedSearch {
  const SavedSearch({
    required this.id,
    required this.name,
    required this.filters,
    this.knownTeacherIds = const {},
    this.newTeacherIds = const {},
    this.checkedAt,
  });

  final String id, name;
  final TeacherSearchFilters filters;
  final Set<String> knownTeacherIds;

  /// Professores compatíveis que surgiram desde a última vez que o aluno
  /// abriu esta busca.
  final Set<String> newTeacherIds;
  final DateTime? checkedAt;

  static const maxSaved = 10;

  SavedSearch copyWith({
    String? name,
    TeacherSearchFilters? filters,
    Set<String>? knownTeacherIds,
    Set<String>? newTeacherIds,
    DateTime? checkedAt,
  }) => SavedSearch(
    id: id,
    name: name ?? this.name,
    filters: filters ?? this.filters,
    knownTeacherIds: knownTeacherIds ?? this.knownTeacherIds,
    newTeacherIds: newTeacherIds ?? this.newTeacherIds,
    checkedAt: checkedAt ?? this.checkedAt,
  );

  /// Nome sugerido: "Matemática · Online · Salvador · BA".
  static String suggestedName(TeacherSearchFilters f) => [
    if (f.subject.isNotEmpty) f.subject,
    if (f.mode != ModeFilter.any) f.mode.label,
    f.locationLabel,
  ].join(' · ');

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'scope': filters.scope.name,
    'state': filters.state,
    'city': filters.city,
    'subject': filters.subject,
    'mode': filters.mode.name,
    'priceBands': [for (final b in filters.priceBands) b.name],
    'sort': filters.sort.name,
    'known': knownTeacherIds.toList(),
    'new': newTeacherIds.toList(),
    'checkedAt': checkedAt?.millisecondsSinceEpoch,
  };

  /// Leitura defensiva: dados inválidos no aparelho são ignorados.
  static SavedSearch? tryParse(Object? raw) {
    if (raw is! Map) return null;
    try {
      T byName<T extends Enum>(List<T> values, Object? name, T fallback) =>
          values.asNameMap()[name] ?? fallback;
      final checked = raw['checkedAt'];
      return SavedSearch(
        id: raw['id'] as String,
        name: raw['name'] as String,
        filters: TeacherSearchFilters(
          scope: byName(SearchScope.values, raw['scope'], SearchScope.city),
          state: raw['state'] as String,
          city: raw['city'] as String,
          subject: raw['subject'] as String? ?? '',
          mode: byName(ModeFilter.values, raw['mode'], ModeFilter.any),
          priceBands: {
            for (final b in (raw['priceBands'] as List? ?? const []))
              ?PriceBand.values.asNameMap()[b],
          },
          sort: byName(SearchSort.values, raw['sort'], SearchSort.rating),
        ),
        knownTeacherIds: {
          ...(raw['known'] as List? ?? const []).cast<String>(),
        },
        newTeacherIds: {...(raw['new'] as List? ?? const []).cast<String>()},
        checkedAt: checked is int
            ? DateTime.fromMillisecondsSinceEpoch(checked)
            : null,
      );
    } on Object {
      return null;
    }
  }
}
