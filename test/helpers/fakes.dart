import 'package:inventory_management/demo/repositorios_em_memoria.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/repositories/auth_repository.dart';

export 'package:inventory_management/demo/repositorios_em_memoria.dart';

const ana = AppUser(id: 'u1', name: 'Ana Lima', email: 'ana@example.com');
const bia = AppUser(id: 'u2', name: 'Bia Reis', email: 'bia@example.com');

/// A home that belongs to [ana], shared with [bia].
final casa = Espaco(
  id: 'casa',
  nome: 'Casa da Ana',
  tipo: TipoDeEspaco.casa,
  membros: [
    ana.comoMembro(Papel.dono),
    bia.comoMembro(Papel.participante),
  ],
);

/// A shop that belongs to [ana].
final loja = Espaco(
  id: 'loja',
  nome: 'Loja da Ana',
  tipo: TipoDeEspaco.negocio,
  membros: [ana.comoMembro(Papel.dono)],
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? conta, this.falhaDoGoogle})
      : _conta = ValorObservavel(conta);

  static const senha = 'Girafa#Azul42';
  static const contaAna = AuthUser(
    id: 'u1',
    email: 'ana@example.com',
    verified: true,
  );
  static const contaBia = AuthUser(
    id: 'u2',
    email: 'bia@example.com',
    verified: true,
  );

  final ValorObservavel<AuthUser?> _conta;

  /// When set, signing in with Google fails this way.
  final AuthFailure? falhaDoGoogle;

  String? emailDeRecuperacao;

  /// Whether the user has opened the confirmation link.
  bool linkAberto = false;
  int linksEnviados = 0;

  AuthUser? get conta => _conta.atual;

  @override
  Stream<AuthUser?> watchUser() => _conta.observar();

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (email != contaAna.email || password != senha) {
      throw const AuthException(AuthFailure.invalidCredentials);
    }
    _conta.atual = contaAna;
  }

  @override
  Future<void> signInWithGoogle() async {
    if (falhaDoGoogle case final falha?) throw AuthException(falha);
    _conta.atual = const AuthUser(
      id: 'google-user',
      email: 'gil@example.com',
      name: 'Gil Souza',
      verified: true,
    );
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    if (email == 'taken@example.com') {
      throw const AuthException(AuthFailure.emailInUse);
    }
    _conta.atual = AuthUser(id: 'new-user', email: email);
    await sendEmailVerification();
    return 'new-user';
  }

  @override
  Future<void> sendEmailVerification() async => linksEnviados++;

  @override
  Future<bool> checkEmailVerified() async => linkAberto;

  @override
  Future<void> sendPasswordReset(String email) async =>
      emailDeRecuperacao = email;

  @override
  Future<void> signOut() async => _conta.atual = null;
}
