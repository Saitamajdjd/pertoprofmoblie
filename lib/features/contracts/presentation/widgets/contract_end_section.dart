import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/text/formatters.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/time/clock.dart';
import '../../../../l10n/l10n.dart';
import '../../../../shared/widgets/async_action.dart';
import '../../application/contracts_providers.dart';
import '../../domain/contract.dart';
import '../../domain/schedule_proposal.dart';

/// Encerramento da contratação: uma parte pede, a outra confirma. Ao
/// confirmar, as aulas futuras confirmadas são canceladas (e avisadas) na
/// mesma operação, para não continuarem nas agendas.
class ContractEndSection extends ConsumerWidget {
  const ContractEndSection({required this.contract, super.key});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final uid = ref.watch(currentUidProvider);
    final repo = ref.read(contractsRepositoryProvider);
    final now = ref.watch(nowProvider);
    final futureLessons =
        ref
            .watch(proposalsProvider(contract.id))
            .value
            ?.values
            .where(
              (p) =>
                  p.status == ProposalStatus.accepted && p.startAt.isAfter(now),
            )
            .length ??
        0;
    final c = contract;
    final other = c.otherPartyName(uid);
    String withLessons(String message) => futureLessons == 0
        ? message
        : '$message\n\n${l10n.endCancelsLessons(futureLessons)}';
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.xl),
      padding: const EdgeInsets.all(AppSpacing.l),
      decoration: BoxDecoration(
        color: AppColors.paleBlue,
        borderRadius: BorderRadius.circular(AppTokens.smallRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.endTitle, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          Text(
            c.endRequestedBy == null
                ? l10n.endExplanation
                : c.endRequestedByOther(uid)
                ? l10n.endRequestedByOther(other)
                : l10n.endRequestedByYou(other),
          ),
          // Prazo de 24 h: sem resposta, encerra automaticamente.
          if (c.endDeadline case final deadline?) ...[
            const SizedBox(height: AppSpacing.s),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.timer_outlined, size: 20),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Text(
                    c.endExpired(now)
                        ? l10n.endDeadlinePassed
                        : c.endRequestedByOther(uid)
                        ? l10n.endDeadlineForYou(formatDateTime(deadline))
                        : l10n.endDeadlineForOther(
                            other,
                            formatDateTime(deadline),
                          ),
                    key: const ValueKey('prazo-encerramento'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.m),
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [
              if (c.endRequestedBy == null)
                OutlinedButton(
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      title: l10n.requestEndQuestion,
                      message: withLessons(l10n.requestEndMessage(other)),
                      confirmLabel: l10n.requestEnd,
                    );
                    if (ok && context.mounted) {
                      await runAction(
                        context,
                        () => repo.requestEnd(c.id, uid),
                        success: l10n.endRequestSent,
                      );
                    }
                  },
                  child: Text(l10n.endContract),
                ),
              if (c.endRequestedByOther(uid)) ...[
                FilledButton(
                  onPressed: () async {
                    final ok = await confirmAction(
                      context,
                      title: l10n.confirmEndQuestion,
                      message: withLessons(l10n.confirmEndMessage),
                      confirmLabel: l10n.confirm,
                    );
                    if (!ok || !context.mounted) return;
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    var cancelled = 0;
                    final done = await runAction(
                      context,
                      () async => cancelled = await repo.confirmEnd(c.id, uid),
                    );
                    if (done) {
                      messenger
                        ?..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              cancelled == 0
                                  ? l10n.contractCompletedSuccess
                                  : l10n.contractCompletedWithLessons(
                                      cancelled,
                                    ),
                            ),
                          ),
                        );
                    }
                  },
                  child: Text(l10n.confirmEnd),
                ),
                OutlinedButton(
                  onPressed: () => runAction(
                    context,
                    () => repo.clearEndRequest(c.id, uid),
                    success: l10n.keptActive,
                  ),
                  child: Text(l10n.keepActive),
                ),
              ],
              if (c.endRequestedBy == uid)
                TextButton(
                  onPressed: () => runAction(
                    context,
                    () => repo.clearEndRequest(c.id, uid),
                    success: l10n.requestWithdrawn,
                  ),
                  child: Text(l10n.withdrawRequest),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
