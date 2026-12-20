import '../models/planejamento.dart';
import '../models/produto.dart';
import 'formatos.dart';

/// Builds a spreadsheet of the stock.
///
/// Uses semicolons, decimal commas and a byte order mark, which is what Excel
/// expects in Portuguese.
String gerarCsvDeProdutos(List<Produto> produtos) {
  String data(DateTime? d) => d == null ? '' : formatarData(d);

  return _montar([
    [
      'Nome',
      'Código',
      'Setor',
      'Lote',
      'Quantidade',
      'Mínimo',
      'Custo unitário',
      'Valor total',
      'Fabricação',
      'Validade',
    ],
    for (final p in produtos)
      [
        _texto(p.nome),
        _texto(p.codigo),
        _texto(p.setor),
        '${p.lote ?? ''}',
        '${p.quantidade}',
        '${p.minimo}',
        _decimal(p.custo),
        _decimal(p.valorTotal),
        data(p.fabricacao),
        data(p.validade),
      ],
  ]);
}

/// Builds the list of what to buy to get through [dias] days.
String gerarCsvDeCompra(Planejamento planejamento, int dias) {
  return _montar([
    [
      'Produto',
      'Código',
      'Setor',
      'Em estoque',
      'Saída por dia',
      'Dias restantes',
      'Comprar',
      'Custo unitário',
      'Custo total',
    ],
    for (final i in planejamento.paraComprar(dias))
      [
        _texto(i.nome),
        _texto(i.principal.codigo),
        _texto(i.principal.setor),
        '${i.disponivel}',
        _decimal(i.consumoDiario ?? 0),
        '${i.diasRestantes ?? ''}',
        '${i.sugestaoDeCompra(dias)}',
        _decimal(i.custo),
        _decimal(i.sugestaoDeCompra(dias) * i.custo),
      ],
  ]);
}

String _montar(List<List<String>> linhas) =>
    '\uFEFF${linhas.map((l) => l.join(';')).join('\r\n')}\r\n';

String _decimal(double valor) => valor.toStringAsFixed(2).replaceAll('.', ',');

/// Quotes user text. A leading apostrophe stops spreadsheets from running
/// values such as "=1+1" as formulas.
String _texto(String valor) {
  final seguro = RegExp(r'^[=+\-@\t\r]').hasMatch(valor) ? "'$valor" : valor;
  return '"${seguro.replaceAll('"', '""')}"';
}
