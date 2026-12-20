import 'unidade.dart';

/// What needs attention about a product, from most to least urgent.
enum SituacaoProduto { vencido, semEstoque, vencendo, baixo, normal }

/// A product kept in stock.
class Produto {
  const Produto({
    this.id,
    required this.nome,
    required this.quantidade,
    required this.setor,
    this.lote,
    this.fabricacao,
    this.validade,
    this.codigo = '',
    this.minimo = 0,
    this.custo = 0,
    this.unidade = Unidade.un,
    this.imagem = '',
    this.diasDeAviso = avisoPadrao,
  });

  /// Builds a product from Firestore data.
  ///
  /// Numbers may have been stored as `int` or as text by older versions of the
  /// app, so both are accepted. [toDate] converts a stored value (a Firestore
  /// `Timestamp`) into a [DateTime].
  factory Produto.fromMap(
    String id,
    Map<String, dynamic> map, {
    required DateTime Function(Object? value) toDate,
    int diasDeAviso = avisoPadrao,
  }) {
    DateTime? date(String field) =>
        map[field] == null ? null : toDate(map[field]);

    return Produto(
      id: id,
      nome: (map['nome'] as String?) ?? '',
      setor: (map['setor'] as String?) ?? '',
      quantidade: _toInt(map['quantidade']) ?? 0,
      lote: _toInt(map['lote']),
      fabricacao: date('fabricacao'),
      validade: date('validade'),
      codigo: (map['codigo'] as String?) ?? '',
      minimo: _toInt(map['minimo']) ?? 0,
      custo: (map['custo'] as num?)?.toDouble() ?? 0,
      unidade: Unidade.fromSigla(map['unidade'] as String?),
      imagem: (map['imagem'] as String?) ?? '',
      diasDeAviso: diasDeAviso,
    );
  }

  static const avisoPadrao = 30;

  /// Longest name, sector or code that the Firestore rules accept.
  static const limiteDeTexto = 200;

  final String? id;
  final String nome;
  final int quantidade;
  final String setor;
  final int? lote;
  final DateTime? fabricacao;

  /// Null for products that do not expire.
  final DateTime? validade;

  /// Barcode or SKU. Empty when the product has none.
  final String codigo;

  /// Stock level at which the product should be reordered. Zero disables it.
  final int minimo;

  /// Unit cost.
  final double custo;

  final Unidade unidade;

  /// Picture chosen from the catalog. Empty to let the name decide.
  final String imagem;

  /// How far ahead the expiry date starts to be flagged. It depends on the kind
  /// of space, and is not stored with the product.
  final int diasDeAviso;

  double get valorTotal => custo * quantidade;

  bool get semEstoque => quantidade <= 0;

  /// Out of stock, or at or below the minimum level.
  bool get estoqueBaixo => semEstoque || (minimo > 0 && quantidade <= minimo);

  /// Days from [now] until the expiry date. Negative when it has passed.
  int? diasParaVencer(DateTime now) {
    final validade = this.validade;
    if (validade == null) return null;
    // UTC dates, so a daylight saving change cannot shorten a day.
    return DateTime.utc(validade.year, validade.month, validade.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
  }

  /// Whether the expiry date has passed. The product is still good on the day.
  bool isExpired(DateTime now) => (diasParaVencer(now) ?? 0) < 0;

  bool isExpiringSoon(DateTime now) {
    final dias = diasParaVencer(now);
    return dias != null && dias >= 0 && dias <= diasDeAviso;
  }

  /// Whether the dates make sense: it cannot expire before being made.
  bool get hasValidDates =>
      validade == null ||
      fabricacao == null ||
      !validade!.isBefore(fabricacao!);

  SituacaoProduto situacao(DateTime now) {
    // Without units, there is nothing left to expire.
    if (semEstoque) return SituacaoProduto.semEstoque;
    if (isExpired(now)) return SituacaoProduto.vencido;
    if (isExpiringSoon(now)) return SituacaoProduto.vencendo;
    if (estoqueBaixo) return SituacaoProduto.baixo;
    return SituacaoProduto.normal;
  }

  Produto copyWith({String? id, int? quantidade, int? diasDeAviso}) {
    return Produto(
      id: id ?? this.id,
      nome: nome,
      quantidade: quantidade ?? this.quantidade,
      setor: setor,
      lote: lote,
      fabricacao: fabricacao,
      validade: validade,
      codigo: codigo,
      minimo: minimo,
      custo: custo,
      unidade: unidade,
      imagem: imagem,
      diasDeAviso: diasDeAviso ?? this.diasDeAviso,
    );
  }

  static int? _toInt(Object? value) {
    if (value is num) return value.toInt();
    return int.tryParse('$value');
  }
}
