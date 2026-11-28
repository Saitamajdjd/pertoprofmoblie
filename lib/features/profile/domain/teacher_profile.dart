import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/firestore/firestore_schema.dart';
import '../../../core/text/search_normalizer.dart';
import '../../search/domain/price_band.dart';
import 'availability_slot.dart';
import 'user_profile.dart';

enum TeachingMode {
  inPerson('Presencial'),
  online('Online'),
  both('Presencial e online');

  const TeachingMode(this.label);
  final String label;
}

class TeacherProfile {
  const TeacherProfile({
    required this.userId,
    required this.publicName,
    required this.subjects,
    required this.education,
    required this.qualifications,
    required this.bio,
    required this.hourlyRate,
    required this.teachingMode,
    required this.availability,
    required this.city,
    required this.state,
    this.availabilitySlots = const [],
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.active = true,
    this.hasSearchFields = true,
    this.createdAt,
    this.updatedAt,
  });
  final String userId,
      publicName,
      education,
      qualifications,
      bio,
      availability,
      city,
      state;
  final List<String> subjects;

  /// Períodos estruturados (Etapa B). Vazio em perfis antigos, que só têm o
  /// texto livre em [availability]; esse texto nunca é convertido automaticamente.
  final List<AvailabilitySlot> availabilitySlots;
  final double hourlyRate, ratingAverage;
  final int ratingCount;
  final TeachingMode teachingMode;

  /// `false` quando o professor pausou o perfil: ele deixa de aparecer na busca.
  final bool active;

  /// `false` em perfis criados antes da busca real (sem `searchKeys`).
  final bool hasSearchFields;
  final DateTime? createdAt, updatedAt;

  factory TeacherProfile.fromMap(Map<String, dynamic> data) => TeacherProfile(
    userId: data[TeacherFields.userId] as String,
    publicName: data[TeacherFields.publicName] as String,
    subjects: List<String>.from(data[TeacherFields.subjects] as List),
    education: data[TeacherFields.education] as String,
    qualifications: data[TeacherFields.qualifications] as String,
    bio: data[TeacherFields.bio] as String,
    hourlyRate: (data[TeacherFields.hourlyRate] as num).toDouble(),
    teachingMode: TeachingMode.values.byName(
      data[TeacherFields.teachingMode] as String,
    ),
    availability: data[TeacherFields.availability] as String,
    availabilitySlots: AvailabilitySlot.parseList(
      data[TeacherFields.availabilitySlots],
    ),
    city: data[CommonFields.city] as String,
    state: data[CommonFields.state] as String,
    ratingAverage: (data[TeacherFields.ratingAverage] as num).toDouble(),
    ratingCount: (data[TeacherFields.ratingCount] as num).toInt(),
    active: data[TeacherFields.active] as bool? ?? true,
    hasSearchFields: data[TeacherFields.searchKeys] is List,
    createdAt: (data[CommonFields.createdAt] as Timestamp?)?.toDate(),
    updatedAt: (data[CommonFields.updatedAt] as Timestamp?)?.toDate(),
  );

  /// Perfil anterior à disponibilidade estruturada: exibe o texto livre.
  bool get hasLegacyAvailability => availabilitySlots.isEmpty;

  String get cityNorm => normalizeKey(city);
  PriceBand get priceBand => PriceBand.of(hourlyRate);

  /// Tokens `localidade|matéria` usados pela busca. A ordem é conferida pelas
  /// regras: primeiro os três tokens `*` (qualquer matéria), depois três por matéria.
  List<String> get searchKeys => [
    for (final subject in ['*', ...subjects.map(normalizeKey)]) ...[
      'br|$subject',
      'uf:$state|$subject',
      'cidade:$state:$cityNorm|$subject',
    ],
  ];

  /// Campos derivados gravados junto com os dados editáveis.
  Map<String, dynamic> searchFields() => {
    TeacherFields.cityNorm: cityNorm,
    TeacherFields.searchKeys: searchKeys,
    TeacherFields.priceBand: priceBand.key,
  };

  Map<String, dynamic> editableMap() => {
    TeacherFields.publicName: publicName,
    TeacherFields.subjects: subjects,
    TeacherFields.education: education,
    TeacherFields.qualifications: qualifications,
    TeacherFields.bio: bio,
    TeacherFields.hourlyRate: hourlyRate,
    TeacherFields.teachingMode: teachingMode.name,
    TeacherFields.availability: availability,
    // Sem períodos, o campo não é escrito: o texto antigo é preservado.
    if (availabilitySlots.isNotEmpty)
      TeacherFields.availabilitySlots: [
        for (final slot in [...availabilitySlots]..sort()) slot.toMap(),
      ],
    CommonFields.city: city,
    CommonFields.state: state,
    ...searchFields(),
  };

  String get initials => publicName
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((word) => word.isEmpty ? '' : word[0])
      .join()
      .toUpperCase();
}

class ProfileBundle {
  const ProfileBundle(this.user, this.teacher);
  final UserProfile user;
  final TeacherProfile? teacher;
}
