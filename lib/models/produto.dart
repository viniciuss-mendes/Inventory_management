/// A product kept in stock.
class Produto {
  const Produto({
    this.id,
    required this.nome,
    required this.quantidade,
    required this.setor,
    required this.lote,
    required this.fabricacao,
    required this.validade,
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
  }) {
    return Produto(
      id: id,
      nome: (map['nome'] as String?) ?? '',
      setor: (map['setor'] as String?) ?? '',
      quantidade: _toInt(map['quantidade']),
      lote: _toInt(map['lote']),
      fabricacao: toDate(map['fabricacao']),
      validade: toDate(map['validade']),
    );
  }

  final String? id;
  final String nome;
  final int quantidade;
  final String setor;
  final int lote;
  final DateTime fabricacao;
  final DateTime validade;

  /// Whether the product is past its expiry date at [now].
  bool isExpired(DateTime now) => validade.isBefore(now);

  /// Whether the dates make sense: it cannot expire before being made.
  bool get hasValidDates => !validade.isBefore(fabricacao);

  static int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('$value') ?? 0;
  }
}
