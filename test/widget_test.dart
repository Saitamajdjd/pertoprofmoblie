import 'package:flutter_test/flutter_test.dart';
import 'support/fakes.dart';

void main() {
  testWidgets('Boas-vindas disponíveis sem sessão', (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();
    expect(find.text('Encontrar meu professor'), findsOneWidget);
    expect(find.text('Sou professor'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
