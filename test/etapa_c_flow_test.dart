import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/text/formatters.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'support/etapa_c.dart';
import 'support/interactions.dart';

/// Preparação/consulta direta de dados fora do relógio simulado do teste.
Future<T> real<T>(WidgetTester tester, Future<T> Function() action) async =>
    (await tester.runAsync(action)) as T;

Future<void> open(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
}

Future<void> tab(WidgetTester tester, String label) =>
    tapVisible(tester, find.text(label).last);

Future<void> confirmDialog(WidgetTester tester, String label) => tapVisible(
  tester,
  find.descendant(of: find.byType(AlertDialog), matching: find.text(label)),
);

void main() {
  testWidgets('favorito persiste ao reabrir o aplicativo', (tester) async {
    final db = await seededFirestore();
    await open(tester, sessionApp(db, asTeacher: false));
    await tapVisible(tester, find.byTooltip('Adicionar aos favoritos'));
    await open(tester, sessionApp(db, asTeacher: false));
    expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);
    await tab(tester, 'Favoritos');
    expect(find.text('Tina Costa'), findsOneWidget);
  });

  testWidgets('recusa aparece para a aluna e não libera o chat', (
    tester,
  ) async {
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    final id = await real(
      tester,
      () => repo.requestContract(
        studentId: studentUid,
        student: studentSnapshot,
        teacher: tina,
        message: '',
      ),
    );
    await open(tester, sessionApp(db, asTeacher: true));
    await tab(tester, 'Solicitações');
    await tapVisible(tester, find.text('Recusar'));
    await confirmDialog(tester, 'Recusar');
    expect(find.text('Nenhuma solicitação nova'), findsOneWidget);

    await open(tester, sessionApp(db, asTeacher: false));
    expect(find.text('1'), findsOneWidget);
    await tab(tester, 'Contratações');
    await tapVisible(tester, find.textContaining('Histórico'));
    expect(find.text('Recusada'), findsOneWidget);
    await tapVisible(tester, find.text('Tina Costa'));
    expect(find.textContaining('recusou esta solicitação'), findsOneWidget);
    expect(find.text('Abrir conversa e horários'), findsNothing);
    final c = (await real(tester, () => repo.watchContract(id).first))!;
    expect(c.chatOpen, isFalse);
  });

  testWidgets('telas novas sem overflow em 320 px com texto ampliado', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    final id = await real(tester, () => requestAndAccept(repo));
    final c = (await real(tester, () => repo.watchContract(id).first))!;
    await real(
      tester,
      () => repo.createProposal(
        c,
        teacherUid,
        ProposalInput(
          startAt: inDays(2),
          endAt: inDays(2, hour: 15),
          meetingUrl: 'https://meet.example.com/uma-reuniao-com-link-longo',
        ),
      ),
    );
    await open(tester, sessionApp(db, asTeacher: false));
    for (final label in ['Favoritos', 'Contratações', 'Avisos', 'Perfil']) {
      await tab(tester, label);
      expect(tester.takeException(), isNull, reason: label);
    }
    await tab(tester, 'Contratações');
    await tapVisible(tester, find.text('Tina Costa'));
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Abrir conversa e horários'));
    expect(tester.takeException(), isNull);
    expect(find.text('Solicitar alteração'), findsOneWidget);
  });

  testWidgets('aluna contrata; professora vê o pedido, o perfil e aceita', (
    tester,
  ) async {
    final db = await seededFirestore();
    await open(tester, sessionApp(db, asTeacher: false));
    // A aluna decide o que compartilhar com professores.
    await tab(tester, 'Perfil');
    await tapVisible(tester, find.text('Editar apresentação'));
    await tester.enterText(
      find.byKey(const ValueKey('aluno-bio')),
      'Estudo para o ENEM.',
    );
    await tester.enterText(
      find.byKey(const ValueKey('aluno-interesses')),
      'Matemática',
    );
    await tester.enterText(
      find.byKey(const ValueKey('aluno-objetivos')),
      'Melhorar em funções',
    );
    await tapVisible(tester, find.text('Salvar'));
    expect(find.text('Estudo para o ENEM.'), findsOneWidget);
    await tab(tester, 'Início');
    await tapVisible(tester, find.text('Tina Costa'));
    await tapVisible(tester, find.byKey(const ValueKey('contratar')));
    await tester.enterText(
      find.byKey(const ValueKey('dialog-text')),
      'Preciso de ajuda com funções.',
    );
    await tapVisible(tester, find.text('Enviar solicitação'));
    expect(find.textContaining('Solicitação enviada'), findsOneWidget);
    expect(
      find.text('Ver solicitação ou contratação em andamento'),
      findsOneWidget,
    );
    // Mesmo pedido de novo não é possível pela interface.
    expect(find.byKey(const ValueKey('contratar')), findsNothing);
    await tapVisible(tester, find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tab(tester, 'Contratações');
    expect(find.text('Tina Costa'), findsOneWidget);
    expect(find.text('Pendente'), findsOneWidget);

    // Professora (mesmo banco).
    await open(tester, sessionApp(db, asTeacher: true));
    expect(find.text('1 solicitação nova'), findsOneWidget);
    await tab(tester, 'Solicitações');
    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('“Preciso de ajuda com funções.”'), findsOneWidget);
    await tapVisible(tester, find.text('Ana Silva'));
    await tapVisible(tester, find.text('Ver perfil do aluno'));
    expect(find.text('Estudo para o ENEM.'), findsOneWidget);
    expect(find.text('Matemática'), findsOneWidget);
    expect(find.text('Melhorar em funções'), findsOneWidget);
    expect(find.textContaining('@'), findsNothing);
    expect(find.textContaining('uid-'), findsNothing);
    expect(
      find.text('Este aluno ainda não recebeu avaliações.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Aceitar'));
    await confirmDialog(tester, 'Aceitar');
    expect(
      find.text('Solicitação aceita. O chat foi liberado.'),
      findsOneWidget,
    );
    expect(find.text('Ativa'), findsOneWidget);
    expect(find.text('Abrir conversa e horários'), findsOneWidget);
  });

  testWidgets(
    'chat: mensagens, proposta da professora e confirmação pela aluna',
    (tester) async {
      final db = await seededFirestore();
      final repo = ContractsRepository(db);
      final id = await real(tester, () => requestAndAccept(repo));

      await open(tester, sessionApp(db, asTeacher: true));
      await tab(tester, 'Contratações');
      await tapVisible(tester, find.text('Ana Silva'));
      await tapVisible(tester, find.text('Abrir conversa e horários'));
      expect(find.textContaining('aceitou a contratação'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('chat-mensagem')),
        'Oi, Ana! Vamos marcar?',
      );
      await tapVisible(tester, find.byTooltip('Enviar mensagem'));
      expect(find.text('Oi, Ana! Vamos marcar?'), findsOneWidget);
      expect(find.byIcon(Icons.done_rounded), findsOneWidget);

      // Proposta pelo editor: dia (modo digitação do DatePicker), horários e link.
      final day = DateTime.now().add(const Duration(days: 3));
      await tapVisible(tester, find.byTooltip('Propor horário'));
      await tapVisible(tester, find.text('Enviar proposta'));
      expect(
        find.text('Escolha o dia e os horários de início e término.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const ValueKey('proposta-dia')));
      await tester.tap(find.byIcon(Icons.edit_outlined).last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, formatDate(day));
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      await pickTime(
        tester,
        find.byKey(const ValueKey('proposta-inicio')),
        15,
        0,
      );
      await pickTime(
        tester,
        find.byKey(const ValueKey('proposta-fim')),
        16,
        30,
      );
      await tester.enterText(
        find.byKey(const ValueKey('proposta-link')),
        'meet sem protocolo',
      );
      await tapVisible(tester, find.text('Enviar proposta'));
      expect(
        find.text('Informe um link válido, começando com https://'),
        findsOneWidget,
      );
      await tester.enterText(
        find.byKey(const ValueKey('proposta-link')),
        'https://meet.example.com/aula',
      );
      await tapVisible(tester, find.text('Enviar proposta'));
      expect(find.text('Proposta enviada.'), findsOneWidget);
      expect(find.text('Proposta de horário · Você'), findsOneWidget);
      expect(find.text('Aguardando resposta'), findsOneWidget);
      expect(find.text('Editar proposta'), findsOneWidget);
      // Quem propôs não vê "Aceitar".
      expect(find.text('Aceitar'), findsNothing);

      // Aluna recebe em tempo real e confirma.
      await open(tester, sessionApp(db, asTeacher: false));
      await tab(tester, 'Contratações');
      await tapVisible(tester, find.text('Tina Costa'));
      await tapVisible(tester, find.text('Abrir conversa e horários'));
      expect(find.text('Oi, Ana! Vamos marcar?'), findsOneWidget);
      expect(find.text('Proposta de horário · Tina Costa'), findsOneWidget);
      expect(find.text('15:00 às 16:30'), findsOneWidget);
      await tapVisible(tester, find.text('Aceitar'));
      await confirmDialog(tester, 'Confirmar');
      expect(find.text('Horário confirmado.'), findsOneWidget);
      expect(find.text('Horário confirmado'), findsWidgets);
      expect(find.textContaining('Confirmado por Você'), findsOneWidget);
      expect(
        find.textContaining('https://meet.example.com/aula'),
        findsWidgets,
      );
      final proposal = (await real(
        tester,
        () => repo.watchProposals(id).first,
      )).values.single;
      expect(proposal.status, ProposalStatus.accepted);
      expect(proposal.startAt, DateTime(day.year, day.month, day.day, 15));
    },
  );

  testWidgets('aluna pede alteração; professora edita; versão nova aparece', (
    tester,
  ) async {
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    final id = await real(tester, () => requestAndAccept(repo));
    final c = (await real(tester, () => repo.watchContract(id).first))!;
    await real(
      tester,
      () => repo.createProposal(
        c,
        teacherUid,
        ProposalInput(startAt: inDays(2, hour: 9), endAt: inDays(2, hour: 10)),
      ),
    );

    await open(tester, sessionApp(db, asTeacher: false));
    await tab(tester, 'Contratações');
    await tapVisible(tester, find.text('Tina Costa'));
    await tapVisible(tester, find.text('Abrir conversa e horários'));
    await tapVisible(tester, find.text('Solicitar alteração'));
    await tester.enterText(
      find.byKey(const ValueKey('dialog-text')),
      'Prefiro às 10h',
    );
    await tapVisible(tester, find.text('Enviar'));
    expect(find.text('Alteração solicitada'), findsOneWidget);
    expect(
      find.textContaining('pediu alteração do horário: “Prefiro às 10h”'),
      findsOneWidget,
    );

    final p = (await real(
      tester,
      () => repo.watchProposals(id).first,
    )).values.single;
    await real(
      tester,
      () => repo.editProposal(
        c,
        teacherUid,
        p,
        ProposalInput(startAt: inDays(2, hour: 10), endAt: inDays(2, hour: 11)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('versão 2 (editada)'), findsOneWidget);
    expect(find.text('10:00 às 11:00'), findsOneWidget);
    expect(find.text('Aguardando resposta'), findsOneWidget);
    expect(find.textContaining('editou a proposta'), findsOneWidget);
  });

  testWidgets('após o aceite o aluno vê o professor contratado', (
    tester,
  ) async {
    final db = await seededFirestore();
    await real(tester, () => requestAndAccept(ContractsRepository(db)));
    await open(tester, sessionApp(db, asTeacher: false));
    // Início: quadro com o professor contratado e acesso à conversa.
    expect(find.text('Seu professor contratado'), findsOneWidget);
    expect(find.text('Contratação ativa'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Conversar com Tina Costa'));
    expect(find.textContaining('aceitou a contratação'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Voltar'));
    // Contratações abre direto em "Ativas", com contador.
    await tab(tester, 'Contratações');
    expect(find.text('Ativas (1)'), findsOneWidget);
    expect(find.text('Ativa'), findsOneWidget);
    expect(find.text('Nenhuma solicitação pendente'), findsNothing);
  });

  testWidgets('avisos: não lidos, contador e navegação para o destino', (
    tester,
  ) async {
    final db = await seededFirestore();
    await real(tester, () => requestAndAccept(ContractsRepository(db)));
    await open(tester, sessionApp(db, asTeacher: false));
    expect(find.text('1'), findsOneWidget); // contador na aba Avisos
    await tab(tester, 'Avisos');
    expect(find.text('1 não lida'), findsOneWidget);
    expect(find.text('Solicitação aceita'), findsOneWidget);
    expect(find.text('Tina Costa'), findsOneWidget);
    await tapVisible(tester, find.text('Solicitação aceita'));
    // Abre o chat da contratação e marca como lida.
    expect(find.textContaining('aceitou a contratação'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Voltar'));
    await tester.pumpAndSettle();
    expect(find.text('Tudo em dia.'), findsOneWidget);
  });

  testWidgets('favoritos: coração na busca, lista própria e remoção', (
    tester,
  ) async {
    final db = await seededFirestore();
    await open(tester, sessionApp(db, asTeacher: false));
    await tapVisible(tester, find.byTooltip('Adicionar aos favoritos'));
    expect(find.byTooltip('Remover dos favoritos'), findsOneWidget);
    await tab(tester, 'Favoritos');
    expect(find.text('Tina Costa'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Remover dos favoritos').last);
    expect(find.text('Nenhum favorito ainda'), findsOneWidget);
    final saved = await db
        .collection('users')
        .doc(studentUid)
        .collection('favorites')
        .get();
    expect(saved.docs, isEmpty);
  });

  testWidgets('encerramento bilateral libera as avaliações dos dois lados', (
    tester,
  ) async {
    final db = await seededFirestore();
    final repo = ContractsRepository(db);
    final id = await real(tester, () => requestAndAccept(repo));

    // Professora pede o encerramento.
    await open(tester, sessionApp(db, asTeacher: true));
    await tab(tester, 'Contratações');
    await tapVisible(tester, find.text('Ana Silva'));
    await tapVisible(tester, find.text('Encerrar contratação'));
    await confirmDialog(tester, 'Pedir encerramento');
    expect(
      find.textContaining('Aguardando a confirmação de Ana Silva'),
      findsOneWidget,
    );
    expect(find.text('Confirmar encerramento'), findsNothing);
    expect(
      find.text('Avaliar aluno (visível só para professores)'),
      findsNothing,
    );

    // Aluna confirma e avalia.
    await open(tester, sessionApp(db, asTeacher: false));
    await tab(tester, 'Contratações');
    await tapVisible(tester, find.text('Tina Costa'));
    expect(
      find.text('Tina Costa pediu para encerrar a contratação.'),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Confirmar encerramento'));
    await confirmDialog(tester, 'Confirmar');
    expect(find.text('Concluída'), findsOneWidget);
    expect(find.text('Contratação concluída.'), findsOneWidget);
    // O aviso some sozinho; antes disso pode cobrir o fim da tela.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Avaliar professor'));
    await tapVisible(tester, find.byKey(const ValueKey('Nota geral-5')));
    await tester.enterText(
      find.byKey(const ValueKey('avaliacao-comentario')),
      'Seu lixo',
    );
    await tapVisible(tester, find.text('Enviar avaliação'));
    expect(find.textContaining('termos ofensivos'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('avaliacao-comentario')),
      'Aulas excelentes!',
    );
    await tapVisible(tester, find.text('Enviar avaliação'));
    expect(find.text('Sua avaliação de Tina Costa'), findsOneWidget);
    final teacher = (await db.collection('teachers').doc(teacherUid).get())
        .data()!;
    expect([teacher['ratingCount'], teacher['ratingAverage']], [1, 5.0]);
    expect(
      (await real(tester, () => repo.watchContract(id).first))!.status,
      ContractStatus.completed,
    );

    // Professora avalia a aluna (privado) e só vê a média agregada.
    // (Em produção o painel lê a média atualizada de teachers/{uid}; aqui o
    // perfil vem de um repositório falso, então a média é conferida no banco.)
    await open(tester, sessionApp(db, asTeacher: true));
    expect(find.textContaining('Sua reputação'), findsOneWidget);
    expect(find.text('Aulas excelentes!'), findsNothing);
    await tab(tester, 'Contratações');
    await tapVisible(tester, find.textContaining('Histórico'));
    await tapVisible(tester, find.text('Ana Silva'));
    await tapVisible(
      tester,
      find.text('Avaliar aluno (visível só para professores)'),
    );
    for (final label in [
      'Experiência geral',
      'Pontualidade',
      'Comunicação',
      'Comprometimento',
    ]) {
      await tapVisible(tester, find.byKey(ValueKey('$label-4')));
    }
    await tapVisible(tester, find.text('Enviar avaliação'));
    expect(find.text('Avaliação do aluno registrada'), findsOneWidget);
    final evaluation = await db.collection('studentEvaluations').doc(id).get();
    expect(evaluation.data()!['punctuality'], 4);
  });
}
