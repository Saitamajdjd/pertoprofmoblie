import 'package:flutter/material.dart';
import '../../../../shared/widgets/form_field_label.dart';

class PasswordField extends StatefulWidget {
  const PasswordField({
    required this.controller,
    required this.label,
    required this.validator,
    this.newPassword = false,
    super.key,
  });
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final bool newPassword;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) => FormFieldLabel(
    label: widget.label,
    child: TextFormField(
      key: ValueKey(widget.label),
      controller: widget.controller,
      validator: widget.validator,
      obscureText: _hidden,
      enableSuggestions: false,
      autocorrect: false,
      autofillHints: [
        widget.newPassword ? AutofillHints.newPassword : AutofillHints.password,
      ],
      decoration: InputDecoration(
        suffixIcon: IconButton(
          tooltip: _hidden ? 'Mostrar senha' : 'Ocultar senha',
          onPressed: () => setState(() => _hidden = !_hidden),
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
        ),
      ),
    ),
  );
}
