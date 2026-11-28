import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/theme/app_theme.dart';
import 'package:perto_prof/core/theme/app_tokens.dart';
import 'package:perto_prof/core/time/clock.dart';
import 'package:perto_prof/features/contracts/application/contracts_providers.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/contracts/presentation/widgets/contract_widgets.dart';
import 'package:perto_prof/features/lessons/presentation/lesson_widgets.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/shared/widgets/async_value_view.dart';
import 'package:perto_prof/shared/widgets/page_body.dart';
import 'support/etapa_c.dart';
import 'support/interactions.dart';
import 'support/lessons.dart';

/// Duas aulas com conteúdos de tamanhos diferentes (uma online com link
/// longo, uma presencial sem link): antes da correção, cada cartão tinha uma
/// largura e ficava centralizado em posição diferente.
Future<String> seedTwoLessons(WidgetTester tester, dynamic db) =>
    real(tester, () async {
      final repo = ContractsRepository(db);
      final id = await requestAndAccept(repo);
      final c = (await repo.watchContract(id).first)!;
      for (final (hours, url, mode) in [
        (
          30,
          'https://meet.example.com/uma-reuniao-com-um-link-bem-comprido',
          TeachingMode.online,
        ),
        (54, null, TeachingMode.inPerson),
      ]) {
        final start = hoursAhead(hours);
        await repo.createProposal(
          c,
          teacherUid,
          ProposalInput(
            startAt: start,
            endAt: start.add(const Duration(hours: 1)),
            meetingUrl: url,
            mode: mode,
          ),
        );
        final p = (await repo.watchProposals(id).first).values.firstWhere(
          (p) => p.startAt == start,
        );
        await repo.respondProposal(c, studentUid, p, ProposalStatus.accepted);
      }
      return id;
    });

/// Todos os itens têm a largura do conteúdo da página e a mesma margem.
void expectAligned(WidgetTester tester, Finder items, double screenWidth) {
  final content = (screenWidth - 2 * AppTokens.pagePadding).clamp(
    0.0,
    AppTokens.contentWidth,
  );
  final left = (screenWidth - content) / 2;
  final rects = [
    for (final e in items.evaluate()) tester.getRect(find.byWidget(e.widget)),
  ];
  expect(rects, isNotEmpty);
  for (final r in rects) {
    expect(r.width, moreOrLessEquals(content, epsilon: 0.5));
    expect(r.left, moreOrLessEquals(left, epsilon: 0.5));
  }
}

void main() {
  for (final width in [320.0, 390.0, 768.0, 1280.0]) {
    testWidgets('agenda e contratações alinhadas em ${width.toInt()} px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final db = await seededFirestore();
      await seedTwoLessons(tester, db);
      final clock = TestClock(DateTime.now());
      await openApp(tester, app(db, clock, asTeacher: true));

      await tapVisible(tester, find.text('Agenda').last);
      expect(tester.takeException(), isNull);
      expect(find.byType(LessonTile), findsNWidgets(2));
      expectAligned(tester, find.byType(LessonTile), width);
      // O título começa na mesma margem dos cartões.
      final title = tester.getRect(find.text('Agenda de aulas'));
      final firstCard = tester.getRect(find.byType(LessonTile).first);
      expect(title.left, moreOrLessEquals(firstCard.left, epsilon: 0.5));

      await tapVisible(tester, find.text('Contratações').last);
      expect(tester.takeException(), isNull);
      expectAligned(tester, find.byType(ContractTile), width);
    });
  }

  testWidgets('aluno em 320 px com texto ampliado: telas novas sem overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final db = await seededFirestore();
    await seedTwoLessons(tester, db);
    final clock = TestClock(DateTime.now());
    await openApp(tester, app(db, clock, asTeacher: false));
    for (final tab in ['Favoritos', 'Contratações', 'Avisos', 'Perfil']) {
      await tapVisible(tester, find.text(tab).last);
      expect(tester.takeException(), isNull, reason: tab);
    }
    await tapVisible(tester, find.text('Minhas aulas'));
    expect(tester.takeException(), isNull);
    expectAligned(tester, find.byType(LessonTile), 320);
    await tapVisible(tester, find.byKey(const ValueKey('agenda-historico')));
    expect(tester.takeException(), isNull);
  });

  testWidgets('botões de tipos diferentes têm a mesma altura', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Wrap(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Aceitar')),
              OutlinedButton(onPressed: () {}, child: const Text('Recusar')),
              TextButton(onPressed: () {}, child: const Text('Depois')),
            ],
          ),
        ),
      ),
    );
    final heights = {
      for (final type in [FilledButton, OutlinedButton, TextButton])
        tester.getSize(find.byType(type)).height,
    };
    expect(heights, {AppTokens.buttonHeight});
  });

  testWidgets(
    'PageBody: conteúdo ocupa a largura da página e fica centralizado',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PageBody(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text('curto', key: ValueKey('curto'))],
              ),
            ),
          ),
        ),
      );
      final column = tester.getRect(find.byType(Column));
      expect(column.width, AppTokens.contentWidth);
      expect(column.left, (1280 - AppTokens.contentWidth) / 2);
      // Texto curto alinhado à esquerda do conteúdo, não ao centro da tela.
      expect(
        tester.getRect(find.byKey(const ValueKey('curto'))).left,
        column.left,
      );
    },
  );

  group('"Tentar novamente" padronizado', () {
    Widget host(Widget child) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

    testWidgets('erro mostra mensagem compreensível e repete a operação', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        host(
          AsyncValueView<List<int>>(
            value: AsyncError(
              FirebaseException(plugin: 'x', code: 'unavailable'),
              StackTrace.empty,
            ),
            onRetry: () => retries++,
            loadingLabel: 'Carregando',
            data: (_) => const Text('dados'),
          ),
        ),
      );
      expect(find.text('Não foi possível carregar'), findsOneWidget);
      expect(
        find.text(
          'Não foi possível conectar. Confira sua internet e tente novamente.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Tentar novamente'));
      expect(retries, 1);
    });

    testWidgets('durante a nova tentativa: progresso e botão desativado', (
      tester,
    ) async {
      var retries = 0;
      await tester.pumpWidget(
        host(RetryButton(onRetry: () => retries++, retrying: true)),
      );
      expect(find.text('Tentando…'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      expect(retries, 0, reason: 'sem pedidos duplicados');
    });

    testWidgets('falha ao atualizar mantém os dados exibidos', (tester) async {
      await tester.pumpWidget(
        host(
          Column(
            children: [
              LoadErrorView(
                error: FirebaseException(plugin: 'x', code: 'unavailable'),
                onRetry: () {},
                compact: true,
              ),
              const Text('dados anteriores'),
            ],
          ),
        ),
      );
      expect(find.text('dados anteriores'), findsOneWidget);
      expect(find.text('Tentar novamente'), findsOneWidget);
    });

    testWidgets('contratações e avisos: erro real seguido de nova tentativa', (
      tester,
    ) async {
      final db = await seededFirestore();
      var failing = true;
      var contractCalls = 0;
      final clock = TestClock(DateTime.now());
      await openApp(
        tester,
        sessionApp(
          db,
          asTeacher: false,
          extra: [
            clockProvider.overrideWithValue(clock.call),
            myContractsProvider.overrideWith((ref) {
              contractCalls++;
              return failing
                  ? Stream.error(
                      FirebaseException(
                        plugin: 'cloud_firestore',
                        code: 'permission-denied',
                      ),
                    )
                  : Stream.value(const <Contract>[]);
            }),
          ],
        ),
      );
      await tapVisible(tester, find.text('Contratações').last);
      // O Riverpod tenta de novo sozinho algumas vezes antes do erro final.
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Não foi possível acessar seus dados'),
        findsOneWidget,
      );
      failing = false;
      final before = contractCalls;
      await tapVisible(tester, find.byKey(const ValueKey('tentar-novamente')));
      expect(contractCalls, before + 1);
      expect(find.text('Nenhuma solicitação pendente'), findsOneWidget);
    });
  });
}
