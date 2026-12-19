import 'package:firebase_auth/firebase_auth.dart';

/// Why an authentication attempt failed, in terms the UI understands.
enum AuthFailure {
  invalidCredentials,
  invalidEmail,
  emailInUse,
  weakPassword,
  unknown,
}

class AuthException implements Exception {
  const AuthException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthException($failure)';
}

/// Email and password authentication.
abstract class AuthRepository {
  /// Signs in and returns the id of the signed-in user.
  Future<String> signIn({required String email, required String password});

  /// Creates an account and returns the id of the new user.
  Future<String> register({required String email, required String password});

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
      : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_failureFor(e.code));
    }
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return credential.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_failureFor(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  static AuthFailure _failureFor(String code) {
    switch (code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthFailure.invalidCredentials;
      case 'invalid-email':
        return AuthFailure.invalidEmail;
      case 'email-already-in-use':
        return AuthFailure.emailInUse;
      case 'weak-password':
        return AuthFailure.weakPassword;
      default:
        return AuthFailure.unknown;
    }
  }
}
