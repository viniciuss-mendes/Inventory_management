import 'dart:async';

import '../models/app_user.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../models/user_role.dart';
import '../repositories/product_repository.dart';
import '../repositories/user_repository.dart';

/// A value whose listeners get the current value first, then every change.
class ValorObservavel<T> {
  ValorObservavel(this._atual);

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

/// User profiles that live only in memory. Used by the demo and by the tests.
class InMemoryUserRepository implements UserRepository {
  InMemoryUserRepository([Iterable<AppUser> users = const []])
      : _users = ValorObservavel({for (final u in users) u.id: u});

  final ValorObservavel<Map<String, AppUser>> _users;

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

/// Stock that lives only in memory. Used by the demo and by the tests.
///
/// It follows the same rules as `FirestoreProductRepository`: the same contract
/// tests run against both.
class InMemoryProductRepository implements ProductRepository {
  /// Products without an id get one from their position: p0, p1...
  InMemoryProductRepository([
    Iterable<Produto> products = const [],
    Iterable<Movimentacao> historico = const [],
  ])  : _produtos = ValorObservavel([
          for (final (i, p) in products.indexed)
            p.id == null ? p.copyWith(id: 'p$i') : p,
        ]),
        _movimentacoes = ValorObservavel([...historico]) {
    _proximoId = items.length;
  }

  final ValorObservavel<List<Produto>> _produtos;
  final ValorObservavel<List<Movimentacao>> _movimentacoes;

  /// Never goes back, so a new product cannot take the id, and the history, of
  /// a deleted one.
  late int _proximoId;

  List<Produto> get items => _produtos.atual;

  /// Newest first.
  List<Movimentacao> get historico => _movimentacoes.atual;

  @override
  Stream<List<Produto>> watchAll() => _produtos.observar();

  @override
  Stream<Produto?> watchById(String id) => _produtos
      .observar()
      .map((produtos) => produtos.where((p) => p.id == id).firstOrNull);

  @override
  Future<void> add(Produto produto, {required AppUser autor}) async {
    final novo = produto.copyWith(id: 'p${_proximoId++}');
    _produtos.atual = [...items, novo];
    _registrar(
      novo,
      TipoMovimentacao.ajuste,
      novo.quantidade,
      Movimentacao.motivoInicial,
      autor,
    );
  }

  @override
  Future<void> update(Produto produto) async {
    final atual = _buscar(produto.id!);
    _trocar(produto.copyWith(quantidade: atual.quantidade));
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
    final produto = _buscar(produtoId);
    final variacao = Movimentacao.calcularVariacao(
      tipo: tipo,
      atual: produto.quantidade,
      informado: quantidade,
    );
    final movido = produto.copyWith(quantidade: produto.quantidade + variacao);
    _trocar(movido);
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

  Produto _buscar(String id) =>
      items.where((p) => p.id == id).firstOrNull ??
      (throw const ProdutoInexistenteException());

  void _trocar(Produto novo) =>
      _produtos.atual = [for (final p in items) p.id == novo.id ? novo : p];

  void _registrar(
    Produto produto,
    TipoMovimentacao tipo,
    int variacao,
    String motivo,
    AppUser autor,
  ) {
    _movimentacoes.atual = [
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
