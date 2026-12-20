import 'dart:async';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../models/item_da_lista.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../repositories/espaco_repository.dart';
import '../repositories/lista_repository.dart';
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

  Map<String, AppUser> get perfis => _users.atual;

  @override
  Stream<AppUser?> watchById(String id) => _users.observar().map((u) => u[id]);

  @override
  Future<void> create(AppUser user) async =>
      _users.atual = {..._users.atual, user.id: user};
}

/// Spaces and invitations that live only in memory.
///
/// Like the other ones, it behaves as its Firestore counterpart: the same
/// contract tests run against both.
class InMemoryEspacoRepository implements EspacoRepository {
  InMemoryEspacoRepository([
    Iterable<Espaco> espacos = const [],
    Iterable<Convite> convites = const [],
  ])  : _espacos = ValorObservavel([...espacos]),
        _convites = ValorObservavel([...convites]);

  final ValorObservavel<List<Espaco>> _espacos;
  final ValorObservavel<List<Convite>> _convites;
  var _proximoId = 0;

  List<Espaco> get espacos => _espacos.atual;

  List<Convite> get convites => _convites.atual;

  @override
  Stream<List<Espaco>> watchDe(String uid) => _espacos.observar().map(
        (todos) => todos.where((e) => e.membro(uid) != null).toList()
          ..sort((a, b) => a.nome.compareTo(b.nome)),
      );

  @override
  Future<String> criar({
    required String nome,
    required TipoDeEspaco tipo,
    required AppUser dono,
  }) async {
    final id = 'e${_proximoId++}';
    _espacos.atual = [
      ...espacos,
      Espaco(
        id: id,
        nome: nome,
        tipo: tipo,
        membros: [dono.comoMembro(Papel.dono)],
      ),
    ];
    return id;
  }

  @override
  Future<void> renomear(Espaco espaco, String nome) async =>
      _trocar(espaco.id, (e) => e.copyWith(nome: nome));

  @override
  Future<void> mudarPapel(Espaco espaco, String uid, Papel papel) async =>
      _trocar(
        espaco.id,
        (e) => e.copyWith(
          membros: [
            for (final m in e.membros)
              m.id == uid
                  ? Membro(id: m.id, nome: m.nome, email: m.email, papel: papel)
                  : m,
          ],
        ),
      );

  @override
  Future<void> remover(Espaco espaco, String uid) async => _trocar(
        espaco.id,
        (e) => e.copyWith(
          membros: e.membros.where((m) => m.id != uid).toList(),
        ),
      );

  void _trocar(String id, Espaco Function(Espaco) mudar) => _espacos.atual = [
        for (final e in espacos) e.id == id ? mudar(e) : e,
      ];

  @override
  Future<Convite> convidar({
    required Espaco espaco,
    required String email,
    required Papel papel,
    required AppUser autor,
  }) async {
    final destino = email.trim().toLowerCase();
    conferirConvite(
      espaco,
      destino,
      convites.where((c) => c.espacoId == espaco.id),
    );
    final convite = Convite(
      id: 'c${_proximoId++}',
      espacoId: espaco.id,
      espacoNome: espaco.nome,
      tipo: espaco.tipo,
      email: destino,
      papel: papel,
      autorNome: autor.name,
      expiraEm: DateTime.now().add(Convite.validade),
    );
    _convites.atual = [...convites, convite];
    return convite;
  }

  @override
  Stream<List<Convite>> watchConvites(String espacoId) =>
      _abertos((c) => c.espacoId == espacoId);

  @override
  Stream<List<Convite>> watchConvitesPara(String email) =>
      _abertos((c) => c.email == email.toLowerCase());

  Stream<List<Convite>> _abertos(bool Function(Convite) filtro) =>
      _convites.observar().map(
            (todos) => todos
                .where((c) => filtro(c) && !c.expirou(DateTime.now()))
                .toList(),
          );

  @override
  Future<void> aceitar(Convite convite, AppUser usuario) async {
    final aberto = convites.any((c) => c.id == convite.id);
    if (!aberto || convite.expirou(DateTime.now())) {
      throw const ConviteException(FalhaDeConvite.expirado);
    }
    _trocar(
      convite.espacoId,
      (e) => e.copyWith(
        membros: [...e.membros, usuario.comoMembro(convite.papel)],
      ),
    );
    await descartar(convite);
  }

  @override
  Future<void> descartar(Convite convite) async =>
      _convites.atual = convites.where((c) => c.id != convite.id).toList();
}

/// A shopping list that lives only in memory.
class InMemoryListaRepository implements ListaRepository {
  InMemoryListaRepository([Iterable<ItemDaLista> itens = const []])
      : _itens = ValorObservavel([...itens]);

  final ValorObservavel<List<ItemDaLista>> _itens;
  var _proximoId = 0;

  List<ItemDaLista> get itens => _itens.atual;

  @override
  Stream<List<ItemDaLista>> watch() => _itens.observar();

  @override
  Future<void> adicionar(
    List<ItemDaLista> itens, {
    required AppUser autor,
  }) async {
    _itens.atual = [
      ..._itens.atual,
      for (final i in itens)
        ItemDaLista(
          id: 'l${_proximoId++}',
          nome: i.nome,
          quantidade: i.quantidade,
          produtoId: i.produtoId,
          autorNome: autor.name,
        ),
    ];
  }

  @override
  Future<void> marcar(String id, {required bool comprado}) async =>
      _itens.atual = [
        for (final i in itens) i.id == id ? i.copyWith(comprado: comprado) : i,
      ];

  @override
  Future<void> remover(String id) async =>
      _itens.atual = itens.where((i) => i.id != id).toList();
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
    this.diasDeAviso = Produto.avisoPadrao,
  ])  : _produtos = ValorObservavel([
          for (final (i, p) in products.indexed)
            p.copyWith(id: p.id ?? 'p$i', diasDeAviso: diasDeAviso),
        ]),
        _movimentacoes = ValorObservavel([...historico]) {
    _proximoId = items.length;
  }

  final ValorObservavel<List<Produto>> _produtos;
  final ValorObservavel<List<Movimentacao>> _movimentacoes;

  /// Never goes back, so a new product cannot take the id, and the history, of
  /// a deleted one.
  late int _proximoId;

  final int diasDeAviso;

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
    final novo = produto.copyWith(
      id: 'p${_proximoId++}',
      diasDeAviso: diasDeAviso,
    );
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
    _trocar(
      produto.copyWith(
        quantidade: atual.quantidade,
        diasDeAviso: diasDeAviso,
      ),
    );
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
        custo: produto.custo,
      ),
      ...historico,
    ];
  }
}
