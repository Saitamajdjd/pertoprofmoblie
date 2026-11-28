import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/text/search_normalizer.dart';
import '../../../core/validation/form_validators.dart';
import '../../../shared/widgets/page_body.dart';
import '../../../shared/widgets/form_field_label.dart';
import '../../auth/application/auth_providers.dart';
import '../../auth/presentation/widgets/auth_feedback.dart';
import '../../auth/presentation/widgets/password_field.dart';
import '../../location/presentation/state_city_fields.dart';
import '../domain/availability_slot.dart';
import '../domain/profile_draft.dart';
import '../domain/teacher_profile.dart';
import '../domain/user_role.dart';
import '../../legal/domain/legal_documents.dart';
import '../../legal/presentation/legal_document_screen.dart';
import 'widgets/availability_editor.dart';

/// Shares validation and fields between signup, interrupted signup and editing.
class ProfileFormScreen extends ConsumerStatefulWidget {
  const ProfileFormScreen({
    this.role,
    this.profile,
    this.completion = false,
    super.key,
  });
  final UserRole? role;
  final ProfileBundle? profile;
  final bool completion;
  bool get editing => profile != null && !completion;
  @override
  ConsumerState<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends ConsumerState<ProfileFormScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(),
      _email = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController(),
      _publicName = TextEditingController(),
      _subjects = TextEditingController(),
      _education = TextEditingController(),
      _qualifications = TextEditingController(),
      _bio = TextEditingController(),
      _rate = TextEditingController();
  UserRole? _role;
  String? _state, _city;
  List<AvailabilitySlotDraft> _slots = [];

  /// Texto livre de perfis antigos sem períodos estruturados (preservado).
  String? _legacyAvailability;
  TeachingMode _mode = TeachingMode.both;
  bool _accepted = false;
  int _step = 0;

  @override
  void initState() {
    super.initState();
    final user = widget.profile?.user;
    final teacher = widget.profile?.teacher;
    _role = user?.role ?? widget.role;
    _name.text = user?.fullName ?? '';
    _email.text =
        user?.email ??
        ref.read(authRepositoryProvider).currentIdentity?.email ??
        '';
    _city = user?.city;
    _state = user?.state;
    _publicName.text = teacher?.publicName ?? user?.fullName ?? '';
    _subjects.text = teacher?.subjects.join(', ') ?? '';
    _education.text = teacher?.education ?? '';
    _qualifications.text = teacher?.qualifications ?? '';
    _bio.text = teacher?.bio ?? '';
    _rate.text =
        teacher?.hourlyRate.toStringAsFixed(2).replaceAll('.', ',') ?? '';
    _slots = [
      for (final slot
          in teacher?.availabilitySlots ?? const <AvailabilitySlot>[])
        AvailabilitySlotDraft.from(slot),
    ];
    if (teacher != null && teacher.hasLegacyAvailability) {
      _legacyAvailability = teacher.availability;
    }
    _mode = teacher?.teachingMode ?? TeachingMode.both;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _email,
      _password,
      _confirm,
      _publicName,
      _subjects,
      _education,
      _qualifications,
      _bio,
      _rate,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    FormFieldValidator<String>? validator,
    int maxLines = 1,
    TextInputType? keyboard,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: FormFieldLabel(
      label: label,
      child: TextFormField(
        key: ValueKey(label),
        controller: controller,
        validator: validator ?? (value) => FormValidators.requiredText(value),
        maxLines: maxLines,
        keyboardType: keyboard,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(),
      ),
    ),
  );

  Future<void> _submit() async {
    if (!_form.currentState!.validate() || _role == null) return;
    if (_role == UserRole.teacher && _step == 0 && !widget.editing) {
      setState(() {
        _step = 1;
        if (_publicName.text.isEmpty) _publicName.text = _name.text.trim();
      });
      return;
    }
    if (!widget.editing && !_accepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Leia e aceite os termos e a política de privacidade.'),
        ),
      );
      return;
    }
    final identity = ref.read(authRepositoryProvider).currentIdentity;
    final city = cleanText(_city ?? '');
    final slots = [
      for (final draft in _slots)
        if (draft.complete != null) draft.complete!,
    ]..sort();
    final teacher = _role == UserRole.teacher
        ? TeacherProfile(
            userId: identity?.uid ?? '',
            publicName: _publicName.text.trim(),
            subjects: FormValidators.parseSubjects(_subjects.text),
            education: _education.text.trim(),
            qualifications: _qualifications.text.trim(),
            bio: _bio.text.trim(),
            hourlyRate: FormValidators.parseRate(_rate.text) ?? 0,
            teachingMode: _mode,
            // Sem períodos (perfil antigo), o texto anterior é mantido.
            availability: slots.isEmpty
                ? (_legacyAvailability ?? '')
                : AvailabilitySlot.summarize(slots),
            availabilitySlots: slots,
            city: city,
            state: _state!,
          )
        : null;
    final draft = ProfileDraft(
      fullName: _name.text.trim(),
      city: city,
      state: _state!,
      role: _role!,
      teacher: teacher,
      acceptedTerms: _accepted,
    );
    final controller = ref.read(authControllerProvider.notifier);
    if (widget.editing) {
      await controller.saveProfile(draft);
    } else {
      // Passwords are held only by the form and are cleared after submission.
      final password = _password.text;
      _password.clear();
      _confirm.clear();
      await controller.register(_email.text.trim(), password, draft);
    }
  }

  @override
  Widget build(BuildContext context) {
    final professionalStep =
        _role == UserRole.teacher && (_step == 1 || widget.editing);
    final basicStep = _step == 0 || widget.editing;
    final busy = ref.watch(authControllerProvider).busy;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.editing
              ? 'Editar perfil'
              : widget.completion
              ? 'Concluir cadastro'
              : 'Criar conta',
        ),
      ),
      body: PageBody(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.editing) ...[
                CircleAvatar(
                  radius: 32,
                  child: Text(widget.profile!.user.initials),
                ),
                const SizedBox(height: 16),
                Text('Perfil de ${widget.profile!.user.role.label}'),
                const SizedBox(height: 16),
              ],
              if (widget.completion) ...[
                const Text(
                  'Seu acesso já existe. Complete o perfil para continuar com a mesma conta.',
                ),
                const SizedBox(height: 16),
              ],
              Text(
                widget.editing
                    ? 'Seu perfil, do seu jeito'
                    : professionalStep
                    ? 'Compartilhe seu conhecimento'
                    : 'Vamos nos conhecer',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              if (_role == UserRole.teacher && !widget.editing) ...[
                Text(
                  'Etapa ${_step + 1} de 2 • ${professionalStep ? 'Dados profissionais' : 'Dados pessoais'}',
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(value: (_step + 1) / 2),
              ],
              const SizedBox(height: 24),
              if (_role == null ||
                  (widget.completion && widget.profile == null)) ...[
                FormFieldLabel(
                  label: 'Tipo de perfil',
                  child: DropdownButtonFormField<UserRole>(
                    key: const ValueKey('Tipo de perfil'),
                    initialValue: _role,
                    isExpanded: true,
                    items: UserRole.values
                        .map(
                          (r) =>
                              DropdownMenuItem(value: r, child: Text(r.label)),
                        )
                        .toList(),
                    validator: (value) =>
                        value == null ? 'Escolha seu perfil.' : null,
                    onChanged: busy
                        ? null
                        : (value) => setState(() {
                            _role = value;
                            _step = 0;
                          }),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (basicStep) ...[
                _field(
                  'Nome completo',
                  _name,
                  validator: FormValidators.fullName,
                ),
                TextFormField(
                  key: const ValueKey('E-mail'),
                  controller: _email,
                  validator: FormValidators.email,
                  readOnly: widget.editing || widget.completion,
                  autocorrect: false,
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  decoration: InputDecoration(
                    labelText: 'E-mail',
                    helperMaxLines: 10,
                    helperText: widget.editing
                        ? 'O e-mail de acesso não é alterado por este formulário.'
                        : null,
                  ),
                ),
                const SizedBox(height: 16),
                if (!widget.editing && !widget.completion) ...[
                  PasswordField(
                    controller: _password,
                    label: 'Senha',
                    validator: FormValidators.password,
                    newPassword: true,
                  ),
                  const SizedBox(height: 16),
                  PasswordField(
                    controller: _confirm,
                    label: 'Confirmação de senha',
                    validator: (value) =>
                        FormValidators.confirmPassword(value, _password.text),
                    newPassword: true,
                  ),
                  const SizedBox(height: 16),
                ],
                StateCityFields(
                  state: _state,
                  city: _city,
                  enabled: !busy,
                  onChanged: (state, city) => setState(() {
                    _state = state;
                    _city = city;
                  }),
                ),
                const SizedBox(height: 24),
              ],
              if (professionalStep) ...[
                const Text(
                  'Estes dados compõem seu perfil profissional. Não informe contatos privados.',
                ),
                const SizedBox(height: 16),
                _field(
                  'Nome público',
                  _publicName,
                  validator: FormValidators.fullName,
                ),
                _field(
                  'Matérias (separadas por vírgula)',
                  _subjects,
                  validator: FormValidators.subjects,
                ),
                _field(
                  'Formação acadêmica',
                  _education,
                  validator: (v) => FormValidators.requiredText(v, max: 500),
                  maxLines: 2,
                ),
                _field(
                  'Qualificações',
                  _qualifications,
                  validator: (v) => FormValidators.requiredText(v, max: 1000),
                  maxLines: 3,
                ),
                _field(
                  'Descrição profissional',
                  _bio,
                  validator: (v) =>
                      FormValidators.requiredText(v, min: 30, max: 2000),
                  maxLines: 4,
                ),
                _field(
                  'Hora-aula (R\$)',
                  _rate,
                  validator: FormValidators.hourlyRate,
                  keyboard: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
                FormFieldLabel(
                  label: 'Modalidade de atendimento',
                  child: RadioGroup<TeachingMode>(
                    groupValue: _mode,
                    onChanged: (value) {
                      if (!busy && value != null) setState(() => _mode = value);
                    },
                    child: Column(
                      children: TeachingMode.values
                          .map(
                            (mode) => RadioListTile<TeachingMode>(
                              value: mode,
                              title: Text(mode.label),
                              contentPadding: EdgeInsets.zero,
                              enabled: !busy,
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                AvailabilityEditor(
                  slots: _slots,
                  enabled: !busy,
                  legacyText: _legacyAvailability,
                  // Perfis antigos podem manter o texto livre até cadastrarem períodos.
                  required: (_legacyAvailability ?? '').trim().length < 2,
                  onChanged: (slots) => setState(() => _slots = slots),
                ),
                const SizedBox(height: 16),
              ],
              if (!widget.editing &&
                  (_role != UserRole.teacher || professionalStep)) ...[
                CheckboxListTile(
                  value: _accepted,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text(
                    'Li e aceito os termos de uso e a política de privacidade.',
                  ),
                  onChanged: busy
                      ? null
                      : (value) => setState(() => _accepted = value ?? false),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: () =>
                          LegalDocumentScreen.open(context, termsOfUse),
                      child: const Text('Ler os Termos de Uso'),
                    ),
                    TextButton(
                      onPressed: () =>
                          LegalDocumentScreen.open(context, privacyPolicy),
                      child: const Text('Ler a Política de Privacidade'),
                    ),
                  ],
                ),
              ],
              const AuthFeedback(),
              const SizedBox(height: 16),
              AuthSubmitButton(
                label: widget.editing
                    ? 'Salvar alterações'
                    : _role == UserRole.teacher && _step == 0
                    ? 'Próxima etapa'
                    : 'Concluir cadastro',
                onPressed: _submit,
              ),
              if (professionalStep && !widget.editing)
                TextButton(
                  onPressed: busy ? null : () => setState(() => _step = 0),
                  child: const Text('Voltar aos dados pessoais'),
                ),
              if (widget.completion || widget.editing)
                const LogoutButton()
              else
                Center(
                  child: TextButton(
                    onPressed: busy
                        ? null
                        : () {
                            ref
                                .read(authControllerProvider.notifier)
                                .clearFeedback();
                            Navigator.pushNamed(context, AppRoutes.login);
                          },
                    child: const Text('Já tenho conta. Entrar'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
