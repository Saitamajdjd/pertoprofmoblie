import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/theme/app_theme.dart';
import 'package:perto_prof/features/location/presentation/state_city_fields.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/profile/presentation/widgets/availability_editor.dart';
import 'support/interactions.dart';

/// Formulário mínimo que guarda os valores como o ProfileFormScreen.
class Harness extends StatefulWidget {
  const Harness({
    this.state,
    this.city,
    this.slots = const [],
    this.legacy,
    super.key,
  });
  final String? state, city, legacy;
  final List<AvailabilitySlotDraft> slots;

  @override
  State<Harness> createState() => HarnessState();
}

class HarnessState extends State<Harness> {
  final form = GlobalKey<FormState>();
  late String? state = widget.state, city = widget.city;
  late List<AvailabilitySlotDraft> slots = [...widget.slots];
  bool? valid;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: form,
        child: Column(
          children: [
            StateCityFields(
              state: state,
              city: city,
              onChanged: (s, c) => setState(() {
                state = s;
                city = c;
              }),
            ),
            AvailabilityEditor(
              slots: slots,
              legacyText: widget.legacy,
              required: widget.legacy == null,
              onChanged: (value) => setState(() => slots = value),
            ),
            TextButton(
              onPressed: () =>
                  setState(() => valid = form.currentState!.validate()),
              child: const Text('Validar'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<HarnessState> pumpHarness(
  WidgetTester tester, {
  String? state,
  String? city,
  List<AvailabilitySlotDraft> slots = const [],
  String? legacy,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: AppTheme.light,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Harness(state: state, city: city, slots: slots, legacy: legacy),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return tester.state<HarnessState>(find.byType(Harness));
}

Future<void> validate(WidgetTester tester) =>
    tapVisible(tester, find.text('Validar'));

void main() {
  group('Estado e cidade', () {
    testWidgets('cidade fica desabilitada até escolher o estado', (
      tester,
    ) async {
      final harness = await pumpHarness(tester);
      expect(find.text('Selecione o estado primeiro'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('Cidade')));
      expect(find.byKey(const ValueKey('pesquisa-cidade')), findsNothing);
      await validate(tester);
      expect(find.text('Selecione o estado.'), findsOneWidget);
      expect(find.text('Selecione o estado primeiro.'), findsOneWidget);
      expect(harness.valid, isFalse);
    });

    testWidgets('lista mostra só cidades da UF e permite pesquisar', (
      tester,
    ) async {
      final harness = await pumpHarness(tester);
      await selectState(tester, 'Bahia (BA)');
      await tapVisible(tester, find.byKey(const ValueKey('Cidade')));
      expect(find.text('Cidades de Bahia (BA)'), findsOneWidget);
      expect(find.text('417 cidades'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('pesquisa-cidade')),
        'sao paulo',
      );
      await tester.pumpAndSettle();
      // São Paulo (SP) não pertence à Bahia.
      expect(find.text('São Paulo'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('pesquisa-cidade')),
        'terra n',
      );
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Terra Nova'));
      expect(harness.city, 'Terra Nova');
      expect(harness.state, 'BA');
      expect(find.text('Terra Nova'), findsOneWidget);
      expect(find.textContaining('++'), findsNothing);
    });

    testWidgets('trocar o estado limpa a cidade escolhida', (tester) async {
      final harness = await pumpHarness(
        tester,
        state: 'BA',
        city: 'Salvador',
        slots: [
          const AvailabilitySlotDraft(
            weekday: 1,
            startMinute: 480,
            endMinute: 600,
          ),
        ],
      );
      expect(find.text('Salvador'), findsOneWidget);
      await selectState(tester, 'Pernambuco (PE)');
      expect(harness.state, 'PE');
      expect(harness.city, isNull);
      expect(find.text('Salvador'), findsNothing);
      await validate(tester);
      expect(find.text('Selecione a cidade.'), findsOneWidget);
      await selectCity(tester, 'Recife');
      expect(find.text('Selecione a cidade.'), findsNothing);
      await validate(tester);
      expect(harness.valid, isTrue);
    });

    testWidgets('cidade antiga inválida é sinalizada e precisa ser trocada', (
      tester,
    ) async {
      final harness = await pumpHarness(
        tester,
        state: 'BA',
        city: 'Terra nova++++++++++++',
      );
      expect(
        find.textContaining('não está na lista oficial de BA'),
        findsOneWidget,
      );
      await validate(tester);
      expect(find.text('Selecione a cidade na lista de BA.'), findsOneWidget);
      await selectCity(tester, 'Terra Nova');
      expect(harness.city, 'Terra Nova');
      expect(find.textContaining('não está na lista oficial'), findsNothing);
    });

    testWidgets('cidade antiga sem acento passa a usar o nome oficial', (
      tester,
    ) async {
      final harness = await pumpHarness(tester, state: 'SP', city: 'sao paulo');
      expect(harness.city, 'São Paulo');
      expect(find.textContaining('não está na lista oficial'), findsNothing);
    });
  });

  group('Disponibilidade', () {
    testWidgets('cria vários períodos com o seletor de horário', (
      tester,
    ) async {
      final harness = await pumpHarness(tester, state: 'BA', city: 'Salvador');
      expect(find.text('Disponibilidade'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('adicionar-periodo')));
      await tapVisible(tester, find.byKey(const ValueKey('adicionar-periodo')));
      await tapVisible(tester, find.byKey(const ValueKey('adicionar-periodo')));
      expect(find.text('Período 3'), findsOneWidget);
      await pickTime(tester, startButton(1), 8, 0);
      await pickTime(tester, endButton(1), 12, 0);
      await pickTime(tester, startButton(2), 14, 0);
      await pickTime(tester, endButton(2), 18, 0);
      await pickTime(tester, startButton(3), 19, 15);
      await pickTime(tester, endButton(3), 21, 45);
      expect(find.text('De  08:00'), findsOneWidget);
      expect(find.text('Até  21:45'), findsOneWidget);
      await validate(tester);
      expect(harness.valid, isTrue);
      expect(harness.slots.map((s) => s.complete!).map((s) => s.shortLabel), [
        'Seg 08:00–12:00',
        'Ter 14:00–18:00',
        'Qua 19:15–21:45',
      ]);
    });

    testWidgets('mensagens claras para incompleto, invertido e sobreposto', (
      tester,
    ) async {
      final harness = await pumpHarness(tester, state: 'BA', city: 'Salvador');
      await validate(tester);
      expect(
        find.text('Adicione pelo menos um período de disponibilidade.'),
        findsOneWidget,
      );
      await tapVisible(tester, find.byKey(const ValueKey('adicionar-periodo')));
      await validate(tester);
      expect(find.text('Escolha o horário “De” do período 1.'), findsOneWidget);
      await pickTime(tester, startButton(1), 14, 0);
      await pickTime(tester, endButton(1), 9, 0);
      await validate(tester);
      expect(
        find.text('No período 1, o horário “Até” precisa ser depois de “De”.'),
        findsOneWidget,
      );
      await pickTime(tester, endButton(1), 18, 0);
      await tapVisible(tester, find.byKey(const ValueKey('adicionar-periodo')));
      // O novo período começa no dia seguinte; muda para segunda e sobrepõe.
      await tapVisible(tester, find.byKey(const ValueKey('dia-2-2')));
      await tapVisible(tester, find.text('Segunda-feira').last);
      await pickTime(tester, startButton(2), 17, 0);
      await pickTime(tester, endButton(2), 19, 0);
      await validate(tester);
      expect(find.textContaining('se sobrepõem'), findsOneWidget);
      expect(harness.valid, isFalse);
      // Corrigir o horário remove o erro automaticamente.
      await pickTime(tester, startButton(2), 18, 0);
      expect(find.textContaining('se sobrepõem'), findsNothing);
      await validate(tester);
      expect(harness.valid, isTrue);
    });

    testWidgets('edita e remove períodos já cadastrados', (tester) async {
      final harness = await pumpHarness(
        tester,
        state: 'BA',
        city: 'Salvador',
        slots: const [
          AvailabilitySlotDraft(weekday: 1, startMinute: 480, endMinute: 720),
          AvailabilitySlotDraft(weekday: 3, startMinute: 840, endMinute: 1080),
          AvailabilitySlotDraft(weekday: 5, startMinute: 600, endMinute: 660),
        ],
      );
      await pickTime(tester, endButton(1), 11, 30);
      expect(harness.slots.first.endMinute, 690);
      await tapVisible(tester, find.byTooltip('Remover período 1'));
      expect(harness.slots.map((s) => s.weekday), [3, 5]);
      // Após remover, o cartão 1 mostra o dia correto (quarta-feira).
      expect(find.text('Quarta-feira'), findsOneWidget);
      expect(find.text('Segunda-feira'), findsNothing);
      await tapVisible(tester, find.byTooltip('Remover período 2'));
      expect(harness.slots.map((s) => s.weekday), [3]);
      await validate(tester);
      expect(harness.valid, isTrue);
    });

    testWidgets('perfil antigo mostra o texto livre e não exige períodos', (
      tester,
    ) async {
      final harness = await pumpHarness(
        tester,
        state: 'BA',
        city: 'Salvador',
        legacy: 'Segunda à tarde',
      );
      expect(find.textContaining('“Segunda à tarde”'), findsOneWidget);
      await validate(tester);
      expect(harness.valid, isTrue);
    });
  });
}
