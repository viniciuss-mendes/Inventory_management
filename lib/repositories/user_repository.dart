import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';

/// Access to user profiles and their roles.
abstract class UserRepository {
  Future<AppUser?> getById(String id);

  /// Follows a profile, so a role change applies without signing in again.
  Stream<AppUser?> watchById(String id);

  /// Users that an administrator can manage: pending and employees.
  Stream<List<AppUser>> watchManageable();

  Future<void> create(AppUser user);

  Future<void> updateRole(String userId, UserRole role);
}

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _collection =
            (firestore ?? FirebaseFirestore.instance).collection('users');

  final CollectionReference<Map<String, dynamic>> _collection;

  @override
  Future<AppUser?> getById(String id) async {
    final doc = await _collection.doc(id).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return AppUser.fromMap(doc.id, data);
  }

  @override
  Stream<AppUser?> watchById(String id) {
    return _collection.doc(id).snapshots().map((doc) {
      final data = doc.data();
      return data == null ? null : AppUser.fromMap(doc.id, data);
    });
  }

  @override
  Stream<List<AppUser>> watchManageable() {
    return _collection
        .where(
          'role',
          whereIn: [UserRole.pending.label, UserRole.employee.label],
        )
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => AppUser.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<void> create(AppUser user) =>
      _collection.doc(user.id).set(user.toMap());

  @override
  Future<void> updateRole(String userId, UserRole role) {
    return _collection.doc(userId).update({'role': role.label});
  }
}
