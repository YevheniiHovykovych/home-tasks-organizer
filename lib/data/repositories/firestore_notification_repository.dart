import 'package:cloud_firestore/cloud_firestore.dart';

import '../firestore/firestore_utils.dart';
import '../models/app_notification.dart';
import 'notification_repository.dart';

/// Сповіщення в підколекції `users/{uid}/notifications`.
class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _items(String userId) =>
      _db.collection('users').doc(userId).collection('notifications');

  @override
  Stream<List<AppNotification>> watch(String userId) {
    return _items(userId)
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              AppNotification.fromMap(doc.id, dartData(doc.data())),
          ],
        );
  }

  @override
  Future<void> send(String userId, AppNotification notification) {
    return settle(
      _items(userId).doc(notification.id).set(notification.toMap()),
    );
  }

  @override
  Future<void> markRead(String userId, String id) {
    return settle(_items(userId).doc(id).update({'isRead': true}));
  }

  @override
  Future<void> markAllRead(String userId, List<String> ids) {
    final batch = _db.batch();
    for (final id in ids) {
      batch.update(_items(userId).doc(id), {'isRead': true});
    }
    return settle(batch.commit());
  }

  @override
  Future<void> delete(String userId, AppNotification notification) {
    final document = _items(userId).doc(notification.id);
    // Нагадування лише приховуємо, щоб застосунок не створив його знову.
    return settle(
      notification.type == NotificationType.deadline
          ? document.update({'isDeleted': true})
          : document.delete(),
    );
  }

  @override
  Future<void> deleteForTask(String userId, String taskId) async {
    final found = await _items(userId).where('taskId', isEqualTo: taskId).get();
    await _deleteDocuments(found);
  }

  @override
  Future<void> deleteAll(String userId) async {
    await _deleteDocuments(await _items(userId).get());
  }

  Future<void> _deleteDocuments(QuerySnapshot<Map<String, dynamic>> found) {
    final batch = _db.batch();
    for (final doc in found.docs) {
      batch.delete(doc.reference);
    }
    return settle(batch.commit());
  }
}
