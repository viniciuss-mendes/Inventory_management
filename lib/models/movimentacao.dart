/// Kind of stock change. The [valor] is what is stored in Firestore.
enum TipoMovimentacao {
  entrada('entrada', 'Entrada'),
  saida('saida', 'Saída'),
  ajuste('ajuste', 'Contagem');

  const TipoMovimentacao(this.valor, this.label);

  final String valor;
  final String label;

  static TipoMovimentacao fromValor(String? valor) {
    return TipoMovimentacao.values.firstWhere(
      (t) => t.valor == valor,
      orElse: () => TipoMovimentacao.ajuste,
    );
  }
}

/// Thrown when a stock change would leave a negative quantity.
class EstoqueInsuficienteException implements Exception {
  const EstoqueInsuficienteException(this.disponivel);

  final int disponivel;
}

/// Thrown when the product was deleted in the meantime.
class ProdutoInexistenteException implements Exception {
  const ProdutoInexistenteException();
}

/// An entry of the stock history. Entries are never edited or deleted.
class Movimentacao {
  const Movimentacao({
    this.id,
    required this.produtoId,
    required this.produtoNome,
    required this.tipo,
    required this.quantidade,
    required this.saldo,
    required this.motivo,
    required this.usuarioNome,
    required this.data,
    this.custo = 0,
  });

  /// Reason of the entry that records the quantity of a new product.
  static const motivoInicial = 'Estoque inicial';

  static const _motivosDePerda = {
    'Perda ou avaria',
    'Estragou',
    'Vencimento',
  };

  final String? id;
  final String produtoId;
  final String produtoNome;
  final TipoMovimentacao tipo;

  /// Signed change: negative when units left the stock.
  final int quantidade;

  /// Quantity in stock after the change.
  final int saldo;
  final String motivo;
  final String usuarioNome;
  final DateTime data;

  /// Unit cost at the time, so later price changes do not rewrite the past.
  final double custo;

  /// Value of the units moved, always positive.
  double get valor => quantidade.abs() * custo;

  /// Units that left because someone needed them.
  bool get ehConsumo =>
      tipo == TipoMovimentacao.saida && !_motivosDePerda.contains(motivo);

  /// Units that left because they broke or expired.
  bool get ehPerda =>
      tipo == TipoMovimentacao.saida && _motivosDePerda.contains(motivo);

  /// The signed change that moving [informado] units causes on [atual].
  ///
  /// For [TipoMovimentacao.ajuste], [informado] is the counted total.
  static int calcularVariacao({
    required TipoMovimentacao tipo,
    required int atual,
    required int informado,
  }) {
    final variacao = switch (tipo) {
      TipoMovimentacao.entrada => informado,
      TipoMovimentacao.saida => -informado,
      TipoMovimentacao.ajuste => informado - atual,
    };
    if (atual + variacao < 0) throw EstoqueInsuficienteException(atual);
    return variacao;
  }
}
