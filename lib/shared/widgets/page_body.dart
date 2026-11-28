import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

/// Corpo padrão das telas: margens iguais, largura máxima confortável em
/// tablets e na Web (centralizada) e rolagem em telas pequenas ou com texto
/// ampliado.
///
/// O conteúdo sempre ocupa toda a largura disponível (até
/// [AppTokens.contentWidth]). Sem isso, uma `Column` encolhe até o filho mais
/// largo e o bloco inteiro muda de largura e de posição de uma tela para outra.
class PageBody extends StatelessWidget {
  const PageBody({required this.child, this.physics, super.key});

  final Widget child;

  /// Use [AlwaysScrollableScrollPhysics] com RefreshIndicator, para o gesto
  /// de atualizar funcionar mesmo quando o conteúdo é curto.
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        physics: physics,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppTokens.contentWidth),
            child: SizedBox(width: double.infinity, child: child),
          ),
        ),
      ),
    );
  }
}

/// Lista vertical de cartões: todos com a mesma largura (a da página) e o
/// mesmo espaçamento, independentemente do conteúdo de cada um.
class CardList extends StatelessWidget {
  const CardList({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: children,
  );
}
