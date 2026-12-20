// Builds assets/catalogo/produtos.tsv from the public exports of Open Food
// Facts, Open Beauty Facts and Open Products Facts:
//
//   dart run tool/gerar_catalogo.dart <export.csv.gz>...
//
// The exports are listed at https://world.openfoodfacts.org/data.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:inventory_management/models/catalogo.dart';
import 'package:inventory_management/models/item_do_catalogo.dart';
import 'package:inventory_management/utils/codigo_de_barras.dart';
import 'package:inventory_management/utils/texto_do_produto.dart';

typedef _Linha = ({
  String codigo,
  String nome,
  String marca,
  String medida,
  String foto,
  String categorias,
  bool brasileiro,
  int leituras,
  double completa,
});

/// The exports only have the main name of a product, which may be in another
/// language. Those go to the end of the search when there is no other.
final _estrangeiro = RegExp(
  r'\b(with|and|the|of|full|flavou?r|condensed|milk|butter|cream|bread|'
  r'sugar|cheese|juice|water|coffee|rice|beans|salt|oil|sauce|whole|powder|'
  r'con|y|pan|leche|queso|galletas?|harina|aceite|jugo|fresa|frutilla|'
  r'avellana|tostadas?|mantequilla|crema|tratamiento|papas|'
  r'avec|lait|et|aux?|du|mit|und)\b',
  caseSensitive: false,
);

/// Pictures for names that say nothing, such as a brand. The last categories
/// of a product are the most specific ones.
const _categorias = {
  'sodas': 'refrigerante',
  'energy-drinks': 'refrigerante',
  'beers': 'cerveja',
  'wines': 'vinho',
  'alcoholic-beverages': 'vinho',
  'waters': 'agua',
  'juices-and-nectars': 'suco',
  'fruit-based-beverages': 'suco',
  'plant-based-milk-alternatives': 'leite',
  'cocoa-and-chocolate-powders': 'achocolatado',
  'chocolate-powders': 'achocolatado',
  'coffees': 'cafe',
  'teas': 'cha',
  'yogurts': 'iogurte',
  'fermented-milk-drinks': 'iogurte',
  'dairy-desserts': 'iogurte',
  'milk-powders': 'leite_po',
  'milks': 'leite',
  'cheeses': 'queijo',
  'butters': 'margarina',
  'margarines': 'margarina',
  'hams': 'frios',
  'sausages': 'linguica',
  'fishes': 'peixe',
  'seafood': 'peixe',
  'poultries': 'frango',
  'meats': 'carne',
  'meat-analogues': 'carne',
  'ice-creams-and-sorbets': 'sorvete',
  'breakfast-cereals': 'cereal',
  'cereal-bars': 'granola',
  'protein-bars': 'granola',
  'dietary-supplements': 'leite_po',
  'chocolates': 'chocolate',
  'chocolate-candies': 'chocolate',
  'cocoa-and-hazelnuts-spreads': 'chocolate',
  'candies': 'chocolate',
  'confectioneries': 'chocolate',
  'biscuits': 'biscoito',
  'biscuits-and-cakes': 'biscoito',
  'cakes': 'bolo',
  'breads': 'pao',
  'pizzas': 'pao',
  'crisps': 'salgadinho',
  'salty-snacks': 'salgadinho',
  'nuts': 'granola',
  'sauces': 'molho',
  'condiments': 'sal',
  'spices': 'sal',
  'pastas': 'macarrao',
  'noodles': 'macarrao',
  'rices': 'arroz',
  'legumes': 'feijao',
  'flours': 'farinha',
  'olive-oils': 'azeite',
  'vegetable-oils': 'oleo',
  'sugars': 'acucar',
  'sweeteners': 'acucar',
  'honeys': 'acucar',
  'jams': 'lata',
  'canned-foods': 'lata',
  'fruits': 'maca',
  'vegetables': 'verdura',
  'beverages': 'suco',
  'dairies': 'leite',
  'snacks': 'biscoito',
  'toothpastes': 'creme_dental',
  'soaps': 'sabonete',
  'hair': 'shampoo',
  'body': 'shampoo',
  'face': 'shampoo',
};

String _imagem(String nome, String categorias) {
  if (Catalogo.sugerir(nome) != Catalogo.padrao) return '';
  return categorias
          .split(',')
          .reversed
          .map((c) => _categorias[c.replaceFirst('en:', '')])
          .nonNulls
          .firstOrNull ??
      '';
}

Future<void> main(List<String> arquivos) async {
  final linhas = <String, _Linha>{};
  for (final arquivo in arquivos) {
    await _ler(File(arquivo), linhas);
    stdout.writeln('$arquivo: ${linhas.length}');
  }
  await _traduzir(linhas);

  // The order of the search: the most scanned ones first in each group.
  int grupo(_Linha l) =>
      _estrangeiro.hasMatch(l.nome) ? 2 : (l.brasileiro ? 0 : 1);
  final ordenadas = linhas.values.toList()
    ..sort((a, b) {
      for (final diferenca in [
        grupo(a).compareTo(grupo(b)),
        b.leituras.compareTo(a.leituras),
        b.completa.compareTo(a.completa),
      ]) {
        if (diferenca != 0) return diferenca;
      }
      return a.codigo.compareTo(b.codigo);
    });
  final saida = File('assets/catalogo/produtos.tsv').openWrite();
  for (final l in ordenadas) {
    saida.write(
      '${[
        l.codigo,
        l.nome,
        l.marca,
        l.medida,
        l.foto,
        _imagem(l.nome, l.categorias),
      ].join('\t').trimRight()}\n',
    );
  }
  await saida.close();
}

/// Asks for the Portuguese names of the products that have a foreign one, many
/// at a time and within the limit of the service, 10 searches per minute.
Future<void> _traduzir(Map<String, _Linha> linhas) async {
  final codigos = [
    for (final l in linhas.values)
      if (_estrangeiro.hasMatch(l.nome)) l.codigo,
  ];
  stdout.writeln('${codigos.length} foreign names');
  for (var i = 0; i < codigos.length; i += 100) {
    if (i > 0) await Future<void>.delayed(const Duration(seconds: 7));
    final resposta = await _pedir(
      Uri.https('world.openfoodfacts.org', '/api/v2/search', {
        'code': codigos.skip(i).take(100).join(','),
        'fields': 'code,product_name_pt',
        'page_size': '100',
      }),
    );
    if (resposta.statusCode != 200) {
      stderr.writeln('Skipped a batch: status ${resposta.statusCode}');
      continue;
    }
    final corpo = jsonDecode(utf8.decode(resposta.bodyBytes)) as Map;
    for (final produto in (corpo['products'] as List).cast<Map>()) {
      final (nome, medida) =
          separarMedida(produto['product_name_pt'] as String? ?? '');
      final l = linhas[produto['code']];
      if (l == null || nome.isEmpty) continue;
      linhas[l.codigo] = (
        codigo: l.codigo,
        nome: nome,
        marca: l.marca,
        medida: l.medida.isEmpty ? medida : l.medida,
        foto: l.foto,
        categorias: l.categorias,
        brasileiro: l.brasileiro,
        leituras: l.leituras,
        completa: l.completa,
      );
    }
  }
}

/// Waits and tries again while the service is busy.
Future<http.Response> _pedir(Uri endereco, [int tentativas = 4]) async {
  final resposta = await http.get(
    endereco,
    headers: {'User-Agent': 'Prateleira/3.1 (catalogue)'},
  );
  if (resposta.statusCode != 503 || tentativas == 1) return resposta;
  await Future<void>.delayed(const Duration(seconds: 20));
  return _pedir(endereco, tentativas - 1);
}

Future<void> _ler(File arquivo, Map<String, _Linha> linhas) async {
  final texto = arquivo
      .openRead()
      .transform(gzip.decoder)
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter());
  late Map<String, int> colunas;
  var cabecalho = true;
  await for (final linha in texto) {
    if (cabecalho) {
      colunas = {for (final (i, c) in linha.split('\t').indexed) c: i};
      cabecalho = false;
      continue;
    }
    final brasileiro = linha.startsWith('789') || linha.startsWith('790');
    if (!brasileiro && !linha.contains('en:brazil')) continue;
    final campos = linha.split('\t');
    String campo(String nome) {
      final i = colunas[nome];
      return i == null || i >= campos.length ? '' : campos[i];
    }

    final codigo = gtinDe(campo('code'));
    // Codes that start with 2 belong to a single shop.
    if (codigo.isEmpty || codigo.startsWith('2')) continue;
    final (nome, medidaNoNome) = separarMedida(campo('product_name'));
    final medida = limparMedida(campo('quantity'));
    final foto = FotoDoProduto.lerEndereco(campo('image_small_url'));
    if (!RegExp('[A-Za-zÀ-ÿ]{3}').hasMatch(nome)) continue;
    // Imported products are kept when someone described them in Portuguese.
    if (!brasileiro && !foto.contains('pt.')) continue;

    final marca =
        campo('brands').isEmpty ? campo('brands_en') : campo('brands');
    linhas[codigo] = (
      codigo: codigo,
      nome: nome,
      marca: limparMarca(marca),
      medida: medida.isEmpty ? medidaNoNome : medida,
      foto: foto,
      categorias: campo('categories_tags'),
      brasileiro: brasileiro,
      leituras: int.tryParse(campo('unique_scans_n')) ?? 0,
      completa: double.tryParse(campo('completeness')) ?? 0,
    );
  }
}
