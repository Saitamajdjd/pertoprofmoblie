part of 'contracts_repository.dart';

/// Avisos internos do usuário (`users/{uid}/notifications`).
mixin _NotificationOperations on _ContractsBase {
  Stream<List<AppNotification>> watchNotifications(String uid) =>
      _notifications(uid)
          .orderBy(CommonFields.createdAt, descending: true)
          .limit(_ContractsBase._pageSize)
          .snapshots()
          .map(
            (s) => s.docs
                .map(AppNotification.tryParse)
                .whereType<AppNotification>()
                .toList(),
          );

  Future<void> markRead(String uid, Iterable<String> ids) async {
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_notifications(uid).doc(id), {
        NotificationFields.read: true,
      });
    }
    await batch.commit();
  }
}
