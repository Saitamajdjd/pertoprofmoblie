import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/features/auth/domain/auth_identity.dart';
import 'package:perto_prof/features/profile/data/profile_repository.dart';
import 'package:perto_prof/features/profile/domain/availability_slot.dart';
import 'package:perto_prof/features/profile/domain/profile_draft.dart';
import 'package:perto_prof/features/profile/domain/teacher_profile.dart';
import 'support/fakes.dart';

void main() {
  const identity = AuthIdentity(
    uid: 'uid-1',
    email: 'ana@example.com',
    emailVerified: true,
  );
  test('aluno salvo por UID com timestamps e sem senha', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, studentDraft());
    final data = (await db.collection('users').doc(identity.uid).get()).data()!;
    expect(data['role'], 'student');
    expect(data['createdAt'], isA<Timestamp>());
    expect(data.keys, isNot(contains('password')));
    expect(data['termsVersion'], '2026-11-28');
    expect((await repo.load(identity.uid))!.user.fullName, 'Ana Silva');
    expect((await db.collection('teachers').get()).docs, isEmpty);
  });
  test(
    'professor salva os dois documentos e retentativa preserva criação',
    () async {
      final db = FakeFirebaseFirestore();
      final repo = FirestoreProfileRepository(db);
      await repo.complete(identity, teacherDraft());
      final first = (await db.collection('users').doc(identity.uid).get())
          .data()!['createdAt'];
      await repo.complete(identity, teacherDraft());
      expect((await db.collection('users').get()).docs, hasLength(1));
      expect((await db.collection('teachers').get()).docs, hasLength(1));
      expect(
        (await db.collection('users').doc(identity.uid).get())
            .data()!['createdAt'],
        first,
      );
      final professional =
          (await db.collection('teachers').doc(identity.uid).get()).data()!;
      expect(professional.keys, isNot(contains('email')));
      expect(professional['ratingAverage'], 0);
      expect(professional['ratingCount'], 0);
      expect((await repo.load(identity.uid))!.teacher!.subjects, [
        'Matemática',
      ]);
    },
  );
  test('edição preserva estatísticas do servidor', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, teacherDraft());
    await db.collection('teachers').doc(identity.uid).update({
      'ratingAverage': 4.5,
      'ratingCount': 2,
    });
    await repo.update(identity, teacherDraft());
    final data = (await db.collection('teachers').doc(identity.uid).get())
        .data()!;
    expect(data['ratingAverage'], 4.5);
    expect(data['ratingCount'], 2);
    expect((await repo.load(identity.uid))!.user.uid, identity.uid);
  });
  test('professor novo nasce ativo e com campos de busca', () async {
    final db = FakeFirebaseFirestore();
    await FirestoreProfileRepository(db).complete(identity, teacherDraft());
    final data = (await db.collection('teachers').doc(identity.uid).get())
        .data()!;
    expect(data['active'], isTrue);
    expect(data['cityNorm'], 'salvador');
    expect(data['priceBand'], '50a100');
    expect(data['searchKeys'], contains('cidade:BA:salvador|matematica'));
  });

  test('edição preserva a pausa e recalcula os campos de busca', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, teacherDraft());
    await db.collection('teachers').doc(identity.uid).update({'active': false});
    final draft = teacherDraft();
    final edited = ProfileDraft(
      fullName: draft.fullName,
      city: 'Feira de Santana',
      state: 'BA',
      role: draft.role,
      acceptedTerms: true,
      teacher: TeacherProfile(
        userId: identity.uid,
        publicName: 'Ana Silva',
        subjects: const ['Física'],
        education: 'Licenciatura',
        qualifications: 'Ensino médio',
        bio: 'Aulas personalizadas de física para o ensino médio e ENEM.',
        hourlyRate: 160,
        teachingMode: TeachingMode.online,
        availability: 'Sábados',
        city: 'Feira de Santana',
        state: 'BA',
      ),
    );
    await repo.update(identity, edited);
    final data = (await db.collection('teachers').doc(identity.uid).get())
        .data()!;
    expect(data['active'], isFalse);
    expect(data['priceBand'], '150a250');
    expect(data['searchKeys'], contains('cidade:BA:feira de santana|fisica'));
    expect(data['searchKeys'], isNot(contains('br|matematica')));
  });

  test(
    'períodos são gravados como lista de objetos com resumo legível',
    () async {
      final db = FakeFirebaseFirestore();
      final repo = FirestoreProfileRepository(db);
      await repo.complete(identity, teacherDraft());
      final base = teacherDraft();
      final t = base.teacher!;
      final withSlots = ProfileDraft(
        fullName: base.fullName,
        city: base.city,
        state: base.state,
        role: base.role,
        acceptedTerms: true,
        teacher: TeacherProfile(
          userId: t.userId,
          publicName: t.publicName,
          subjects: t.subjects,
          education: t.education,
          qualifications: t.qualifications,
          bio: t.bio,
          hourlyRate: t.hourlyRate,
          teachingMode: t.teachingMode,
          availability: 'Seg 08:00–12:00',
          availabilitySlots: const [
            AvailabilitySlot(weekday: 1, startMinute: 480, endMinute: 720),
          ],
          city: t.city,
          state: t.state,
        ),
      );
      await repo.update(identity, withSlots);
      final data = (await db.collection('teachers').doc(identity.uid).get())
          .data()!;
      expect(data['availabilitySlots'], [
        {'weekday': 1, 'startMinute': 480, 'endMinute': 720},
      ]);
      expect(data['availability'], 'Seg 08:00–12:00');
      // A busca da Etapa A continua com os mesmos campos.
      expect(data['searchKeys'], contains('cidade:BA:salvador|matematica'));
      final loaded = (await repo.load(identity.uid))!.teacher!;
      expect(loaded.availabilitySlots.single.shortLabel, 'Seg 08:00–12:00');
    },
  );

  test('perfil antigo sem períodos mantém o texto e não grava lista', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, teacherDraft());
    await repo.update(identity, teacherDraft());
    final data = (await db.collection('teachers').doc(identity.uid).get())
        .data()!;
    expect(data['availability'], 'Segunda à tarde');
    expect(data.containsKey('availabilitySlots'), isFalse);
    expect(
      (await repo.load(identity.uid))!.teacher!.hasLegacyAvailability,
      isTrue,
    );
  });

  test('migração completa perfis antigos uma única vez', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, teacherDraft());
    final ref = db.collection('teachers').doc(identity.uid);
    await ref.update({
      'active': FieldValue.delete(),
      'cityNorm': FieldValue.delete(),
      'searchKeys': FieldValue.delete(),
      'priceBand': FieldValue.delete(),
      'city': 'Salvador ',
    });
    await db.collection('users').doc(identity.uid).update({
      'city': 'Salvador ',
    });
    expect((await repo.load(identity.uid))!.teacher!.hasSearchFields, isFalse);
    expect(await repo.ensureSearchFields(identity), isTrue);
    final data = (await ref.get()).data()!;
    expect(data['active'], isTrue);
    expect(data['city'], 'Salvador');
    expect(data['searchKeys'], contains('cidade:BA:salvador|*'));
    expect(
      (await db.collection('users').doc(identity.uid).get()).data()!['city'],
      'Salvador',
    );
    expect(await repo.ensureSearchFields(identity), isFalse);
  });

  test('migração não reativa um perfil pausado', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, teacherDraft());
    final ref = db.collection('teachers').doc(identity.uid);
    await ref.update({'active': false, 'priceBand': 'ate50'});
    expect(await repo.ensureSearchFields(identity), isTrue);
    expect((await ref.get()).data()!['active'], isFalse);
    expect((await ref.get()).data()!['priceBand'], '50a100');
  });

  test('conta existente não pode ser recadastrada com outro tipo', () async {
    final db = FakeFirebaseFirestore();
    final repo = FirestoreProfileRepository(db);
    await repo.complete(identity, studentDraft());
    await expectLater(repo.complete(identity, teacherDraft()), throwsException);
    expect((await db.collection('teachers').get()).docs, isEmpty);
  });
}
