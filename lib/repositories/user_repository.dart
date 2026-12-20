import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import 'sem_conexao_exception.dart';

/// Access to user profiles.
abstract class UserRepository {
  /// Emits null when there is no profile, and [SemConexaoException] while that
  /// cannot be known.
  Stream<AppUser?> watchById(String id);

  Future<void> create(AppUser user);
}

class FirestoreUserRepository implements UserRepository {
  FirestoreUserRepository({FirebaseFirestore? firestore})
      : _collection =
            (firestore ?? FirebaseFirestore.instance).collection('users');

  final CollectionReference<Map<String, dynamic>> _collection;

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
  Future<void> create(AppUser user) =>
      _collection.doc(user.id).set(user.toMap());
}
