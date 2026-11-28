import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/teacher_detail/presentation/teacher_detail_screen.dart';
import 'support/fakes.dart';
import 'support/interactions.dart';

const slots = [
  AvailabilitySlot(weekday: 1, startMinute: 480, endMinute: 720),
  AvailabilitySlot(weekday: 1, startMinute: 840, endMinute: 1080),
  AvailabilitySlot(weekday: 6, startMinute: 540, endMinute: 660),
];

final marina = sampleTeacher(
  'uid-marina-123',
  subjects: ['Matemática', 'Física'],
  rating: 4.9,
  ratingCount: 12,
  slots: slots,
);
final rafael = sampleTeacher(
  'uid-rafael-456',
  name: 'Rafael Almeida',
  subjects: ['Redação'],
  rate: 55,
  mode: TeachingMode.online,
  availability: 'Noites, combinar pelo chat',
);

Future<FakeTeacherDirectoryRepository> openDetail(
  WidgetTester tester,
  String name, {
  List<TeacherProfile>? teachers,
  void Function(FakeTeacherDirectoryRepository)? before,
}) async {
  final session = await studentSession(teachers: teachers ?? [marina, rafael]);
  before?.call(session.directory);
  await tester.pumpWidget(session.app);
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text(name));
  return session.directory;
}

void expectNoTruncatedText(WidgetTester tester) {
  for (final element in find.byType(RichText).evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    expect(
      paragraph.didExceedMaxLines,
      isFalse,
      reason: paragraph.text.toPlainText(),
    );
  }
}

void main() {
  testWidgets('cartão da busca abre o perfil completo lido do Firestore', (
    tester,
  ) async {
    final directory = await openDetail(tester, 'Marina Costa');
    expect(find.byType(TeacherDetailScreen), findsOneWidget);
    expect(directory.requests, ['uid-marina-123']);
    expect(find.text('Professor'), findsOneWidget);
    expect(find.text('Marina Costa'), findsOneWidget);
    expect(find.text('Salvador · BA'), findsOneWidget);
    expect(find.text('Matemática'), findsOneWidget);
    expect(find.text('Física'), findsOneWidget);
    expect(find.text(r'R$ 80,00'), findsOneWidget);
    expect(find.text('Presencial e online'), findsOneWidget);
    expect(find.text(marina.bio), findsOneWidget);
    expect(find.text('Licenciatura em Matemática'), findsOneWidget);
    expect(find.text(marina.qualifications), findsOneWidget);
    expect(find.text('4,9 · 12 avaliações'), findsOneWidget);
    // Disponibilidade estruturada, agrupada por dia.
    expect(find.text('Segunda-feira'), findsOneWidget);
    expect(find.text('08:00 às 12:00\n14:00 às 18:00'), findsOneWidget);
    expect(find.text('Sábado'), findsOneWidget);
    expect(find.text('09:00 às 11:00'), findsOneWidget);
    // Nada privado ou interno na tela.
    expect(find.textContaining('uid-'), findsNothing);
    expect(find.textContaining('@'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sem avaliações reais, não exibe nota nem contagem', (
    tester,
  ) async {
    await openDetail(tester, 'Rafael Almeida');
    expect(find.textContaining('avaliaç'), findsNothing);
    expect(find.textContaining('Ainda sem'), findsNothing);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
    expect(find.text('Nenhum comentário publicado até agora.'), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
  });

  testWidgets('perfil antigo mostra a disponibilidade em texto', (
    tester,
  ) async {
    await openDetail(tester, 'Rafael Almeida');
    expect(find.text('Noites, combinar pelo chat'), findsOneWidget);
    expect(find.text('Descrição informada pelo professor.'), findsOneWidget);
  });

  testWidgets('perfil pausado depois da busca não aparece como disponível', (
    tester,
  ) async {
    await openDetail(
      tester,
      'Marina Costa',
      before: (directory) => directory.teachers['uid-marina-123'] =
          sampleTeacher('uid-marina-123', active: false, slots: slots),
    );
    expect(find.text('Perfil indisponível no momento'), findsOneWidget);
    expect(find.text(marina.bio), findsNothing);
    expect(find.text(r'R$ 80,00'), findsNothing);
    await tapVisible(tester, find.text('Voltar para a busca'));
    expect(find.text('O que vamos\naprender hoje?'), findsOneWidget);
  });

  testWidgets('professor removido mostra "não encontrado"', (tester) async {
    await openDetail(
      tester,
      'Marina Costa',
      before: (directory) => directory.teachers.remove('uid-marina-123'),
    );
    expect(find.text('Professor não encontrado'), findsOneWidget);
  });

  testWidgets('erro de rede permite tentar novamente', (tester) async {
    late FakeTeacherDirectoryRepository repo;
    await openDetail(
      tester,
      'Marina Costa',
      before: (directory) {
        repo = directory;
        directory.error = const AppFailure('Sem conexão agora.');
      },
    );
    expect(find.text('Não foi possível carregar o perfil'), findsOneWidget);
    expect(find.text('Sem conexão agora.'), findsOneWidget);
    repo.error = null;
    await tapVisible(tester, find.text('Tentar novamente'));
    expect(find.text(marina.bio), findsOneWidget);
    expect(repo.requests, hasLength(2));
  });

  for (final size in [const Size(320, 568), const Size(1280, 800)]) {
    for (final scale in [1.0, 3.0]) {
      testWidgets('detalhes sem overflow em $size, texto $scale', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openDetail(tester, 'Marina Costa');
        expect(tester.takeException(), isNull);
        expectNoTruncatedText(tester);
        await tester.drag(
          find.byType(SingleChildScrollView).last,
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('09:00 às 11:00'), findsOneWidget);
      });
    }
  }
}
