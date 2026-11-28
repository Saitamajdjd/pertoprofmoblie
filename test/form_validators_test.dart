import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/validation/form_validators.dart';

void main() {
  test('valida nome, e-mail, senha, confirmação, cidade e UF', () {
    expect(FormValidators.fullName('Ana Silva'), isNull);
    expect(FormValidators.fullName('Ana'), isNotNull);
    expect(FormValidators.email(' ana@example.com '), isNull);
    for (final email in ['', 'ana', 'ana@', 'ana @example.com']) {
      expect(FormValidators.email(email), isNotNull);
    }
    expect(FormValidators.password('1234567'), isNotNull);
    expect(FormValidators.password('Senha123!'), isNull);
    expect(FormValidators.confirmPassword('abc', 'xyz'), isNotNull);
    expect(FormValidators.confirmPassword('abc', 'abc'), isNull);
    expect(FormValidators.requiredText(' '), isNotNull);
    expect(FormValidators.state('BA'), isNull);
    expect(FormValidators.state('XX'), isNotNull);
  });
  test('valor em reais válido, positivo, finito e limitado', () {
    expect(FormValidators.parseRate('80,50'), 80.5);
    expect(FormValidators.parseRate('80.5'), 80.5);
    for (final rate in [
      '0',
      '-1',
      'NaN',
      'Infinity',
      '1e4',
      '10.123',
      '1.000,00',
      '10000,01',
      'abc',
      '',
    ]) {
      expect(FormValidators.hourlyRate(rate), isNotNull, reason: rate);
    }
  });
  test('matérias são limitadas, deduplicadas e sem itens vazios', () {
    expect(FormValidators.parseSubjects(' Matemática, Inglês, Matemática, '), [
      'Matemática',
      'Inglês',
    ]);
    expect(FormValidators.subjects('Matemática, Inglês'), isNull);
    expect(FormValidators.subjects(''), isNotNull);
    expect(
      FormValidators.subjects(List.generate(11, (i) => 'Matéria $i').join(',')),
      isNotNull,
    );
  });
}
