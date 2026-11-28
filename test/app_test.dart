import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'support/fakes.dart';
import 'package:perto_prof/core/navigation/app_routes.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/profile/domain/user_role.dart';

Future<void> openRoute(
  WidgetTester tester,
  String route, {
  Object? arguments,
}) async {
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .pushNamed(route, arguments: arguments);
  await tester.pumpAndSettle();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void expectNoTruncatedText(WidgetTester tester) {
  for (final richText in find.byType(RichText).evaluate()) {
    final paragraph = richText.renderObject! as RenderParagraph;
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: 'Texto truncado: ${paragraph.text.toPlainText()}',
    );
  }
}

/// Sessão de aluno com três professores de Salvador para os testes de layout.
Future<({Widget app})> sampleStudentSession() async {
  final session = await studentSession(
    teachers: [
      sampleTeacher(
        't1',
        subjects: ['Matemática', 'Física'],
        rating: 4.9,
        ratingCount: 12,
        slots: const [
          AvailabilitySlot(weekday: 1, startMinute: 480, endMinute: 720),
          AvailabilitySlot(weekday: 1, startMinute: 840, endMinute: 1080),
          AvailabilitySlot(weekday: 3, startMinute: 840, endMinute: 1080),
          AvailabilitySlot(weekday: 6, startMinute: 540, endMinute: 660),
        ],
      ),
      sampleTeacher(
        't2',
        name: 'Rafael Almeida',
        subjects: ['Português', 'Redação'],
        rate: 55,
      ),
      sampleTeacher(
        't3',
        name: 'Clara Ribeiro',
        subjects: ['Inglês'],
        rate: 70,
        mode: TeachingMode.online,
      ),
    ],
  );
  return (app: session.app);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // Fontes do próprio SDK: métricas reais de texto, sem pacotes ou downloads.
    final configFile = File('.dart_tool/package_config.json').absolute;
    final config =
        jsonDecode(await configFile.readAsString()) as Map<String, dynamic>;
    final flutter = (config['packages'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .singleWhere((package) => package['name'] == 'flutter');
    final flutterPackage = configFile.uri.resolve(flutter['rootUri'] as String);
    final fonts = Uri.parse(
      '${flutterPackage.toString().replaceFirst(RegExp(r'/$'), '')}/',
    ).resolve('../../bin/cache/artifacts/material_fonts/');
    final roboto = FontLoader('Roboto');
    for (final weight in ['regular', 'medium', 'bold', 'black']) {
      roboto.addFont(
        File.fromUri(
          fonts.resolve('roboto-$weight.ttf'),
        ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
      );
    }
    await roboto.load();
    final icons = FontLoader('MaterialIcons');
    icons.addFont(
      File.fromUri(
        fonts.resolve('materialicons-regular.otf'),
      ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
    );
    await icons.load();
  });

  testWidgets('Fluxo aluno, troca de perfil e cadastro real', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Encontrar meu professor'));
    expect(find.text('Continuar como aluno'), findsOneWidget);
    await tapVisible(tester, find.text('Sou professor'));
    expect(find.text('Continuar como professor'), findsOneWidget);
    await tapVisible(tester, find.text('Continuar como professor'));
    expect(find.text('Vamos nos conhecer'), findsOneWidget);
    expect(find.text('Etapa 1 de 2 • Dados pessoais'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Escolha de perfil não oferece mais a demonstração fictícia', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await openRoute(tester, AppRoutes.roleSelection);
    expect(find.textContaining('demonstração'), findsNothing);
    expect(find.text('Já tenho conta. Entrar'), findsOneWidget);
  });

  testWidgets('Ação Sou professor pré-seleciona o perfil e permite voltar', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Sou professor'));
    expect(find.text('Continuar como professor'), findsOneWidget);
    await tapVisible(tester, find.byTooltip('Voltar'));
    expect(find.text('O professor certo, perto de você.'), findsOneWidget);
  });

  testWidgets('Seleção sem perfil inicial exige escolha antes de continuar', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await openRoute(tester, AppRoutes.roleSelection);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    await tapVisible(tester, find.text('Sou aluno'));
    expect(find.text('Selecionado'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(800, 1280),
  ]) {
    for (final scale in [1.0, 2.0, 3.0]) {
      testWidgets(
        'Sem overflow em ${size.width} × ${size.height}, texto $scale',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(testApp());
          await tester.pumpAndSettle();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expectNoTruncatedText(tester);
          await openRoute(
            tester,
            AppRoutes.roleSelection,
            arguments: UserRole.student,
          );
          expect(tester.takeException(), isNull);
          expectNoTruncatedText(tester);
          await openRoute(
            tester,
            AppRoutes.registration,
            arguments: UserRole.student,
          );
          expect(tester.takeException(), isNull);
          expectNoTruncatedText(tester);
          await tester.pumpWidget((await sampleStudentSession()).app);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expectNoTruncatedText(tester);
          await tester.drag(
            find.byType(SingleChildScrollView).last,
            const Offset(0, -1800),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Controles principais respeitam tamanho de toque e semântica', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    await openRoute(tester, AppRoutes.roleSelection);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.pumpWidget((await sampleStudentSession()).app);
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    semantics.dispose();
  });

  testWidgets('Pesquisa permanece utilizável com teclado em tela pequena', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget((await sampleStudentSession()).app);
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('busca-materia'));
    await tapVisible(tester, field);
    await tester.enterText(field, 'fisica');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Marina Costa'), findsOneWidget);
    expect(find.text('Clara Ribeiro'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  if (const bool.fromEnvironment('CAPTURE')) {
    testWidgets('Exporta prévias renderizadas pelo Flutter', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final boundaryKey = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(key: boundaryKey, child: testApp()),
      );
      await tester.pumpAndSettle();
      Future<void> capture(String name) async {
        // Recompõe todas as camadas, inclusive as retidas durante transições.
        for (final renderObject in tester.allRenderObjects) {
          renderObject.markNeedsPaint();
        }
        await tester.pump();
        await tester.runAsync(() async {
          final boundary =
              boundaryKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory('docs/previews').create(recursive: true);
          await File(
            'docs/previews/$name.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await capture('onboarding');
      await openRoute(
        tester,
        AppRoutes.roleSelection,
        arguments: UserRole.student,
      );
      await capture('perfil');
      await openRoute(
        tester,
        AppRoutes.registration,
        arguments: UserRole.student,
      );
      await capture('cadastro-previa');
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundaryKey,
          child: (await sampleStudentSession()).app,
        ),
      );
      await tester.pumpAndSettle();
      await capture('home');
      await tester.ensureVisible(find.text('Marina Costa'));
      await tester.pumpAndSettle();
      await capture('home-professores');
      await tester.tap(find.text('Marina Costa'));
      await tester.pumpAndSettle();
      await capture('professor-detalhes');
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      await capture('professor-disponibilidade');
    });
  }
}
