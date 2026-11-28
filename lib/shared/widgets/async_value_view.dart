import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../l10n/l10n.dart';
import 'empty_state.dart';

/// Indicador de carregamento padrão, com descrição para leitores de tela.
class LoadingView extends StatelessWidget {
  const LoadingView({required this.label, super.key});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
    child: Center(child: CircularProgressIndicator(semanticsLabel: label)),
  );
}

/// Botão "Tentar novamente": durante a nova tentativa mostra o progresso e
/// fica desativado, evitando pedidos duplicados.
class RetryButton extends StatelessWidget {
  const RetryButton({
    required this.onRetry,
    this.retrying = false,
    this.buttonKey,
    super.key,
  });
  final VoidCallback onRetry;
  final bool retrying;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FilledButton(
      key: buttonKey ?? const ValueKey('tentar-novamente'),
      onPressed: retrying ? null : onRetry,
      child: retrying
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: AppSpacing.s),
                Text(l10n.retrying),
              ],
            )
          : Text(l10n.retry),
    );
  }
}

/// Estado padrão de falha ao carregar dados: mensagem compreensível e a ação
/// que repete a operação real. [compact] é usado acima de dados já exibidos.
class LoadErrorView extends StatelessWidget {
  const LoadErrorView({
    required this.error,
    required this.onRetry,
    this.title,
    this.retrying = false,
    this.compact = false,
    this.icon = Icons.cloud_off_rounded,
    this.retryKey,
    super.key,
  });
  final Object error;
  final VoidCallback onRetry;
  final String? title;
  final bool retrying, compact;
  final IconData icon;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    final button = RetryButton(
      onRetry: onRetry,
      retrying: retrying,
      buttonKey: retryKey,
    );
    if (!compact) {
      return EmptyState(
        icon: icon,
        title: title ?? context.l10n.loadErrorTitle,
        description: friendlyError(error),
        action: button,
      );
    }
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.m),
        padding: const EdgeInsets.all(AppSpacing.m),
        decoration: BoxDecoration(
          color: AppColors.dangerSurface,
          borderRadius: BorderRadius.circular(AppTokens.smallRadius),
        ),
        child: Wrap(
          spacing: AppSpacing.m,
          runSpacing: AppSpacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              friendlyError(error),
              style: TextStyle(color: AppColors.danger),
            ),
            button,
          ],
        ),
      ),
    );
  }
}

/// Exibe um [AsyncValue] do Riverpod com estados padronizados:
/// carregando, erro com "Tentar novamente" e dados. Se já havia dados e uma
/// atualização falhar, os dados continuam na tela com o aviso acima.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    required this.value,
    required this.onRetry,
    required this.data,
    required this.loadingLabel,
    this.errorTitle,
    this.errorIcon = Icons.cloud_off_rounded,
    this.retryKey,
    super.key,
  });
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) data;
  final String loadingLabel;
  final String? errorTitle;
  final IconData errorIcon;
  final Key? retryKey;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue && !value.hasError) return data(value.requireValue);
    if (value.hasValue && value.hasError && !_empty) {
      // Atualização falhou: mantém os dados já exibidos, com o aviso acima.
      final content = data(value.requireValue);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LoadErrorView(
            error: value.error!,
            onRetry: onRetry,
            retrying: value.isLoading,
            compact: true,
            retryKey: retryKey,
          ),
          content,
        ],
      );
    }
    if (value.hasError) {
      return LoadErrorView(
        error: value.error!,
        onRetry: onRetry,
        title: errorTitle,
        icon: errorIcon,
        retrying: value.isLoading,
        retryKey: retryKey,
      );
    }
    return LoadingView(label: loadingLabel);
  }

  /// Sem dados anteriores úteis (lista vazia), o erro aparece em destaque.
  bool get _empty {
    final current = value.value;
    return current is Iterable && current.isEmpty;
  }
}
