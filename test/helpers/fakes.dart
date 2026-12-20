import 'dart:async';

import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/repositories/auth_repository.dart';
import 'package:inventory_management/repositories/product_repository.dart';
import 'package:inventory_management/repositories/user_repository.dart';

const ana = AppUser(
  id: 'u1',
  name: 'Ana Lima',
  email: 'ana@example.com',
  role: UserRole.employee,
);

final anaAdmin = ana.copyWith(role: UserRole.admin);

/// A value whose listeners get the current value first, then every change.
class _Valor<T> {
  _Valor(this._atual);

  T _atual;
  final _mudancas = StreamController<T>.broadcast(sync: true);

  T get atual => _atual;

  set atual(T valor) {
    _atual = valor;
    _mudancas.add(valor);
  }

  Stream<T> observar() => Stream.multi((saida) {
        saida.add(_atual);
        final assinatura = _mudancas.stream.listen(saida.add);
        saida.onCancel = assinatura.cancel;
      });
}

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({AuthUser? conta, this.falhaDoGoogle})
      : _conta = _Valor(conta);

  static const senha = 'secret1';
  static const contaAna = AuthUser(
    id: 'u1',
    email: 'ana@example.com',
    verified: true,
  );

  final _Valor<AuthUser?> _conta;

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

class InMemoryUserRepository implements UserRepository {
  InMemoryUserRepository([Iterable<AppUser> users = const []])
      : _users = _Valor({for (final u in users) u.id: u});

  final _Valor<Map<String, AppUser>> _users;

  @override
  Future<AppUser?> getById(String id) async => _users.atual[id];

  @override
  Stream<AppUser?> watchById(String id) => _users.observar().map((u) => u[id]);

  @override
  Stream<List<AppUser>> watchAll() =>
      _users.observar().map((users) => users.values.toList());

  @override
  Future<void> create(AppUser user) async =>
      _users.atual = {..._users.atual, user.id: user};

  @override
  Future<void> updateRole(String userId, UserRole role) =>
      create(_users.atual[userId]!.copyWith(role: role));
}

class InMemoryProductRepository implements ProductRepository {
  /// Products without an id get one from their position: p0, p1...
  InMemoryProductRepository([Iterable<Produto> products = const []])
      : _produtos = _Valor([
          for (final (i, p) in products.indexed)
            p.id == null ? p.copyWith(id: 'p$i') : p,
        ]);

  final _Valor<List<Produto>> _produtos;
  final _movimentacoes = _Valor<List<Movimentacao>>([]);

  List<Produto> get items => _produtos.atual;

  /// Newest first.
  List<Movimentacao> get historico => _movimentacoes.atual;

  set historico(List<Movimentacao> itens) => _movimentacoes.atual = itens;

  @override
  Stream<List<Produto>> watchAll() => _produtos.observar();

  @override
  Stream<Produto?> watchById(String id) => _produtos
      .observar()
      .map((produtos) => produtos.where((p) => p.id == id).firstOrNull);

  @override
  Future<void> add(Produto produto, {required AppUser autor}) async {
    final novo = produto.copyWith(id: 'p${items.length}');
    _produtos.atual = [...items, novo];
    _registrar(novo, TipoMovimentacao.ajuste, novo.quantidade, '', autor);
  }

  @override
  Future<void> update(Produto produto) async {
    _produtos.atual = [
      for (final p in items) p.id == produto.id ? produto : p,
    ];
  }

  @override
  Future<void> delete(String id) async =>
      _produtos.atual = items.where((p) => p.id != id).toList();

  @override
  Future<void> move({
    required String produtoId,
    required TipoMovimentacao tipo,
    required int quantidade,
    required String motivo,
    required AppUser autor,
  }) async {
    final produto = items.where((p) => p.id == produtoId).firstOrNull;
    if (produto == null) throw const ProdutoInexistenteException();
    final variacao = Movimentacao.calcularVariacao(
      tipo: tipo,
      atual: produto.quantidade,
      informado: quantidade,
    );
    final movido = produto.copyWith(quantidade: produto.quantidade + variacao);
    await update(movido);
    _registrar(movido, tipo, variacao, motivo, autor);
  }

  @override
  Stream<List<Movimentacao>> watchMovements({
    String? produtoId,
    int limit = 100,
  }) {
    return _movimentacoes.observar().map(
          (todas) => todas
              .where((m) => produtoId == null || m.produtoId == produtoId)
              .take(limit)
              .toList(),
        );
  }

  void _registrar(
    Produto produto,
    TipoMovimentacao tipo,
    int variacao,
    String motivo,
    AppUser autor,
  ) {
    historico = [
      Movimentacao(
        produtoId: produto.id!,
        produtoNome: produto.nome,
        tipo: tipo,
        quantidade: variacao,
        saldo: produto.quantidade,
        motivo: motivo,
        usuarioNome: autor.name,
        data: DateTime.now(),
      ),
      ...historico,
    ];
  }
}
