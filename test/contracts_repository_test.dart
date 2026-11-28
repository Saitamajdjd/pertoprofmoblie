import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/errors/app_failure.dart';
import 'package:perto_prof/features/contracts/data/contracts_repository.dart';
import 'package:perto_prof/features/contracts/domain/chat_message.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/favorites/data/favorites_repository.dart';
import 'package:perto_prof/features/reviews/data/reviews_repository.dart';
import 'package:perto_prof/features/reviews/domain/content_moderation.dart';
import 'package:perto_prof/features/reviews/domain/reviews.dart';
import 'support/etapa_c.dart';
import 'support/fakes.dart';

Matcher failsWith(String text) => throwsA(
  isA<AppFailure>().having((e) => e.message, 'message', contains(text)),
);

void main() {
  late FakeFirebaseFirestore db;
  late ContractsRepository repo;

  setUp(() async {
    db = await seededFirestore();
    repo = ContractsRepository(db);
  });

  Future<Contract> contract(String id) async =>
      (await repo.watchContract(id).first)!;
  Future<List<String>> notificationTypes(String uid) async =>
      (await repo.watchNotifications(uid).first)
          .map((n) => n.type.name)
          .toList();
  Future<List<MessageType>> messageTypes(String id) async =>
      (await repo.watchMessages(id).first).map((m) => m.type).toList();

  group('contratação', () {
    test('solicitação cria contratação, trava e aviso ao professor', () async {
      final id = await repo.requestContract(
        studentId: studentUid,
        student: studentSnapshot,
        teacher: tina,
        message: '  Olá!  ',
      );
      final c = await contract(id);
      expect(c.status, ContractStatus.pending);
      expect(c.message, 'Olá!');
      expect(c.student.name, 'Ana Silva');
      expect(c.teacher.publicName, 'Tina Costa');
      expect(await repo.openContractId(studentUid, teacherUid), id);
      expect(await notificationTypes(teacherUid), ['requestCreated']);
      expect(
        (await repo.watchContracts(teacherUid, asTeacher: true).first)
            .single
            .id,
        id,
      );
      expect(
        await repo.watchContracts('outro', asTeacher: true).first,
        isEmpty,
      );
    });

    test(
      'solicitação duplicada é bloqueada enquanto pendente ou ativa',
      () async {
        await repo.requestContract(
          studentId: studentUid,
          student: studentSnapshot,
          teacher: tina,
          message: '',
        );
        expect(
          repo.requestContract(
            studentId: studentUid,
            student: studentSnapshot,
            teacher: tina,
            message: '',
          ),
          failsWith('já tem uma solicitação'),
        );
      },
    );

    test('professor pausado não recebe solicitação', () async {
      final paused = sampleTeacher(teacherUid, active: false);
      expect(
        repo.requestContract(
          studentId: studentUid,
          student: studentSnapshot,
          teacher: paused,
          message: '',
        ),
        failsWith('pausou o perfil'),
      );
    });

    test(
      'aceite libera chat; recusa remove a trava e permite nova solicitação',
      () async {
        final accepted = await requestAndAccept(repo);
        expect((await contract(accepted)).status, ContractStatus.accepted);
        expect(await messageTypes(accepted), [MessageType.contractAccepted]);
        expect(await notificationTypes(studentUid), ['requestAccepted']);

        final db2 = await seededFirestore();
        final repo2 = ContractsRepository(db2);
        final id = await repo2.requestContract(
          studentId: studentUid,
          student: studentSnapshot,
          teacher: tina,
          message: '',
        );
        await repo2.respond(id, teacherUid, accept: false);
        expect(
          (await repo2.watchContract(id).first)!.status,
          ContractStatus.declined,
        );
        expect(await repo2.openContractId(studentUid, teacherUid), isNull);
        await repo2.requestContract(
          studentId: studentUid,
          student: studentSnapshot,
          teacher: tina,
          message: '',
        );
      },
    );

    test('só o professor destinatário responde, uma única vez', () async {
      final id = await repo.requestContract(
        studentId: studentUid,
        student: studentSnapshot,
        teacher: tina,
        message: '',
      );
      expect(
        repo.respond(id, studentUid, accept: true),
        failsWith('não é destinada'),
      );
      expect(
        repo.respond(id, 'tito', accept: true),
        failsWith('não participa'),
      );
      await repo.respond(id, teacherUid, accept: true);
      expect(
        repo.respond(id, teacherUid, accept: false),
        failsWith('já foi respondida'),
      );
    });

    test('aluno cancela somente pendente', () async {
      final id = await repo.requestContract(
        studentId: studentUid,
        student: studentSnapshot,
        teacher: tina,
        message: '',
      );
      await repo.cancel(id, studentUid);
      expect((await contract(id)).status, ContractStatus.cancelled);
      expect(await repo.openContractId(studentUid, teacherUid), isNull);
      expect(await notificationTypes(teacherUid), contains('requestCancelled'));
      final active = await requestAndAccept(repo);
      expect(repo.cancel(active, studentUid), failsWith('pendente'));
    });

    test('encerramento exige confirmação da outra parte', () async {
      final id = await requestAndAccept(repo);
      expect(
        repo.confirmEnd(id, studentUid),
        failsWith('solicitado pela outra parte'),
      );
      await repo.requestEnd(id, teacherUid);
      expect(
        repo.confirmEnd(id, teacherUid),
        failsWith('solicitado pela outra parte'),
      );
      // Discordância: a aluna recusa e a contratação segue ativa.
      await repo.clearEndRequest(id, studentUid);
      expect((await contract(id)).endRequestedBy, isNull);
      await repo.requestEnd(id, studentUid);
      await repo.confirmEnd(id, teacherUid);
      final done = await contract(id);
      expect(done.status, ContractStatus.completed);
      expect(done.completedAt, isNotNull);
      expect(await repo.openContractId(studentUid, teacherUid), isNull);
      expect(
        await notificationTypes(studentUid),
        contains('contractCompleted'),
      );
    });
  });

  group('chat', () {
    test('mensagens persistem em ordem e avisam a outra parte', () async {
      final id = await requestAndAccept(repo);
      final c = await contract(id);
      await repo.sendText(c, studentUid, 'Oi, professora!');
      await repo.sendText(
        c,
        teacherUid,
        'Olá! Link: https://meet.example.com/x',
      );
      final messages = await repo.watchMessages(id).first;
      expect(messages.map((m) => m.text).skip(1), [
        'Oi, professora!',
        'Olá! Link: https://meet.example.com/x',
      ]);
      expect(await notificationTypes(teacherUid), contains('newMessage'));
    });

    test('tempo real: o stream recebe novas mensagens', () async {
      final id = await requestAndAccept(repo);
      final c = await contract(id);
      final stream = repo.watchMessages(id);
      final seen = expectLater(
        stream.map(
          (list) => list.where((m) => m.type == MessageType.text).length,
        ),
        emitsThrough(1),
      );
      await repo.sendText(c, teacherUid, 'Mensagem nova');
      await seen;
    });

    test(
      'sem contratação ativa não há envio; texto vazio é ignorado',
      () async {
        final id = await repo.requestContract(
          studentId: studentUid,
          student: studentSnapshot,
          teacher: tina,
          message: '',
        );
        final pending = await contract(id);
        expect(
          repo.sendText(pending, studentUid, 'oi'),
          failsWith('contratações ativas'),
        );
        await repo.respond(id, teacherUid, accept: true);
        await repo.sendText(await contract(id), studentUid, '   ');
        expect(await messageTypes(id), [MessageType.contractAccepted]);
        expect(
          repo.sendText(await contract(id), studentUid, 'x' * 2001),
          failsWith('2.000'),
        );
      },
    );

    test('links são detectados e validados', () {
      final parts = splitLinks('Veja https://meet.example.com/abc ok');
      expect(
        parts.where((p) => p.isLink).single.text,
        'https://meet.example.com/abc',
      );
      expect(isValidMeetingUrl('https://meet.example.com/abc'), isTrue);
      expect(isValidMeetingUrl('javascript:alert(1)'), isFalse);
      expect(isValidMeetingUrl('https://'), isFalse);
      expect(isValidMeetingUrl('meet.example.com'), isFalse);
    });
  });

  group('propostas de horário', () {
    late Contract c;
    setUp(() async => c = await contract(await requestAndAccept(repo)));

    Future<ScheduleProposal> only() async =>
        (await repo.watchProposals(c.id).first).values.single;

    ProposalInput input(int day, {int hour = 14, String? url}) => ProposalInput(
      startAt: inDays(day, hour: hour),
      endAt: inDays(day, hour: hour + 1),
      meetingUrl: url,
    );

    test(
      'aluno propõe; professor aceita com link e a confirmação aparece no chat',
      () async {
        await repo.createProposal(c, studentUid, input(3));
        var p = await only();
        expect(p.status, ProposalStatus.pending);
        expect(p.proposedBy, studentUid);
        expect(
          await notificationTypes(teacherUid),
          contains('proposalCreated'),
        );
        await repo.respondProposal(
          c,
          teacherUid,
          p,
          ProposalStatus.accepted,
          meetingUrl: 'https://meet.example.com/aula',
        );
        p = await only();
        expect(p.status, ProposalStatus.accepted);
        expect(p.meetingUrl, 'https://meet.example.com/aula');
        expect(
          await messageTypes(c.id),
          contains(MessageType.proposalAccepted),
        );
        expect(
          await notificationTypes(studentUid),
          contains('proposalAccepted'),
        );
        final agenda = await repo.watchTeacherAgenda(teacherUid).first;
        expect(agenda.single.contractId, c.id);
      },
    );

    test(
      'professor propõe e edita; versão anterior não é confundida',
      () async {
        await repo.createProposal(
          c,
          teacherUid,
          input(3, url: 'https://meet.example.com/a'),
        );
        final v1 = await only();
        await repo.respondProposal(
          c,
          studentUid,
          v1,
          ProposalStatus.changeRequested,
          note: 'Pode ser às 16h?',
        );
        expect((await only()).status, ProposalStatus.changeRequested);
        expect(
          await notificationTypes(teacherUid),
          contains('proposalChangeRequested'),
        );
        await repo.editProposal(
          c,
          teacherUid,
          await only(),
          input(3, hour: 16),
        );
        final v2 = await only();
        expect(v2.version, 2);
        expect(v2.status, ProposalStatus.pending);
        expect(v2.responseNote, isNull);
        expect(v2.startAt.hour, 16);
        // Aceitar com a versão antiga exibida é recusado.
        expect(
          repo.respondProposal(c, studentUid, v1, ProposalStatus.accepted),
          failsWith('foi alterada'),
        );
        await repo.respondProposal(c, studentUid, v2, ProposalStatus.accepted);
        expect((await only()).status, ProposalStatus.accepted);
        expect(
          repo.editProposal(c, teacherUid, await only(), input(4)),
          failsWith('não pode mais ser editada'),
        );
      },
    );

    test(
      'recusada não pode ser confirmada depois; proponente não se autoaceita',
      () async {
        await repo.createProposal(c, teacherUid, input(2));
        final p = await only();
        expect(
          repo.respondProposal(c, teacherUid, p, ProposalStatus.accepted),
          failsWith('não está mais aguardando'),
        );
        await repo.respondProposal(
          c,
          studentUid,
          p,
          ProposalStatus.declined,
          note: 'Não posso',
        );
        expect(
          repo.respondProposal(c, studentUid, p, ProposalStatus.accepted),
          failsWith('não está mais aguardando'),
        );
      },
    );

    test('proposta vencida não é confirmada', () async {
      await db
          .collection('contracts')
          .doc(c.id)
          .collection('proposals')
          .doc('velha')
          .set({
            'studentId': studentUid,
            'teacherId': teacherUid,
            'proposedBy': teacherUid,
            'startAt': Timestamp.fromDate(
              DateTime.now().subtract(const Duration(hours: 2)),
            ),
            'endAt': Timestamp.fromDate(
              DateTime.now().subtract(const Duration(hours: 1)),
            ),
            'meetingUrl': null,
            'note': '',
            'status': 'pending',
            'version': 1,
            'responseNote': null,
            'createdAt': Timestamp.now(),
            'updatedAt': Timestamp.now(),
          });
      final p = await only();
      expect(p.isExpired(), isTrue);
      expect(p.canRespond(studentUid), isFalse);
      expect(
        repo.respondProposal(c, studentUid, p, ProposalStatus.accepted),
        failsWith('já passou'),
      );
    });

    test('validações e conflito com aula confirmada do professor', () async {
      expect(
        repo.createProposal(c, teacherUid, input(-1)),
        failsWith('no futuro'),
      );
      expect(
        repo.createProposal(
          c,
          teacherUid,
          ProposalInput(
            startAt: inDays(2, hour: 15),
            endAt: inDays(2, hour: 14),
          ),
        ),
        failsWith('depois do início'),
      );
      expect(
        repo.createProposal(c, teacherUid, input(2, url: 'meet sem protocolo')),
        failsWith('link válido'),
      );
      await repo.createProposal(c, teacherUid, input(5));
      await repo.respondProposal(
        c,
        studentUid,
        await only(),
        ProposalStatus.accepted,
      );
      expect(
        repo.createProposal(
          c,
          teacherUid,
          ProposalInput(
            startAt: inDays(5, hour: 14, minute: 30),
            endAt: inDays(5, hour: 16),
          ),
        ),
        failsWith('Conflito'),
      );
    });
  });

  group('avaliações', () {
    late ReviewsRepository reviews;
    late Contract done;
    setUp(() async {
      reviews = ReviewsRepository(db);
      final id = await requestAndAccept(repo);
      await repo.requestEnd(id, teacherUid);
      await repo.confirmEnd(id, studentUid);
      done = await contract(id);
    });

    test(
      'aluno avalia professor; média e contagem atualizadas; sem duplicidade',
      () async {
        await reviews.reviewTeacher(done, studentUid, 4, 'Explica muito bem.');
        final t = (await db.collection('teachers').doc(teacherUid).get())
            .data()!;
        expect(
          [t['ratingCount'], t['ratingSum'], t['ratingAverage']],
          [1, 4, 4.0],
        );
        expect(t['lastReviewId'], done.id);
        final published = await reviews.watchTeacherReviews(teacherUid).first;
        expect(published.single.comment, 'Explica muito bem.');
        expect(
          (await db.collection('teacherReviews').doc(done.id).get())
              .data()!
              .keys,
          isNot(contains('studentId')),
        );
        expect((await reviews.ownTeacherReview(done.id))!.rating, 4);
        expect(
          reviews.reviewTeacher(done, studentUid, 5, ''),
          failsWith('já avaliou'),
        );
      },
    );

    test('avaliação antes da conclusão ou por terceiros é bloqueada', () async {
      final db2 = await seededFirestore();
      final repo2 = ContractsRepository(db2);
      final active = await repo2
          .watchContract(await requestAndAccept(repo2))
          .first;
      expect(
        ReviewsRepository(db2).reviewTeacher(active!, studentUid, 5, ''),
        failsWith('liberadas quando'),
      );
      expect(
        reviews.reviewTeacher(done, 'bruno', 5, ''),
        failsWith('não participa'),
      );
      expect(
        reviews.evaluateStudent(
          done,
          studentUid,
          const StudentScores(
            rating: 5,
            punctuality: 5,
            communication: 5,
            commitment: 5,
          ),
          '',
        ),
        failsWith('não participa'),
      );
    });

    test('professor avalia aluno de forma privada, uma vez', () async {
      const scores = StudentScores(
        rating: 4,
        punctuality: 5,
        communication: 4,
        commitment: 3,
      );
      await reviews.evaluateStudent(
        done,
        teacherUid,
        scores,
        'Aluna dedicada.',
      );
      final list = await reviews.watchStudentEvaluations(studentUid).first;
      expect(list.single.teacherName, 'Tina Costa');
      expect(list.single.commitment, 3);
      expect(
        reviews.evaluateStudent(done, teacherUid, scores, ''),
        failsWith('já avaliou'),
      );
      expect(
        reviews.evaluateStudent(
          done,
          teacherUid,
          const StudentScores(
            rating: 0,
            punctuality: 5,
            communication: 4,
            commitment: 3,
          ),
          '',
        ),
        failsWith('todos os itens'),
      );
    });

    test('moderação barra ofensas e dados de contato', () async {
      expect(validateComment('Professora excelente, recomendo!'), isNull);
      expect(validateComment('Que professor IDIOTA'), contains('ofensivos'));
      expect(validateComment('me chama: ana@example.com'), contains('contato'));
      expect(validateComment('liga (71) 99999-1234'), contains('contato'));
      expect(validateComment('veja www.site.com'), contains('contato'));
      expect(
        reviews.reviewTeacher(done, studentUid, 1, 'Seu lixo'),
        failsWith('ofensivos'),
      );
      await reviews.report(
        reporterId: studentUid,
        target: ReportTarget.teacherReview,
        targetId: done.id,
        reason: 'Conteúdo ofensivo',
      );
      expect(
        (await db.collection('reports').get()).docs.single.data()['reporterId'],
        studentUid,
      );
    });
  });

  group('favoritos e notificações', () {
    test('favoritos: adicionar, listar em tempo real e remover', () async {
      final favorites = FavoritesRepository(db);
      final events = favorites.watchIds(studentUid);
      final seen = expectLater(
        events,
        emitsInOrder([
          isEmpty,
          [teacherUid],
          isEmpty,
        ]),
      );
      await Future<void>.delayed(Duration.zero);
      await favorites.add(studentUid, teacherUid);
      await Future<void>.delayed(Duration.zero);
      await favorites.remove(studentUid, teacherUid);
      await seen;
      final doc = await db
          .collection('users')
          .doc(studentUid)
          .collection('favorites')
          .doc(teacherUid)
          .get();
      expect(doc.exists, isFalse);
    });

    test(
      'notificações ficam no usuário destinatário e são marcadas como lidas',
      () async {
        await requestAndAccept(repo);
        final mine = await repo.watchNotifications(teacherUid).first;
        expect(mine.single.read, isFalse);
        expect(mine.single.actorName, 'Ana Silva');
        await repo.markRead(teacherUid, [mine.single.id]);
        expect(
          (await repo.watchNotifications(teacherUid).first).single.read,
          isTrue,
        );
        expect(
          (await repo.watchNotifications(studentUid).first).map(
            (n) => n.type.name,
          ),
          ['requestAccepted'],
        );
      },
    );
  });
}
