import 'package:flutter/material.dart';

import '../../core/errors/app_failure.dart';
import '../../core/logging/app_logger.dart';

/// Executa uma ação, exibindo a mensagem de sucesso ou o erro amigável.
/// Retorna `true` quando a ação terminou sem erro.
Future<bool> runAction(
  BuildContext context,
  Future<void> Function() action, {
  String? success,
}) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final errorColor = Theme.of(context).colorScheme.error;
  try {
    await action();
    if (success != null) {
      // O resultado da ação mais recente substitui avisos anteriores na hora.
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(success)));
    }
    return true;
  } catch (error) {
    AppLogger.error('action', error);
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(friendlyError(error)),
        backgroundColor: errorColor,
      ),
    );
    return false;
  }
}

/// Pede confirmação antes de ações importantes.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Voltar'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error,
                )
              : null,
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// Caixa de texto opcional (ex.: motivo de recusa, denúncia).
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String label,
  required String confirmLabel,
  int maxLength = 300,
  int minLength = 0,
  String? hint,
  String initialValue = '',
}) => showDialog<String>(
  context: context,
  builder: (context) => _TextDialog(
    title: title,
    label: label,
    confirmLabel: confirmLabel,
    maxLength: maxLength,
    minLength: minLength,
    hint: hint,
    initialValue: initialValue,
  ),
);

class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.label,
    required this.confirmLabel,
    required this.maxLength,
    required this.minLength,
    this.hint,
    this.initialValue = '',
  });
  final String title, label, confirmLabel, initialValue;
  final int maxLength, minLength;
  final String? hint;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final valid = _controller.text.trim().length >= widget.minLength;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: const ValueKey('dialog-text'),
        controller: _controller,
        maxLength: widget.maxLength,
        maxLines: 3,
        minLines: 1,
        autofocus: true,
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: widget.label,
          hintText: widget.hint,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Voltar'),
        ),
        FilledButton(
          onPressed: valid
              ? () => Navigator.pop(context, _controller.text.trim())
              : null,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
