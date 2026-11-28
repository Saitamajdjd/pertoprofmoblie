import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/page_body.dart';
import '../domain/legal_documents.dart';

class LegalDocumentScreen extends StatelessWidget {
  const LegalDocumentScreen({required this.document, super.key});
  final LegalDocument document;

  static Future<void> open(BuildContext context, LegalDocument document) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => LegalDocumentScreen(document: document),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(document.title)),
      body: PageBody(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(document.title, style: text.headlineMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Versão de $legalDocumentsDate',
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
            const SizedBox(height: AppSpacing.m),
            Text(document.summary, style: text.bodyLarge),
            if (document.pending.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.l),
              Container(
                key: const ValueKey('documento-pendente'),
                padding: const EdgeInsets.all(AppSpacing.m),
                decoration: BoxDecoration(
                  color: AppColors.warm,
                  borderRadius: BorderRadius.circular(AppTokens.smallRadius),
                ),
                child: const Text(
                  'Minuta em revisão: os itens marcados como PENDENTE serão '
                  'preenchidos pelo responsável pelo PertoProf antes do '
                  'lançamento.',
                ),
              ),
            ],
            for (final section in document.sections) ...[
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                header: true,
                child: Text(section.title, style: text.titleMedium),
              ),
              for (final paragraph in section.paragraphs)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.s),
                  child: _Paragraph(paragraph),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium;
    final spans = <InlineSpan>[];
    var index = 0;
    for (final match in RegExp(r'\{\{([^}]+)\}\}').allMatches(text)) {
      spans.add(TextSpan(text: text.substring(index, match.start)));
      spans.add(
        TextSpan(
          text: '[PENDENTE: ${match.group(1)}]',
          style: TextStyle(
            color: AppColors.danger,
            backgroundColor: AppColors.dangerSurface,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
      index = match.end;
    }
    spans.add(TextSpan(text: text.substring(index)));
    return Text.rich(TextSpan(style: base, children: spans));
  }
}
