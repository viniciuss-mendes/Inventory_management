import '../models/app_user.dart';
import '../repositories/auth_repository.dart';
import 'dados_demo.dart';
import 'repositorios_em_memoria.dart';

/// Accounts of the demo. Passwords are ignored and no email is sent, so a
/// visitor can walk through the whole sign-up without giving anything away.
class DemoAuthRepository implements AuthRepository {
  final _conta = ValorObservavel<AuthUser?>(_contaDe(marina));
  var _contasCriadas = 0;

  static AuthUser _contaDe(AppUser usuario) => AuthUser(
        id: usuario.id,
        email: usuario.email,
        name: usuario.name,
        verified: true,
      );

  /// Switches to [usuario] without asking for a password.
  void entrarComo(AppUser usuario) => _conta.atual = _contaDe(usuario);

  @override
  Stream<AuthUser?> watchUser() => _conta.observar();

  @override
  Future<void> signIn({required String email, required String password}) async {
    final usuario =
        pessoasDemo.where((u) => u.email == email.toLowerCase()).firstOrNull;
    if (usuario == null) {
      throw const AuthException(AuthFailure.invalidCredentials);
    }
    entrarComo(usuario);
  }

  @override
  Future<void> signInWithGoogle() async {
    _conta.atual = const AuthUser(
      id: 'demo-visitante',
      email: 'visitante@example.com',
      name: 'Visitante',
      verified: true,
    );
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    if (pessoasDemo.any((u) => u.email == email.toLowerCase())) {
      throw const AuthException(AuthFailure.emailInUse);
    }
    final id = 'demo-conta-${_contasCriadas++}';
    _conta.atual = AuthUser(id: id, email: email);
    return id;
  }

  @override
  Future<void> sendEmailVerification() async {}

  /// There is no email to open, so confirming always works.
  @override
  Future<bool> checkEmailVerified() async => true;

  @override
  Future<void> sendPasswordReset(String email) async {}

  @override
  Future<void> signOut() async => _conta.atual = null;
}
