import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/text/formatters.dart';
import 'package:perto_prof/core/text/search_normalizer.dart';
import 'package:perto_prof/features/search/domain/price_band.dart';
import 'package:perto_prof/features/search/domain/teacher_search_filters.dart';
import 'support/fakes.dart';

void main() {
  group('normalizeKey', () {
    test('ignora acentos, caixa e espaços', () {
      expect(normalizeKey('  SÃO   Paulo '), 'sao paulo');
      expect(normalizeKey('Matemática'), 'matematica');
      expect(normalizeKey('INGLÊS'), 'ingles');
      expect(normalizeKey('Redação'), 'redacao');
      expect(normalizeKey('Ñandú Ü'), 'nandu u');
      expect(normalizeKey('Feira de Santana'), 'feira de santana');
    });

    test('preserva o comprimento de textos limpos (exigido pelas regras)', () {
      for (final city in [
        'São João del-Rei',
        'Ribeirão Preto',
        'Florianópolis',
        'Goiânia',
        'Maceió',
        'Belém',
      ]) {
        final clean = cleanText(city);
        expect(normalizeKey(clean).length, clean.length, reason: city);
        expect(normalizeKey(clean), normalizeKey(clean).toLowerCase());
      }
    });

    test('cleanText colapsa espaços internos e externos', () {
      expect(cleanText('  Feira   de\tSantana '), 'Feira de Santana');
    });
  });

  test('faixas de preço seguem os limites das regras', () {
    expect(PriceBand.of(0.01), PriceBand.upTo50);
    expect(PriceBand.of(50), PriceBand.upTo50);
    expect(PriceBand.of(50.01), PriceBand.from50To100);
    expect(PriceBand.of(100), PriceBand.from50To100);
    expect(PriceBand.of(150), PriceBand.from100To150);
    expect(PriceBand.of(250), PriceBand.from150To250);
    expect(PriceBand.of(250.5), PriceBand.above250);
    expect(PriceBand.upTo50.key, 'ate50');
    expect(PriceBand.above250.key, 'acima250');
  });

  test(
    'searchKeys: três tokens "*" e três por matéria, na ordem das regras',
    () {
      final teacher = sampleTeacher(
        't1',
        subjects: ['Matemática', 'Inglês'],
        city: 'São Paulo',
        state: 'SP',
      );
      expect(teacher.cityNorm, 'sao paulo');
      expect(teacher.searchKeys, [
        'br|*',
        'uf:SP|*',
        'cidade:SP:sao paulo|*',
        'br|matematica',
        'uf:SP|matematica',
        'cidade:SP:sao paulo|matematica',
        'br|ingles',
        'uf:SP|ingles',
        'cidade:SP:sao paulo|ingles',
      ]);
      expect(teacher.editableMap()['priceBand'], '50a100');
      expect(teacher.editableMap().containsKey('active'), isFalse);
    },
  );

  group('TeacherSearchFilters', () {
    const base = TeacherSearchFilters(state: 'BA', city: 'Salvador');

    test('token de busca por abrangência e matéria', () {
      expect(base.searchKey, 'cidade:BA:salvador|*');
      expect(
        base.copyWith(subject: ' MATEMÁTICA ').searchKey,
        'cidade:BA:salvador|matematica',
      );
      expect(
        base.copyWith(scope: SearchScope.state, subject: 'Física').searchKey,
        'uf:BA|fisica',
      );
      expect(base.copyWith(scope: SearchScope.country).searchKey, 'br|*');
    });

    test('modalidade inclui professores que atendem nas duas formas', () {
      expect(ModeFilter.any.teachingModes, isNull);
      expect(ModeFilter.online.teachingModes, ['online', 'both']);
      expect(ModeFilter.inPerson.teachingModes, ['inPerson', 'both']);
    });

    test('faixas vazias ou completas não geram filtro', () {
      expect(base.priceBandKeys, isNull);
      expect(
        base.copyWith(priceBands: PriceBand.values.toSet()).priceBandKeys,
        isNull,
      );
      expect(
        base
            .copyWith(priceBands: {PriceBand.from100To150, PriceBand.upTo50})
            .priceBandKeys,
        ['ate50', '100a150'],
      );
    });

    test('igualdade considera a matéria normalizada', () {
      expect(
        base.copyWith(subject: 'Matemática'),
        base.copyWith(subject: 'matematica'),
      );
      expect(base.copyWith(sort: SearchSort.priceAsc), isNot(base));
    });
  });

  test('formatação pt-BR', () {
    expect(formatCurrency(80.5), r'R$ 80,50');
    expect(formatCurrency(1234.5), r'R$ 1.234,50');
    expect(formatCurrency(10000), r'R$ 10.000,00');
    expect(formatRating(4.75), '4,8');
    expect(ratingSummary(0, 0), 'Ainda sem avaliações');
    expect(ratingSummary(4.9, 1), '4,9 · 1 avaliação');
    expect(ratingSummary(4.5, 12), '4,5 · 12 avaliações');
  });
}
