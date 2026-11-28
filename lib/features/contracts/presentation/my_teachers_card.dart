import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../application/contracts_providers.dart';
import '../domain/contract.dart';
import 'chat_screen.dart';
import 'contracts_view.dart';

/// Início do aluno: professores contratados (ativos) com acesso direto à
/// conversa, e quantas solicitações ainda aguardam resposta.
class MyTeachersCard extends ConsumerWidget {
  const MyTeachersCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contracts =
        ref.watch(myContractsProvider).value ?? const <Contract>[];
    final active = contracts
        .where((c) => c.status == ContractStatus.accepted)
        .toList();
    final pending = contracts
        .where((c) => c.status == ContractStatus.pending)
        .length;
    if (active.isEmpty && pending == 0) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    // Material (e não Container) para o efeito de toque dos ListTile aparecer.
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Material(
        color: AppColors.paleMint,
        borderRadius: BorderRadius.circular(AppTokens.radius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                active.isEmpty
                    ? 'Suas solicitações'
                    : active.length == 1
                    ? 'Seu professor contratado'
                    : 'Seus professores contratados',
                style: text.titleMedium,
              ),
              for (final contract in active)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppColors.surface,
                    child: Icon(Icons.school_outlined, color: AppColors.accent),
                  ),
                  title: Text(contract.teacher.publicName),
                  subtitle: Text(
                    contract.endRequestedBy == null
                        ? 'Contratação ativa'
                        : 'Encerramento solicitado',
                  ),
                  onTap: () => openContract(context, contract.id),
                  trailing: IconButton(
                    tooltip: 'Conversar com ${contract.teacher.publicName}',
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ChatScreen(contractId: contract.id),
                      ),
                    ),
                  ),
                ),
              if (pending > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    pending == 1
                        ? '1 solicitação aguardando resposta do professor.'
                        : '$pending solicitações aguardando resposta dos professores.',
                    style: text.bodySmall,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
