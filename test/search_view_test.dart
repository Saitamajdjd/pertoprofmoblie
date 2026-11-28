import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/core/theme/app_palette.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/search/presentation/widgets/teacher_card.dart';
import 'package:perto_prof/features/search/domain/price_band.dart';
import 'package:perto_prof/features/search/domain/teacher_search_filters.dart';
import 'support/fakes.dart';
import 'support/interactions.dart' show selectCity;

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> searchSubject(WidgetTester tester, String subject) async {
  final field = find.byKey(const ValueKey('busca-materia'));
  await tester.ensureVisible(field);
  await tester.enterText(field, subject);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

final teachers = [
  sampleTeacher(
    'marina',
    subjects: ['Matemática', 'Física'],
    rating: 4.9,
    ratingCount: 12,
  ),
  sampleTeacher(
    'rafael',
    name: 'Rafael Almeida',
    subjects: ['Português', 'Redação'],
    rate: 45,
    mode: TeachingMode.inPerson,
  ),
  sampleTeacher(
    'clara',
    name: 'Clara Ribeiro',
    subjects: ['Inglês'],
    rate: 130,
    mode: TeachingMode.online,
    city: 'Feira de Santana',
  ),
  sampleTeacher('pausado', name: 'Paulo Pausado', active: false),
];

/// Última consulta da região (ignora a consulta complementar de aulas online).
TeacherSearchFilters lastLocal(FakeTeacherSearchRepository search) =>
    search.requests.lastWhere(
      (r) => !(r.scope == SearchScope.country && r.mode == ModeFilter.online),
    );

void main() {
  testWidgets('aluno vê professores reais da sua cidade ao entrar', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    expect(session.search.requests.first.searchKey, 'cidade:BA:salvador|*');
    expect(find.text('Professores em Salvador · BA'), findsOneWidget);
    expect(find.text('Marina Costa'), findsOneWidget);
    expect(find.text('Rafael Almeida'), findsOneWidget);
    // Clara (Feira de Santana, online) aparece na mesma lista, depois dos
    // professores da cidade; não há lista ou aba separada por modalidade.
    expect(
      find.text('Aulas online com professores de outras cidades'),
      findsNothing,
    );
    expect(find.text('Clara Ribeiro'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rafael Almeida')).dy,
      lessThan(tester.getTopLeft(find.text('Clara Ribeiro')).dy),
    );
    expect(find.text('Paulo Pausado'), findsNothing);
    expect(find.text('4,9 · 12 avaliações'), findsOneWidget);
    expect(
      find.text('Ainda sem avaliações'),
      findsNWidgets(2),
    ); // Rafael e Clara
    expect(find.textContaining('fictíci'), findsNothing);
    expect(find.text('3 professores encontrados'), findsOneWidget);
  });

  testWidgets('cada cartão indica a modalidade com cor, ícone e texto', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    // Marina: presencial e online (roxo); Rafael: presencial (verde);
    // Clara: online (azul).
    Finder badgeOf(String name, TeachingMode mode) => find.descendant(
      of: find.ancestor(
        of: find.text(name),
        matching: find.byType(TeacherCard),
      ),
      matching: find.byKey(ValueKey('modalidade-${mode.name}')),
    );
    expect(badgeOf('Marina Costa', TeachingMode.both), findsOneWidget);
    expect(badgeOf('Rafael Almeida', TeachingMode.inPerson), findsOneWidget);
    expect(badgeOf('Clara Ribeiro', TeachingMode.online), findsOneWidget);
    for (final (mode, label, icon, color) in [
      (
        TeachingMode.inPerson,
        'Presencial',
        Icons.groups_rounded,
        AppPalette.light.modeInPerson,
      ),
      (
        TeachingMode.online,
        'Online',
        Icons.laptop_rounded,
        AppPalette.light.modeOnline,
      ),
      (
        TeachingMode.both,
        'Presencial e online',
        Icons.devices_other_rounded,
        AppPalette.light.modeBoth,
      ),
    ]) {
      final badge = find.byKey(ValueKey('modalidade-${mode.name}'));
      final text = tester.widget<Text>(
        find.descendant(of: badge, matching: find.text(label)),
      );
      expect(text.style?.color, color);
      final iconWidget = tester.widget<Icon>(
        find.descendant(of: badge, matching: find.byType(Icon)),
      );
      expect(iconWidget.icon, icon);
      expect(iconWidget.color, color);
    }
    // Verde, azul e roxo de fato distintos.
    expect({
      AppPalette.light.modeInPerson,
      AppPalette.light.modeOnline,
      AppPalette.light.modeBoth,
    }, hasLength(3));
  });

  testWidgets('pesquisa ignora acentos e chips selecionam a matéria', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    await searchSubject(tester, 'FISICA');
    expect(lastLocal(session.search).subjectKey, 'fisica');
    expect(find.text('Marina Costa'), findsOneWidget);
    expect(find.text('Rafael Almeida'), findsNothing);
    await tap(tester, find.widgetWithText(FilterChip, 'Redação'));
    expect(lastLocal(session.search).subject, 'Redação');
    expect(find.text('Rafael Almeida'), findsOneWidget);
    expect(find.text('Marina Costa'), findsNothing);
    await tap(tester, find.byTooltip('Limpar pesquisa'));
    expect(find.text('Marina Costa'), findsOneWidget);
    expect(find.text('Rafael Almeida'), findsOneWidget);
  });

  testWidgets('sem resultados na cidade, oferece ampliar para estado e país', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    await searchSubject(tester, 'Inglês');
    // Ninguém de Inglês em Salvador, mas a professora online aparece na lista.
    expect(
      find.text(
        'Nenhum professor nesta região; estes atendem online de outras cidades.',
      ),
      findsOneWidget,
    );
    expect(find.text('Clara Ribeiro'), findsOneWidget);
    expect(find.text('1 professor encontrado'), findsOneWidget);
    await tap(tester, find.text('Buscar em todo o estado (BA)'));
    expect(lastLocal(session.search).searchKey, 'uf:BA|ingles');
    expect(find.text('Professores em BA'), findsOneWidget);
    // Já listada na região do estado: aparece uma única vez.
    expect(find.text('Clara Ribeiro'), findsOneWidget);
    expect(find.textContaining('Nenhum professor nesta região'), findsNothing);
  });

  testWidgets(
    'professores online de outras cidades aparecem; presenciais não',
    (tester) async {
      final session = await studentSession(
        teachers: [
          sampleTeacher(
            'local',
            name: 'Prof Local',
            mode: TeachingMode.inPerson,
          ),
          sampleTeacher(
            'ambos',
            name: 'Prof Ambos SP',
            city: 'São Paulo',
            state: 'SP',
            mode: TeachingMode.both,
          ),
          sampleTeacher(
            'online',
            name: 'Prof Online RJ',
            city: 'Rio de Janeiro',
            state: 'RJ',
            mode: TeachingMode.online,
          ),
          sampleTeacher(
            'presencial',
            name: 'Prof Presencial RJ',
            city: 'Rio de Janeiro',
            state: 'RJ',
            mode: TeachingMode.inPerson,
          ),
        ],
      );
      await tester.pumpWidget(session.app);
      await tester.pumpAndSettle();
      expect(find.text('Prof Local'), findsOneWidget);
      expect(find.text('Prof Ambos SP'), findsOneWidget);
      expect(find.text('Prof Online RJ'), findsOneWidget);
      expect(find.text('Prof Presencial RJ'), findsNothing);
      final online = session.search.requests.last;
      expect(online.searchKey, 'br|*');
      expect(online.mode, ModeFilter.online);
      // Pedindo só aulas presenciais, a seção online some.
      await tap(tester, find.text('Filtros'));
      await tap(tester, find.widgetWithText(ChoiceChip, 'Presencial'));
      await tap(tester, find.text('Aplicar filtros'));
      expect(
        find.text('Aulas online com professores de outras cidades'),
        findsNothing,
      );
      expect(find.text('Prof Ambos SP'), findsNothing);
      expect(find.text('Prof Local'), findsOneWidget);
    },
  );

  testWidgets('filtros de modalidade, preço e ordenação são aplicados', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Filtros'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Estado'));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Presencial'));
    await tap(tester, find.widgetWithText(FilterChip, PriceBand.upTo50.label));
    await tap(tester, find.widgetWithText(ChoiceChip, 'Menor preço'));
    await tap(tester, find.text('Aplicar filtros'));
    final applied = lastLocal(session.search);
    expect(applied.scope, SearchScope.state);
    expect(applied.mode, ModeFilter.inPerson);
    expect(applied.priceBandKeys, ['ate50']);
    expect(applied.sort, SearchSort.priceAsc);
    expect(find.text('Rafael Almeida'), findsOneWidget);
    expect(find.text('Marina Costa'), findsNothing);
    expect(find.text('3'), findsOneWidget); // contador de filtros
  });

  testWidgets('filtros permitem buscar em outra cidade', (tester) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Professores em Salvador · BA'));
    await selectCity(tester, 'Feira de Santana', query: 'FEIRA de');
    await tap(tester, find.text('Aplicar filtros'));
    expect(lastLocal(session.search).searchKey, 'cidade:BA:feira de santana|*');
    expect(find.text('Clara Ribeiro'), findsOneWidget);
  });

  testWidgets('erro de rede mostra mensagem e permite tentar novamente', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    session.search.error = const AppFailure('Sem conexão agora.');
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível buscar agora'), findsOneWidget);
    expect(find.text('Sem conexão agora.'), findsOneWidget);
    session.search.error = null;
    await tap(tester, find.text('Tentar novamente'));
    expect(find.text('Marina Costa'), findsOneWidget);
  });

  testWidgets(
    'índice em construção mostra mensagem correta, sem pedir para remover filtros',
    (tester) async {
      final session = await studentSession(teachers: [...teachers]);
      session.search.error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'failed-precondition',
      );
      await tester.pumpWidget(session.app);
      await tester.pumpAndSettle();
      expect(find.text('Não foi possível buscar agora'), findsOneWidget);
      expect(
        find.text(
          'A busca está sendo preparada pelo servidor. '
          'Tente novamente em alguns minutos.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Remova um filtro'), findsNothing);
      // Índice pronto: "Tentar novamente" passa a listar os professores.
      session.search.error = null;
      await tap(tester, find.text('Tentar novamente'));
      expect(find.text('Marina Costa'), findsOneWidget);
    },
  );

  testWidgets('"Atualizar" mostra professor cadastrado depois da busca', (
    tester,
  ) async {
    final session = await studentSession(teachers: [...teachers]);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    expect(find.text('Novo Professor'), findsNothing);
    session.search.teachers.add(
      sampleTeacher('novo', name: 'Novo Professor', rating: 5),
    );
    final before = session.search.requests.length;
    await tap(tester, find.byTooltip('Atualizar resultados'));
    // Refaz a mesma busca (região + complementar online).
    expect(session.search.requests, hasLength(before + 2));
    expect(lastLocal(session.search), session.search.requests[before - 2]);
    expect(find.text('Novo Professor'), findsOneWidget);
    // Marina, Rafael e Novo (Salvador) + Clara (online, outra cidade).
    expect(find.text('4 professores encontrados'), findsOneWidget);
  });

  testWidgets('puxar para baixo também atualiza os resultados', (tester) async {
    final session = await studentSession(teachers: [...teachers]);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    session.search.teachers.add(
      sampleTeacher('novo', name: 'Novo Professor', rating: 5),
    );
    await tester.fling(
      find.byType(SingleChildScrollView).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Novo Professor'), findsOneWidget);
  });

  testWidgets('carregar mais busca a próxima página', (tester) async {
    final session = await studentSession(
      teachers: [
        for (var i = 0; i < 23; i++)
          sampleTeacher('t$i', name: 'Professor Número $i', rate: 40.0 + i),
      ],
    );
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    expect(find.text('20+ professores encontrados'), findsOneWidget);
    await tap(tester, find.text('Carregar mais professores'));
    expect(find.text('23 professores encontrados'), findsOneWidget);
    expect(find.text('Carregar mais professores'), findsNothing);
  });

  testWidgets('aba Perfil mostra os dados da conta e ações principais', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    await tap(tester, find.text('Perfil').last);
    expect(find.text('Seu perfil'), findsOneWidget);
    expect(find.text('Ana Silva'), findsOneWidget);
    expect(find.text('ana@example.com'), findsOneWidget);
    expect(find.text('Salvador · BA'), findsOneWidget);
    await tap(tester, find.text('Editar perfil'));
    expect(find.text('Salvar alterações'), findsOneWidget);
  });

  testWidgets('trocar de aba preserva a busca sem nova consulta', (
    tester,
  ) async {
    final session = await studentSession(teachers: teachers);
    await tester.pumpWidget(session.app);
    await tester.pumpAndSettle();
    await searchSubject(tester, 'Matemática');
    final requests = session.search.requests.length;
    await tap(tester, find.text('Favoritos').last);
    await tap(tester, find.text('Início').last);
    expect(session.search.requests, hasLength(requests));
    expect(find.text('Marina Costa'), findsOneWidget);
  });
}
