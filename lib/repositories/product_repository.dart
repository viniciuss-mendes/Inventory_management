import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../models/unidade.dart';
import 'sem_conexao_exception.dart';

/// Access to the stock of one space. Screens depend on this interface, not on
/// Firestore, which keeps them easy to test.
///
/// The quantity of a product only changes together with a [Movimentacao], so
/// the history always explains the current stock. The Firestore rules enforce
/// the same thing.
///
/// Every change needs a connection, and fails without one instead of waiting
/// to be sent later.
abstract class ProductRepository {
  /// Emits [SemConexaoException] while the stock cannot be loaded.
  Stream<List<Produto>> watchAll();

  /// Emits null when the product does not exist (or was deleted).
  Stream<Produto?> watchById(String id);

  /// Adds a product and records its initial quantity in the history.
  Future<void> add(Produto produto, {required AppUser autor});

  /// Updates everything except the quantity.
  Future<void> update(Produto produto);

  Future<void> delete(String id);

  /// Changes the quantity of a product and records why.
  ///
  /// Throws [EstoqueInsuficienteException] if there are not enough units, and
  /// [ProdutoInexistenteException] if the product was deleted.
  Future<void> move({
    required String produtoId,
    required TipoMovimentacao tipo,
    required int quantidade,
    required String motivo,
    required AppUser autor,
  });

  /// Latest history entries first, optionally of a single product.
  Stream<List<Movimentacao>> watchMovements({String? produtoId, int limit});
}

class FirestoreProductRepository implements ProductRepository {
  FirestoreProductRepository(
    this.espacoId, {
    this.diasDeAviso = Produto.avisoPadrao,
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final String espacoId;
  final int diasDeAviso;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> get _espaco =>
      _firestore.collection('espacos').doc(espacoId);

  CollectionReference<Map<String, dynamic>> get _produtos =>
      _espaco.collection('produtos');

  CollectionReference<Map<String, dynamic>> get _movimentacoes =>
      _espaco.collection('movimentacoes');

  @override
  Stream<List<Produto>> watchAll() {
    return _produtos.snapshots(includeMetadataChanges: true).map((snapshot) {
      if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) {
        throw const SemConexaoException();
      }
      return snapshot.docs
          .map((doc) => _toProduto(doc.id, doc.data()))
          .toList();
    });
  }

  @override
  Stream<Produto?> watchById(String id) {
    return _produtos.doc(id).snapshots().map((doc) {
      final data = doc.data();
      return data == null ? null : _toProduto(doc.id, data);
    });
  }

  @override
  Future<void> add(Produto produto, {required AppUser autor}) {
    final doc = _produtos.doc();
    final movimentacao = _movimentacoes.doc();
    // Transactions fail without a connection. A plain write would wait for one
    // forever, and be sent twice if the user tried again.
    return _firestore.runTransaction((transaction) async {
      transaction
        ..set(doc, {
          for (final campo in _campos(produto).entries)
            if (campo.value != null) campo.key: campo.value,
          'quantidade': produto.quantidade,
          'ultimaMovimentacao': movimentacao.id,
        })
        ..set(
          movimentacao,
          _movimentacaoMap(
            produtoId: doc.id,
            produtoNome: produto.nome,
            tipo: TipoMovimentacao.ajuste,
            variacao: produto.quantidade,
            saldo: produto.quantidade,
            motivo: Movimentacao.motivoInicial,
            custo: produto.custo,
            autor: autor,
          ),
        );
    });
  }

  @override
  Future<void> update(Produto produto) {
    return _firestore.runTransaction((transaction) async {
      transaction.update(_produtos.doc(produto.id), {
        for (final campo in _campos(produto).entries)
          campo.key: campo.value ?? FieldValue.delete(),
      });
    });
  }

  @override
  Future<void> delete(String id) {
    return _firestore.runTransaction((transaction) async {
      transaction.delete(_produtos.doc(id));
    });
  }

  @override
  Future<void> move({
    required String produtoId,
    required TipoMovimentacao tipo,
    required int quantidade,
    required String motivo,
    required AppUser autor,
  }) {
    final doc = _produtos.doc(produtoId);
    final movimentacao = _movimentacoes.doc();

    // A transaction, so two people moving the same product never overwrite
    // each other's change.
    return _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(doc);
      final data = snapshot.data();
      if (data == null) throw const ProdutoInexistenteException();

      final produto = _toProduto(produtoId, data);
      final variacao = Movimentacao.calcularVariacao(
        tipo: tipo,
        atual: produto.quantidade,
        informado: quantidade,
      );
      final saldo = produto.quantidade + variacao;

      transaction
        ..update(doc, {
          'quantidade': saldo,
          'ultimaMovimentacao': movimentacao.id,
        })
        ..set(
          movimentacao,
          _movimentacaoMap(
            produtoId: produtoId,
            produtoNome: produto.nome,
            tipo: tipo,
            variacao: variacao,
            saldo: saldo,
            motivo: motivo,
            custo: produto.custo,
            autor: autor,
          ),
        );
    });
  }

  @override
  Stream<List<Movimentacao>> watchMovements({
    String? produtoId,
    int limit = 100,
  }) {
    Query<Map<String, dynamic>> query = _movimentacoes;
    if (produtoId != null) {
      query = query.where('produtoId', isEqualTo: produtoId);
    }
    return query.orderBy('data', descending: true).limit(limit).snapshots().map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return Movimentacao(
              id: doc.id,
              produtoId: (data['produtoId'] as String?) ?? '',
              produtoNome: (data['produtoNome'] as String?) ?? '',
              tipo: TipoMovimentacao.fromValor(data['tipo'] as String?),
              quantidade: (data['quantidade'] as num?)?.toInt() ?? 0,
              saldo: (data['saldo'] as num?)?.toInt() ?? 0,
              motivo: (data['motivo'] as String?) ?? '',
              usuarioNome: (data['usuarioNome'] as String?) ?? '',
              custo: (data['custo'] as num?)?.toDouble() ?? 0,
              // Null until the server confirms a write made on this device.
              data: data['data'] == null
                  ? DateTime.now()
                  : _timestampToDate(data['data']),
            );
          }).toList(),
        );
  }

  /// Editable fields. Null means the product does not have that field.
  static Map<String, Object?> _campos(Produto produto) => {
        'nome': produto.nome,
        'setor': produto.setor,
        'codigo': produto.codigo,
        'minimo': produto.minimo,
        'custo': produto.custo,
        'unidade': produto.unidade == Unidade.un ? null : produto.unidade.sigla,
        'imagem': produto.imagem.isEmpty ? null : produto.imagem,
        'lote': produto.lote,
        'fabricacao': _toTimestamp(produto.fabricacao),
        'validade': _toTimestamp(produto.validade),
      };

  static Map<String, Object?> _movimentacaoMap({
    required String produtoId,
    required String produtoNome,
    required TipoMovimentacao tipo,
    required int variacao,
    required int saldo,
    required String motivo,
    required double custo,
    required AppUser autor,
  }) =>
      {
        'produtoId': produtoId,
        'produtoNome': produtoNome,
        'tipo': tipo.valor,
        'quantidade': variacao,
        'saldo': saldo,
        'motivo': motivo,
        'custo': custo,
        'usuarioId': autor.id,
        'usuarioNome': autor.name,
        'data': FieldValue.serverTimestamp(),
      };

  Produto _toProduto(String id, Map<String, dynamic> data) => Produto.fromMap(
        id,
        data,
        toDate: _timestampToDate,
        diasDeAviso: diasDeAviso,
      );

  static Timestamp? _toTimestamp(DateTime? date) =>
      date == null ? null : Timestamp.fromDate(date);

  static DateTime _timestampToDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
