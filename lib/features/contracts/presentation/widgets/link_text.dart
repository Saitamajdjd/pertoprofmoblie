import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/chat_message.dart';

/// Abre links externos (ex.: reunião). Substituível nos testes.
typedef LinkOpener = Future<bool> Function(Uri uri);

Future<bool> defaultLinkOpener(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

final linkOpenerProvider = Provider<LinkOpener>((ref) => defaultLinkOpener);

/// Texto com links http(s) clicáveis.
class LinkText extends StatefulWidget {
  const LinkText({required this.text, this.style, this.opener, super.key});
  final String text;
  final TextStyle? style;
  final LinkOpener? opener;

  @override
  State<LinkText> createState() => _LinkTextState();
}

class _LinkTextState extends State<LinkText> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  Future<void> _open(String link) async {
    final uri = Uri.tryParse(link);
    final opened =
        uri != null &&
        isValidMeetingUrl(link) &&
        await (widget.opener ?? defaultLinkOpener)(uri);
    if (!opened && mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Não foi possível abrir este link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
    final base = widget.style ?? DefaultTextStyle.of(context).style;
    return Text.rich(
      TextSpan(
        style: base,
        children: [
          for (final part in splitLinks(widget.text))
            if (part.isLink)
              TextSpan(
                text: part.text,
                style: base.copyWith(
                  color: AppColors.secondary,
                  decoration: TextDecoration.underline,
                ),
                recognizer: _recognizer(part.text),
              )
            else
              TextSpan(text: part.text),
        ],
      ),
    );
  }

  TapGestureRecognizer _recognizer(String link) {
    final recognizer = TapGestureRecognizer()..onTap = () => _open(link);
    _recognizers.add(recognizer);
    return recognizer;
  }
}
