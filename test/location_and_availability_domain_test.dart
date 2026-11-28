import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/text/search_normalizer.dart';
import 'package:perto_prof/features/location/application/location_providers.dart';
import 'package:perto_prof/features/location/domain/brazil_locations.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'support/fakes.dart';

AvailabilitySlotDraft d(int? day, int? start, int? end) =>
    AvailabilitySlotDraft(weekday: day, startMinute: start, endMinute: end);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('base de municípios (IBGE, asset local)', () {
    late BrazilLocations locations;
    setUpAll(() async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      locations = await container.read(brazilLocationsProvider.future);
    });

    test('27 UFs com nome e todos os municípios', () {
      expect(locations.states, hasLength(27));
      expect(locations.stateOf('BA')!.label, 'Bahia (BA)');
      final total = locations.states.fold<int>(
        0,
        (sum, s) => sum + locations.citiesOf(s.uf).length,
      );
      expect(total, greaterThan(5500));
      expect(locations.citiesOf('SP'), contains('São Paulo'));
      expect(locations.citiesOf('BA'), contains('Terra Nova'));
      expect(locations.citiesOf('XX'), isEmpty);
    });

    test('toda cidade gera chave compatível com as regras da busca', () {
      for (final state in locations.states) {
        for (final city in locations.citiesOf(state.uf)) {
          final key = normalizeKey(city);
          expect(key.length, city.length, reason: '${state.uf}: $city');
          expect(key, key.toLowerCase(), reason: city);
          expect(cleanText(city), city, reason: city);
        }
      }
    });

    test('cidades pertencem somente à UF escolhida', () {
      expect(locations.contains('BA', 'Salvador'), isTrue);
      expect(locations.contains('PE', 'Salvador'), isFalse);
      expect(locations.contains('BA', 'Terra nova++++++++++++'), isFalse);
    });

    test('pesquisa ignora acentos e prioriza o início do nome', () {
      final results = locations.search('SP', 'sao paulo');
      expect(results.first, 'São Paulo');
      expect(locations.search('BA', 'FEIRA DE S').first, 'Feira de Santana');
      expect(locations.search('BA', 'feira'), contains('Feira de Santana'));
      expect(locations.search('BA', 'zzzz'), isEmpty);
      expect(locations.search('BA', ''), locations.citiesOf('BA'));
    });

    test('nome digitado em perfis antigos é reconhecido quando possível', () {
      expect(locations.canonicalCity('BA', 'salvador'), 'Salvador');
      expect(locations.canonicalCity('SP', ' SAO  PAULO '), 'São Paulo');
      expect(locations.canonicalCity('BA', 'Terra nova++++++++++++'), isNull);
    });
  });

  group('validação da disponibilidade', () {
    test('exige ao menos um período quando obrigatório', () {
      expect(
        validateAvailability([], required: true),
        'Adicione pelo menos um período de disponibilidade.',
      );
      expect(validateAvailability([], required: false), isNull);
    });

    test('bloqueia períodos incompletos', () {
      expect(
        validateAvailability([d(null, 480, 600)], required: true),
        'Escolha o dia do período 1.',
      );
      expect(
        validateAvailability([d(1, null, 600)], required: true),
        contains('“De”'),
      );
      expect(
        validateAvailability([d(1, 480, 720), d(2, 480, null)], required: true),
        'Escolha o horário “Até” do período 2.',
      );
    });

    test('horário final precisa ser posterior ao inicial', () {
      expect(
        validateAvailability([d(1, 720, 720)], required: true),
        contains('depois de “De”'),
      );
      expect(
        validateAvailability([d(1, 720, 480)], required: true),
        contains('depois de “De”'),
      );
    });

    test('impede duplicados e sobreposição no mesmo dia', () {
      expect(
        validateAvailability([d(1, 480, 720), d(1, 480, 720)], required: true),
        'Os períodos 1 e 2 são iguais. Remova um deles.',
      );
      expect(
        validateAvailability([d(1, 480, 720), d(1, 600, 900)], required: true),
        contains('se sobrepõem (segunda-feira)'),
      );
      // Encostados não se sobrepõem; mesmo horário em outro dia é permitido.
      expect(
        validateAvailability([
          d(1, 480, 720),
          d(1, 720, 900),
          d(2, 480, 720),
        ], required: true),
        isNull,
      );
    });

    test('limite de 20 períodos (mesmo limite das regras)', () {
      final many = [for (var i = 0; i < 21; i++) d(1, i * 60, i * 60 + 30)];
      expect(
        validateAvailability(many, required: true),
        'Cadastre no máximo 20 períodos.',
      );
    });
  });

  group('gravação e leitura dos períodos', () {
    test('resumo legível e ordenado para versões antigas do app', () {
      const slots = [
        AvailabilitySlot(weekday: 2, startMinute: 840, endMinute: 1080),
        AvailabilitySlot(weekday: 1, startMinute: 480, endMinute: 720),
      ];
      expect(
        AvailabilitySlot.summarize(slots),
        'Seg 08:00–12:00; Ter 14:00–18:00',
      );
      final twenty = [
        for (var i = 0; i < 20; i++)
          AvailabilitySlot(
            weekday: (i % 7) + 1,
            startMinute: i * 60,
            endMinute: i * 60 + 59,
          ),
      ];
      expect(AvailabilitySlot.summarize(twenty).length, lessThan(500));
    });

    test('leitura defensiva ignora entradas malformadas', () {
      final parsed = AvailabilitySlot.parseList([
        {'weekday': 3, 'startMinute': 600, 'endMinute': 660},
        {'weekday': 1, 'startMinute': 480, 'endMinute': 720},
        {'weekday': 9, 'startMinute': 480, 'endMinute': 720},
        {'weekday': 1, 'startMinute': 720, 'endMinute': 480},
        {'weekday': '1', 'startMinute': 480, 'endMinute': 720},
        'segunda',
        null,
      ]);
      expect(parsed.map((s) => s.weekday), [1, 3]);
      expect(AvailabilitySlot.parseList('texto'), isEmpty);
      expect(AvailabilitySlot.parseList(null), isEmpty);
    });

    test('perfil antigo mantém o texto livre e não grava períodos', () {
      final legacy = sampleTeacher('t1', availability: 'Manhãs, sob consulta');
      expect(legacy.hasLegacyAvailability, isTrue);
      expect(legacy.editableMap().containsKey('availabilitySlots'), isFalse);
      expect(legacy.editableMap()['availability'], 'Manhãs, sob consulta');
    });

    test('perfil novo grava lista de objetos e resumo', () {
      final teacher = sampleTeacher(
        't1',
        slots: const [
          AvailabilitySlot(weekday: 5, startMinute: 600, endMinute: 690),
          AvailabilitySlot(weekday: 1, startMinute: 480, endMinute: 720),
        ],
      );
      final map = teacher.editableMap();
      expect(map['availabilitySlots'], [
        {'weekday': 1, 'startMinute': 480, 'endMinute': 720},
        {'weekday': 5, 'startMinute': 600, 'endMinute': 690},
      ]);
      expect(map['availability'], 'Seg 08:00–12:00; Sex 10:00–11:30');
      final read = TeacherProfile.fromMap({
        ...map,
        'userId': 't1',
        'ratingAverage': 0,
        'ratingCount': 0,
      });
      expect(read.availabilitySlots, hasLength(2));
      expect(read.hasLegacyAvailability, isFalse);
    });
  });
}
