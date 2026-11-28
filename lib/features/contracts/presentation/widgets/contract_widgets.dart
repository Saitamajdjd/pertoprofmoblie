import 'package:flutter/material.dart';

import '../../../../core/text/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/contract.dart';

class ContractStatusChip extends StatelessWidget {
  const ContractStatusChip({required this.status, super.key});
  final ContractStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      ContractStatus.pending => (AppColors.warm, AppColors.ink),
      ContractStatus.accepted => (AppColors.paleMint, AppColors.accent),
      ContractStatus.completed => (AppColors.paleBlue, AppColors.primary),
      _ => (AppColors.dangerSurface, AppColors.danger),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        status.label,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: foreground),
      ),
    );
  }
}

/// Item da lista de contratações (aluno ou professor).
class ContractTile extends StatelessWidget {
  const ContractTile({
    required this.contract,
    required this.viewerId,
    required this.onTap,
    this.trailing,
    this.highlight,
    super.key,
  });
  final Contract contract;
  final String viewerId;
  final VoidCallback onTap;
  final Widget? trailing;

  /// Aviso destacado (ex.: "Avaliação pendente").
  final String? highlight;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final asTeacher = contract.isTeacher(viewerId);
    final city = asTeacher
        ? '${contract.student.city} · ${contract.student.state}'
        : '${contract.teacher.city} · ${contract.teacher.state}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppTokens.radius),
          border: Border.all(color: AppColors.border),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppTokens.radius),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              contract.otherPartyName(viewerId),
                              style: text.titleMedium,
                            ),
                            Text(
                              city,
                              style: text.bodySmall?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ContractStatusChip(status: contract.status),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (contract.createdAt != null)
                    Text(
                      context.l10n.requestedAt(
                        formatDateTime(contract.createdAt!),
                      ),
                      style: text.bodySmall,
                    ),
                  if (contract.message.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      '“${contract.message}”',
                      style: text.bodyMedium,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (contract.status == ContractStatus.accepted &&
                      contract.endRequestedBy != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      contract.endRequestedByOther(viewerId)
                          ? context.l10n.endAwaitingYou
                          : context.l10n.endAwaitingOther,
                      style: text.labelLarge?.copyWith(
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                  if (highlight != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      highlight!,
                      style: text.labelLarge?.copyWith(color: AppColors.accent),
                    ),
                  ],
                  if (trailing != null) ...[
                    const SizedBox(height: 12),
                    trailing!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
