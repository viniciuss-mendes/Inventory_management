import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Why an authentication attempt failed, in terms the UI understands.
enum AuthFailure {
  invalidCredentials,
  invalidEmail,
  emailInUse,
  weakPassword,
  tooManyRequests,
  network,

  /// The user closed the Google account picker.
  canceled,

  /// The sign-in method is not enabled or configured for this project.
  notConfigured,
  unknown;

  String get mensagem => switch (this) {
        invalidCredentials => 'E-mail ou senha incorretos.',
        invalidEmail => 'E-mail mal formatado.',
        emailInUse => 'Este e-mail já está sendo utilizado.',
        weakPassword => 'Escolha uma senha mais forte.',
        tooManyRequests =>
          'Muitas tentativas. Aguarde alguns minutos e tente de novo.',
        network => 'Sem conexão. Verifique sua internet.',
        canceled => 'Login cancelado.',
        notConfigured => 'Este tipo de login ainda não está disponível.',
        unknown => 'Algo deu errado. Tente novamente.',
      };
}

class AuthException implements Exception {
  const AuthException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthException($failure)';
}

/// The signed-in account, before its profile is loaded.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.name = '',
    this.verified = false,
  });

  final String id;
  final String email;

  /// Name given by the provider (Google). Empty for email accounts.
  final String name;

  /// Whether the user proved to own [email]. Google accounts always have.
  final bool verified;
}

abstract class AuthRepository {
  /// The signed-in account, or null. Emits again on every sign in and out, and
  /// remembers the session between app launches.
  Stream<AuthUser?> watchUser();

  Future<void> signIn({required String email, required String password});

  /// Signs in with a Google account, creating the account on first use.
  Future<void> signInWithGoogle();

  /// Creates an account, signs in, emails a link to confirm the address and
  /// returns the id of the new user.
  Future<String> register({required String email, required String password});

  /// Emails the link that confirms the address of the signed-in user.
  Future<void> sendEmailVerification();

  /// Asks the server whether the signed-in user has opened that link.
  Future<bool> checkEmailVerified();

  /// Emails a link to choose a new password.
  ///
  /// Succeeds for unknown emails too, so nobody can probe who has an account.
  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, GoogleSignIn? google})
      : _auth = auth ?? FirebaseAuth.instance,
        _google = google ?? GoogleSignIn.instance;

  /// Language of the emails that Firebase sends.
  static const _idioma = 'pt-BR';

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  Future<void>? _googleReady;

  @override
  Stream<AuthUser?> watchUser() {
    return _auth.authStateChanges().map(
          (user) => user == null
              ? null
              : AuthUser(
                  id: user.uid,
                  email: user.email ?? '',
                  name: user.displayName ?? '',
                  verified: user.emailVerified,
                ),
        );
  }

  @override
  Future<void> signIn({required String email, required String password}) {
    return _guard(
      () => _auth.signInWithEmailAndPassword(email: email, password: password),
    );
  }

  @override
  Future<void> signInWithGoogle() {
    return _guard(() async {
      await _ensureGoogleReady();
      final account = await _google.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) {
        throw const AuthException(AuthFailure.notConfigured);
      }
      await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    });
  }

  @override
  Future<String> register({required String email, required String password}) {
    return _guard(() async {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      try {
        await sendEmailVerification();
      } on AuthException {
        // The account exists. The next screen can send the link again.
      }
      return credential.user!.uid;
    });
  }

  @override
  Future<void> sendEmailVerification() {
    return _guard(() async {
      await _auth.setLanguageCode(_idioma);
      await _auth.currentUser?.sendEmailVerification();
    });
  }

  @override
  Future<bool> checkEmailVerified() {
    return _guard(() async {
      await _auth.currentUser?.reload();
      final user = _auth.currentUser;
      if (user == null || !user.emailVerified) return false;
      // The security rules read this from the token, so get a fresh one.
      await user.getIdToken(true);
      return true;
    });
  }

  @override
  Future<void> sendPasswordReset(String email) {
    return _guard(() async {
      await _auth.setLanguageCode(_idioma);
      try {
        await _auth.sendPasswordResetEmail(email: email);
      } on FirebaseAuthException catch (e) {
        if (e.code != 'user-not-found') rethrow;
      }
    });
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
    try {
      // Forget the Google account, so the next sign in asks which one to use.
      await _ensureGoogleReady();
      await _google.signOut();
    } on Exception {
      // The app session is already closed, which is what matters.
    }
  }

  Future<void> _ensureGoogleReady() async {
    try {
      await (_googleReady ??= _google.initialize());
    } catch (_) {
      _googleReady = null;
      rethrow;
    }
  }

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_failureFor(e.code));
    } on GoogleSignInException catch (e) {
      throw AuthException(
        switch (e.code) {
          GoogleSignInExceptionCode.canceled ||
          GoogleSignInExceptionCode.interrupted =>
            AuthFailure.canceled,
          GoogleSignInExceptionCode.clientConfigurationError ||
          GoogleSignInExceptionCode.providerConfigurationError =>
            AuthFailure.notConfigured,
          _ => AuthFailure.unknown,
        },
      );
    }
  }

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
      case 'password-does-not-meet-requirements':
        return AuthFailure.weakPassword;
      case 'too-many-requests':
        return AuthFailure.tooManyRequests;
      case 'network-request-failed':
        return AuthFailure.network;
      case 'operation-not-allowed':
        return AuthFailure.notConfigured;
      default:
        return AuthFailure.unknown;
    }
  }
}
