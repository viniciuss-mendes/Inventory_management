import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import 'sem_conexao_exception.dart';

/// Access to user profiles and their roles.
abstract class UserRepository {
  Future<AppUser?> getById(String id);

  /// Follows a profile, so a role change applies without signing in again.
  ///
  /// Emits null when there is no profile, and [SemConexaoException] while that
  /// cannot be known.
  Stream<AppUser?> watchById(String id);

  /// Everyone who signed up. Only administrators can read it.
  Stream<List<AppUser>> watchAll();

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
    return _collection
        .doc(id)
        .snapshots(includeMetadataChanges: true)
        .map((doc) {
      final data = doc.data();
      if (data == null && doc.metadata.isFromCache) {
        throw const SemConexaoException();
      }
      return data == null ? null : AppUser.fromMap(doc.id, data);
    });
  }

  @override
  Stream<List<AppUser>> watchAll() {
    return _collection.snapshots().map(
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
    // A transaction, because it fails without a connection instead of waiting.
    return _collection.firestore.runTransaction((transaction) async {
      transaction.update(_collection.doc(userId), {'role': role.label});
    });
  }
}
