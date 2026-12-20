import '../utils/codigo_de_barras.dart';
import '../utils/valores.dart';
import 'produto.dart';
import 'unidade.dart';

/// Units about to be stored: more of something that is already in the space,
/// or a new item.
class Entrada {
  const Entrada(this.produto, {this.existente});

  /// The item as it should be created. Its quantity is what is coming in.
  final Produto produto;

  /// The item that gets the units instead, when there is one.
  final Produto? existente;
}

/// The item of [produtos] that the same thing should be added to, if any.
///
/// A different expiry date makes a different batch, which is kept apart.
Produto? existentePara(
  List<Produto> produtos, {
  required String nome,
  String codigo = '',
  DateTime? validade,
}) {
  bool mesmaValidade(Produto p) => validade == null || p.validade == validade;
  if (codigo.isNotEmpty) {
    final mesmos = produtos.where((p) => mesmoCodigo(p.codigo, codigo));
    if (mesmos.isNotEmpty) return mesmos.where(mesmaValidade).firstOrNull;
  }
  final procurado = semPlural(nome);
  return produtos
      .where((p) => semPlural(p.nome) == procurado && mesmaValidade(p))
      // Another barcode is another product, even with the same name.
      .where((p) => codigo.isEmpty || p.codigo.isEmpty)
      .firstOrNull;
}

/// The only item whose name starts with what was said: "leite" may stand for
/// "Leite integral 1 L", as long as there is no other milk.
Produto? parecidoCom(List<Produto> produtos, String nome) {
  final exato = existentePara(produtos, nome: nome);
  if (exato != null) return exato;
  final inicio = '${semPlural(nome)} ';
  final parecidos =
      produtos.where((p) => semPlural(p.nome).startsWith(inicio)).toList();
  return parecidos.length == 1 ? parecidos.single : null;
}

/// [quantidade] in another unit, or null when they cannot be compared.
int? converterQuantidade(int quantidade, Unidade de, Unidade para) {
  const contaveis = {Unidade.un, Unidade.pacote, Unidade.caixa};
  if (de == para || (contaveis.contains(de) && contaveis.contains(para))) {
    return quantidade;
  }
  return switch ((de, para)) {
    (Unidade.kg, Unidade.g) || (Unidade.litro, Unidade.ml) => quantidade * 1000,
    (Unidade.g, Unidade.kg) ||
    (Unidade.ml, Unidade.litro) when quantidade % 1000 == 0 =>
      quantidade ~/ 1000,
    _ => null,
  };
}

/// How many units of [unidade] one tap adds. Nobody buys one gram.
int passoDe(Unidade unidade) =>
    unidade == Unidade.g || unidade == Unidade.ml ? 100 : 1;
