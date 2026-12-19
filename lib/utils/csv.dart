import '../models/produto.dart';
import 'formatos.dart';

/// Builds a spreadsheet of the stock.
///
/// Uses semicolons, decimal commas and a byte order mark, which is what Excel
/// expects in Portuguese.
String gerarCsvDeProdutos(List<Produto> produtos) {
  String data(DateTime? d) => d == null ? '' : formatarData(d);
  String valor(double v) => v.toStringAsFixed(2).replaceAll('.', ',');

  final linhas = [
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
        valor(p.custo),
        valor(p.valorTotal),
        data(p.fabricacao),
        data(p.validade),
      ],
  ];
  return '\uFEFF${linhas.map((l) => l.join(';')).join('\r\n')}\r\n';
}

/// Quotes user text. A leading apostrophe stops spreadsheets from running
/// values such as "=1+1" as formulas.
String _texto(String valor) {
  final seguro = RegExp(r'^[=+\-@\t\r]').hasMatch(valor) ? "'$valor" : valor;
  return '"${seguro.replaceAll('"', '""')}"';
}
