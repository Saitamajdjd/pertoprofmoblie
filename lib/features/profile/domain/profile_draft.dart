import '../../../core/errors/app_failure.dart';
import '../../../core/validation/form_validators.dart';
import 'availability_slot.dart';
import 'teacher_profile.dart';
import 'user_role.dart';

class ProfileDraft {
  const ProfileDraft({
    required this.fullName,
    required this.city,
    required this.state,
    required this.role,
    this.teacher,
    required this.acceptedTerms,
  });
  final String fullName, city, state;
  final UserRole role;
  final TeacherProfile? teacher;
  final bool acceptedTerms;

  void validate({bool requireTerms = true}) {
    final errors = [
      FormValidators.fullName(fullName),
      FormValidators.requiredText(city, max: 100),
      FormValidators.state(state),
    ];
    if (requireTerms && !acceptedTerms) {
      errors.add('É necessário aceitar os termos e a política de privacidade.');
    }
    if (role == UserRole.teacher) {
      final t = teacher;
      if (t == null) throw const AppFailure('Complete os dados profissionais.');
      errors.addAll([
        FormValidators.fullName(t.publicName),
        FormValidators.subjects(t.subjects.join(',')),
        FormValidators.requiredText(t.education, max: 500),
        FormValidators.requiredText(t.qualifications, max: 1000),
        FormValidators.requiredText(t.bio, min: 30, max: 2000),
        FormValidators.requiredText(t.availability, max: 500),
      ]);
      if (t.availabilitySlots.isNotEmpty) {
        errors.add(
          validateAvailability(
            t.availabilitySlots.map(AvailabilitySlotDraft.from).toList(),
            required: true,
          ),
        );
      }
      if (!t.hourlyRate.isFinite || t.hourlyRate <= 0 || t.hourlyRate > 10000) {
        errors.add('Informe um valor de hora-aula válido.');
      }
      if (t.city != city || t.state != state) {
        throw const AppFailure('Confira a localização do perfil.');
      }
    }
    final invalid = errors.whereType<String>();
    if (invalid.isNotEmpty) throw AppFailure(invalid.first);
  }
}
