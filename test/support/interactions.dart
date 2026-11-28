import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Escolhe a UF no seletor de estado (rótulo "Bahia (BA)").
Future<void> selectState(WidgetTester tester, String label) async {
  await tapVisible(tester, find.byKey(const ValueKey('Estado')).last);
  // O menu constrói só os itens visíveis: rola até a UF, como o usuário faria.
  await tester.scrollUntilVisible(
    find.text(label),
    120,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// Abre a lista de municípios, pesquisa e escolhe [city].
Future<void> selectCity(
  WidgetTester tester,
  String city, {
  String? query,
}) async {
  await tapVisible(tester, find.byKey(const ValueKey('Cidade')).last);
  await tester.enterText(
    find.byKey(const ValueKey('pesquisa-cidade')),
    query ?? city,
  );
  await tester.pumpAndSettle();
  await tapVisible(
    tester,
    find.descendant(of: find.byType(ListTile), matching: find.text(city)).first,
  );
}

/// Escolhe um horário no seletor nativo usando o modo de digitação do próprio
/// TimePicker (o mesmo diálogo que o usuário vê).
Future<void> pickTime(
  WidgetTester tester,
  Finder button,
  int hour,
  int minute,
) async {
  await tapVisible(tester, button);
  await tester.tap(find.byIcon(Icons.keyboard_outlined));
  await tester.pumpAndSettle();
  final fields = find.descendant(
    of: find.byType(Dialog),
    matching: find.byType(TextField),
  );
  await tester.enterText(fields.at(0), hour.toString().padLeft(2, '0'));
  await tester.enterText(fields.at(1), minute.toString().padLeft(2, '0'));
  await tester.tap(find.text('Confirmar'));
  await tester.pumpAndSettle();
}

/// Botões "De"/"Até" do período [period] (1, 2, ...).
Finder startButton(int period) => find.byKey(ValueKey('de-$period'));
Finder endButton(int period) => find.byKey(ValueKey('ate-$period'));
