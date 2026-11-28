import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/text/formatters.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../auth/application/auth_providers.dart';
import '../../legal/domain/legal_documents.dart';
import '../../legal/presentation/legal_document_screen.dart';
import '../application/account_providers.dart';
import 'delete_account_screen.dart';

class AccountPrivacyCard extends ConsumerWidget {
  const AccountPrivacyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = ref.watch(profileProvider).value?.user;
    final acceptedAt = user?.termsAcceptedAt;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xl),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTokens.radius),
          side: BorderSide(color: AppColors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.l,
                AppSpacing.l,
                AppSpacing.l,
                AppSpacing.xs,
              ),
              child: Text(
                l10n.accountPrivacyTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            if (acceptedAt != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
                child: Text(
                  l10n.termsAcceptedOn(formatDateTime(acceptedAt)),
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ),
            ListTile(
              leading: const Icon(Icons.description_outlined),
              title: Text(termsOfUse.title),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => LegalDocumentScreen.open(context, termsOfUse),
            ),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(privacyPolicy.title),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => LegalDocumentScreen.open(context, privacyPolicy),
            ),
            const Divider(height: 1),
            ListTile(
              key: const ValueKey('excluir-conta'),
              leading: Icon(
                Icons.delete_forever_outlined,
                color: AppColors.danger,
              ),
              title: Text(
                l10n.deleteAccount,
                style: TextStyle(color: AppColors.danger),
              ),
              subtitle: Text(l10n.deleteAccountSubtitle),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DeleteAccountScreen(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TermsUpdateBanner extends ConsumerWidget {
  const TermsUpdateBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(termsUpdateNeededProvider)) return const SizedBox.shrink();
    final l10n = context.l10n;
    return Container(
      key: const ValueKey('termos-atualizados'),
      margin: const EdgeInsets.only(bottom: AppSpacing.xl),
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: AppColors.warm,
        borderRadius: BorderRadius.circular(AppTokens.radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.termsUpdatedTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(l10n.termsUpdatedBody),
          const SizedBox(height: AppSpacing.m),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [
              TextButton(
                onPressed: () => LegalDocumentScreen.open(context, termsOfUse),
                child: Text(termsOfUse.title),
              ),
              TextButton(
                onPressed: () =>
                    LegalDocumentScreen.open(context, privacyPolicy),
                child: Text(privacyPolicy.title),
              ),
              FilledButton(
                key: const ValueKey('aceitar-termos'),
                onPressed: () => runAction(context, () async {
                  final uid = ref.read(identityProvider).value!.uid;
                  await ref
                      .read(accountServiceProvider)
                      .acceptCurrentTerms(uid);
                  ref.invalidate(profileProvider);
                }, success: l10n.termsAccepted),
                child: Text(l10n.acceptTerms),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
