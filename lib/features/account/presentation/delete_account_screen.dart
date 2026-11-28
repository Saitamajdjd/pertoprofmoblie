import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/page_body.dart';
import '../../contracts/application/contracts_providers.dart';
import '../data/account_service.dart';
import '../application/account_providers.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _password = TextEditingController();
  bool _understood = false;
  bool _done = false;
  DeletionStep? _step;
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  String _stepLabel(AppLocalizations l10n, DeletionStep step) => switch (step) {
    DeletionStep.verifying => l10n.deletionStepVerifying,
    DeletionStep.contracts => l10n.deletionStepContracts,
    DeletionStep.personalData => l10n.deletionStepPersonalData,
    DeletionStep.login => l10n.deletionStepLogin,
  };

  Future<void> _delete() async {
    final l10n = context.l10n;
    final uid = ref.read(currentUidProvider);
    final role = ref.read(currentRoleProvider);
    if (uid.isEmpty || role == null) return;
    if (_password.text.isEmpty) {
      setState(() => _error = l10n.deleteAccountPasswordRequired);
      return;
    }
    setState(() {
      _error = null;
      _step = DeletionStep.verifying;
    });
    final service = ref.read(accountServiceProvider);
    try {
      await service.deleteAccount(
        uid: uid,
        role: role,
        password: _password.text,
        onStep: (step) {
          if (mounted) setState(() => _step = step);
        },
      );
      if (mounted) setState(() => _done = true);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _step = null;
        _error = switch (e.code) {
          'wrong-password' ||
          'invalid-credential' ||
          'invalid-login-credentials' => l10n.deleteAccountWrongPassword,
          _ => friendlyError(e),
        };
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _step = null;
        _error = l10n.deleteAccountFailed(friendlyError(e));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final busy = _step != null && !_done;
    if (_done) {
      return Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false),
        body: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 48,
                color: AppColors.accent,
              ),
              const SizedBox(height: AppSpacing.l),
              Text(
                l10n.deleteAccountDone,
                key: const ValueKey('conta-excluida'),
                style: text.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.l),
              Center(
                child: FilledButton(
                  onPressed: () =>
                      Navigator.of(context).popUntil((r) => r.isFirst),
                  child: Text(l10n.deleteAccountClose),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.deleteAccount)),
        body: PageBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.deleteAccountHeadline, style: text.headlineSmall),
              const SizedBox(height: AppSpacing.m),
              Container(
                padding: const EdgeInsets.all(AppSpacing.l),
                decoration: BoxDecoration(
                  color: AppColors.dangerSurface,
                  borderRadius: BorderRadius.circular(AppTokens.smallRadius),
                ),
                child: Text(
                  l10n.deleteAccountPermanent,
                  style: TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.l),
              Text(l10n.deleteAccountRemovedTitle, style: text.titleSmall),
              Text(l10n.deleteAccountRemovedBody),
              const SizedBox(height: AppSpacing.m),
              Text(l10n.deleteAccountKeptTitle, style: text.titleSmall),
              Text(l10n.deleteAccountKeptBody),
              const SizedBox(height: AppSpacing.l),
              CheckboxListTile(
                key: const ValueKey('entendo-exclusao'),
                value: _understood,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(l10n.deleteAccountUnderstood),
                onChanged: busy
                    ? null
                    : (v) => setState(() => _understood = v ?? false),
              ),
              const SizedBox(height: AppSpacing.s),
              TextField(
                key: const ValueKey('senha-exclusao'),
                controller: _password,
                enabled: !busy,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: InputDecoration(
                  labelText: l10n.deleteAccountPasswordLabel,
                  helperText: l10n.deleteAccountPasswordHelper,
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.m),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _error!,
                      style: TextStyle(color: AppColors.danger),
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.l),
              if (busy)
                Row(
                  children: [
                    const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: AppSpacing.m),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(_stepLabel(l10n, _step!)),
                      ),
                    ),
                  ],
                )
              else
                FilledButton.icon(
                  key: const ValueKey('confirmar-exclusao'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.surface,
                  ),
                  onPressed: _understood ? _delete : null,
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: Text(l10n.deleteAccountConfirm),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
