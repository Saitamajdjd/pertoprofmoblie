import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../l10n/l10n.dart';
import '../../../shared/widgets/async_action.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/empty_state.dart';
import '../../../shared/widgets/page_body.dart';
import '../../profile/domain/user_role.dart';
import '../application/contracts_providers.dart';
import '../domain/contract.dart';
import 'contract_detail_screen.dart';
import 'widgets/contract_widgets.dart';

enum ContractsFilter {
  pending,
  active,
  history;

  String label(AppLocalizations l10n) => switch (this) {
    pending => l10n.filterPending,
    active => l10n.filterActive,
    history => l10n.filterHistory,
  };

  bool matches(Contract c) => switch (this) {
    ContractsFilter.pending => c.status == ContractStatus.pending,
    ContractsFilter.active => c.status == ContractStatus.accepted,
    ContractsFilter.history => !c.status.isOpen,
  };
}

void openContract(BuildContext context, String contractId) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ContractDetailScreen(contractId: contractId),
      ),
    );

/// Aceite/recusa com confirmação (lista de solicitações e detalhe).
Future<void> respondToRequest(
  BuildContext context,
  WidgetRef ref,
  Contract contract, {
  required bool accept,
}) async {
  final l10n = context.l10n;
  final confirmed = await confirmAction(
    context,
    title: accept ? l10n.acceptRequestQuestion : l10n.declineRequestQuestion,
    message: accept
        ? l10n.acceptRequestMessage(contract.student.name)
        : l10n.declineRequestMessage(contract.student.name),
    confirmLabel: accept ? l10n.accept : l10n.decline,
    destructive: !accept,
  );
  if (!confirmed || !context.mounted) return;
  await runAction(
    context,
    () => ref
        .read(contractsRepositoryProvider)
        .respond(contract.id, ref.read(currentUidProvider), accept: accept),
    success: accept ? l10n.requestAcceptedSuccess : l10n.requestDeclinedSuccess,
  );
}

/// Lista de contratações do usuário, com abas por situação.
/// [requestsOnly]: aba "Solicitações de alunos" do professor (só pendentes,
/// com botões de aceitar e recusar).
class ContractsView extends ConsumerStatefulWidget {
  const ContractsView({this.requestsOnly = false, super.key});
  final bool requestsOnly;

  @override
  ConsumerState<ContractsView> createState() => _ContractsViewState();
}

class _ContractsViewState extends ConsumerState<ContractsView> {
  ContractsFilter? _filter;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final uid = ref.watch(currentUidProvider);
    final contracts = ref.watch(myContractsProvider);
    final asTeacher = ref.watch(currentRoleProvider) == UserRole.teacher;
    final filters = widget.requestsOnly
        ? const [ContractsFilter.pending]
        : asTeacher
        ? const [ContractsFilter.active, ContractsFilter.history]
        : ContractsFilter.values;
    final all = contracts.value ?? const <Contract>[];
    int count(ContractsFilter f) => all.where(f.matches).length;
    // Sem escolha do usuário, abre no filtro que tem conteúdo, priorizando as
    // contratações ativas: depois do aceite o aluno vê o professor contratado
    // em vez de "Nenhuma solicitação pendente".
    final filter = filters.contains(_filter)
        ? _filter!
        : [
            ContractsFilter.active,
            ContractsFilter.pending,
            ContractsFilter.history,
          ].firstWhere(
            (f) => filters.contains(f) && count(f) > 0,
            orElse: () => filters.first,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.requestsOnly ? l10n.requestsTitle : l10n.contractsTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: AppSpacing.l),
        if (filters.length > 1) ...[
          Wrap(
            spacing: AppSpacing.s,
            runSpacing: AppSpacing.s,
            children: [
              for (final item in filters)
                ChoiceChip(
                  label: Text(
                    count(item) == 0
                        ? item.label(l10n)
                        : l10n.filterWithCount(item.label(l10n), count(item)),
                  ),
                  selected: filter == item,
                  onSelected: (_) => setState(() => _filter = item),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.l),
        ],
        AsyncValueView<List<Contract>>(
          value: contracts,
          onRetry: () => ref.invalidate(myContractsProvider),
          loadingLabel: l10n.loadingContracts,
          data: (all) {
            final items = all.where(filter.matches).toList();
            if (items.isEmpty) {
              return _Empty(filter: filter, requestsOnly: widget.requestsOnly);
            }
            return CardList(
              children: [
                for (final contract in items)
                  ContractTile(
                    contract: contract,
                    viewerId: uid,
                    onTap: () => openContract(context, contract.id),
                    highlight: contract.status == ContractStatus.completed
                        ? l10n.reviewHighlight
                        : null,
                    trailing: widget.requestsOnly
                        ? RequestActions(contract: contract)
                        : null,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.filter, required this.requestsOnly});
  final ContractsFilter filter;
  final bool requestsOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (title, description) = switch (filter) {
      ContractsFilter.pending =>
        requestsOnly
            ? (l10n.emptyRequestsNew, l10n.emptyRequestsNewDescription)
            : (l10n.emptyPending, l10n.emptyPendingDescription),
      ContractsFilter.active => (l10n.emptyActive, l10n.emptyActiveDescription),
      ContractsFilter.history => (
        l10n.emptyHistory,
        l10n.emptyHistoryDescription,
      ),
    };
    return EmptyState(
      icon: Icons.handshake_outlined,
      title: title,
      description: description,
    );
  }
}

/// Aceitar/recusar uma solicitação na lista do professor.
class RequestActions extends ConsumerWidget {
  const RequestActions({required this.contract, super.key});
  final Contract contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: AppSpacing.s,
    runSpacing: AppSpacing.s,
    children: [
      FilledButton(
        onPressed: () => respondToRequest(context, ref, contract, accept: true),
        child: Text(context.l10n.accept),
      ),
      OutlinedButton(
        onPressed: () =>
            respondToRequest(context, ref, contract, accept: false),
        child: Text(context.l10n.decline),
      ),
    ],
  );
}
