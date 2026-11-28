import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'package:perto_prof/features/search/data/teacher_search_repository.dart';
import 'package:perto_prof/features/search/domain/price_band.dart';
import 'package:perto_prof/features/search/domain/teacher_search_filters.dart';
import 'support/fakes.dart';

Future<void> seed(FakeFirebaseFirestore db, TeacherProfile t) =>
    db.collection('teachers').doc(t.userId).set({
      ...t.editableMap(),
      'userId': t.userId,
      'active': t.active,
      'ratingAverage': t.ratingAverage,
      'ratingCount': t.ratingCount,
      'createdAt': Timestamp.now(),
      'updatedAt': Timestamp.now(),
    });

List<String> ids(TeacherSearchPage page) =>
    page.teachers.map((t) => t.userId).toList();

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreTeacherSearchRepository repo;
  const salvador = TeacherSearchFilters(state: 'BA', city: 'Salvador');

  setUp(() async {
    db = FakeFirebaseFirestore();
    repo = FirestoreTeacherSearchRepository(db);
    for (final t in [
      sampleTeacher('a', rating: 4.2, rate: 45),
      sampleTeacher('b', subjects: ['Matemática', 'Física'], rating: 4.9),
      sampleTeacher('c', subjects: ['Física'], rating: 5, rate: 120),
      sampleTeacher('d', city: 'Feira de Santana', rating: 5),
      sampleTeacher('e', active: false, rating: 5),
      sampleTeacher(
        'f',
        city: 'São Paulo',
        state: 'SP',
        mode: TeachingMode.online,
        rate: 300,
      ),
      sampleTeacher('g', mode: TeachingMode.inPerson, rate: 60, rating: 3),
    ]) {
      await seed(db, t);
    }
  });

  test(
    'cidade + matéria, ordenado por avaliação, sem perfis pausados',
    () async {
      final page = await repo.search(salvador.copyWith(subject: 'MATEMÁTICA'));
      expect(ids(page), ['b', 'a', 'g']);
      expect(page.hasMore, isFalse);
    },
  );

  test('estado e Brasil ampliam a região', () async {
    expect(
      ids(await repo.search(salvador.copyWith(scope: SearchScope.state))),
      containsAll(['a', 'b', 'c', 'd', 'g']),
    );
    final br = await repo.search(
      salvador.copyWith(scope: SearchScope.country, sort: SearchSort.priceDesc),
    );
    expect(ids(br).first, 'f');
    expect(ids(br), isNot(contains('e')));
  });

  test('modalidade online inclui "presencial e online"', () async {
    final page = await repo.search(
      salvador.copyWith(mode: ModeFilter.online, sort: SearchSort.priceAsc),
    );
    expect(ids(page), ['a', 'b', 'c']);
  });

  test('faixas de preço filtram e ordenam por preço', () async {
    final page = await repo.search(
      salvador.copyWith(
        priceBands: {PriceBand.upTo50, PriceBand.from50To100},
        sort: SearchSort.priceAsc,
      ),
    );
    expect(ids(page), ['a', 'g', 'b']);
  });

  test('paginação com startAfterDocument não repete professores', () async {
    final filters = salvador.copyWith(sort: SearchSort.priceAsc);
    final first = await repo.search(filters, pageSize: 2);
    expect(ids(first), ['a', 'g']);
    expect(first.hasMore, isTrue);
    final second = await repo.search(
      filters,
      cursor: first.cursor,
      pageSize: 2,
    );
    expect(ids(second), ['b', 'c']);
    final third = await repo.search(
      filters,
      cursor: second.cursor,
      pageSize: 2,
    );
    expect(ids(third), isEmpty);
    expect(third.hasMore, isFalse);
  });

  test(
    'a consulta nunca pede mais de 50 documentos (limite das regras)',
    () async {
      for (var i = 0; i < 55; i++) {
        await seed(db, sampleTeacher('extra$i', rate: 40));
      }
      final page = await repo.search(salvador, pageSize: 500);
      expect(page.teachers, hasLength(50));
      expect(page.hasMore, isTrue);
    },
  );

  test('documento malformado é ignorado sem derrubar a página', () async {
    await db.collection('teachers').doc('broken').set({
      'active': true,
      'searchKeys': ['cidade:BA:salvador|*'],
      'ratingAverage': 6,
    });
    final page = await repo.search(salvador);
    expect(ids(page), isNot(contains('broken')));
    expect(ids(page), contains('a'));
  });
}
