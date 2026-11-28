import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:perto_prof/core/firestore/firestore_schema.dart';
import 'package:perto_prof/features/contracts/domain/app_notification.dart';
import 'package:perto_prof/features/contracts/domain/chat_message.dart';
import 'package:perto_prof/features/contracts/domain/contract.dart';
import 'package:perto_prof/features/contracts/domain/schedule_proposal.dart';
import 'package:perto_prof/features/lessons/domain/lesson.dart';
import 'package:perto_prof/l10n/l10n.dart';

void main() {
  group('nomes do Firestore centralizados', () {
    test('coleções e subcoleções mantêm os nomes gravados no banco', () {
      expect(
        [
          Collections.users,
          Collections.teachers,
          Collections.contracts,
          Collections.contractLocks,
          Collections.studentProfiles,
          Collections.teacherReviews,
          Collections.studentEvaluations,
          Collections.reports,
          Subcollections.favorites,
          Subcollections.notifications,
          Subcollections.messages,
          Subcollections.proposals,
        ],
        [
          'users',
          'teachers',
          'contracts',
          'contractLocks',
          'studentProfiles',
          'teacherReviews',
          'studentEvaluations',
          'reports',
          'favorites',
          'notifications',
          'messages',
          'proposals',
        ],
      );
    });

    test('campos usados pelas regras e índices não mudaram', () {
      final rules = File('firestore.rules').readAsStringSync();
      final indexes = File('firestore.indexes.json').readAsStringSync();
      for (final field in [
        CommonFields.studentId,
        CommonFields.teacherId,
        CommonFields.status,
        CommonFields.createdAt,
        CommonFields.updatedAt,
        ProposalFields.startAt,
        ProposalFields.endAt,
        ProposalFields.meetingUrl,
        ProposalFields.mode,
        ProposalFields.cancelledBy,
        ProposalFields.cancelledAt,
        ProposalFields.responseNote,
        ContractFields.endRequestedBy,
        ContractFields.completedAt,
        MessageFields.senderId,
        NotificationFields.actorName,
        TeacherFields.searchKeys,
        TeacherFields.ratingAverage,
      ]) {
        expect(rules, contains("'$field'"), reason: field);
      }
      for (final field in [
        TeacherFields.active,
        TeacherFields.searchKeys,
        TeacherFields.priceBand,
        TeacherFields.hourlyRate,
        ProposalFields.startAt,
      ]) {
        expect(indexes, contains('"$field"'), reason: field);
      }
    });

    test('estados gravados são os nomes dos enums (sem migração)', () {
      expect(ContractStatus.values.map((s) => s.name), [
        'pending',
        'accepted',
        'declined',
        'cancelled',
        'completed',
      ]);
      expect(ProposalStatus.values.map((s) => s.name), [
        'pending',
        'accepted',
        'declined',
        'changeRequested',
        'cancelled',
      ]);
      expect(MessageType.proposalCancelled.name, 'proposalCancelled');
      expect(NotificationType.proposalCancelled.name, 'proposalCancelled');
    });
  });

  group('textos centralizados (lib/l10n/app_pt.arb)', () {
    test('todas as chaves têm texto e não há chaves vazias', () {
      final arb =
          jsonDecode(File('lib/l10n/app_pt.arb').readAsStringSync())
              as Map<String, dynamic>;
      expect(arb['@@locale'], 'pt');
      final keys = arb.keys.where((k) => !k.startsWith('@'));
      expect(keys.length, greaterThan(200));
      for (final key in keys) {
        expect((arb[key] as String).trim(), isNotEmpty, reason: key);
      }
    });

    test('rótulos e mensagens vêm do ARB com o mesmo significado', () {
      expect(strings.retry, 'Tentar novamente');
      expect(ContractStatus.accepted.label, 'Ativa');
      expect(ProposalStatus.cancelled.label, 'Aula cancelada');
      expect(LessonState.cancelled.label, 'Cancelada');
      expect(LessonState.completed.label, 'Concluída');
      expect(NotificationType.proposalCancelled.title, 'Aula cancelada');
      expect(strings.unreadCount(1), '1 não lida');
      expect(strings.unreadCount(3), '3 não lidas');
      expect(
        strings.contractCompletedWithLessons(2),
        'Contratação concluída. 2 aulas futuras foram canceladas.',
      );
    });
  });
}
