import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/catalogo.dart';
import '../models/item_do_catalogo.dart';
import '../models/secao.dart';
import '../utils/codigo_de_barras.dart';
import '../utils/texto_do_produto.dart';
import '../utils/valores.dart';

/// Products that come registered with the app.
///
/// The files in `assets/catalogo` answer at once and without a connection.
/// Codes that are not there are looked up at Open Food Facts.
class CatalogoRepository {
  CatalogoRepository({AssetBundle? arquivos, http.Client? cliente})
      : _arquivos = arquivos ?? rootBundle,
        _cliente = cliente ?? http.Client();

  final AssetBundle _arquivos;
  final http.Client _cliente;

  late final Future<_Indice> _indice = _carregar();

  /// Answers of the service, so a code is never asked twice.
  final _consultados = <String, ItemDoCatalogo?>{};

  static const _espera = Duration(seconds: 6);

  Future<_Indice> _carregar() async {
    final [comuns, produtos] = await Future.wait([
      _arquivos.loadString('assets/catalogo/comuns.tsv', cache: false),
      _arquivos.loadString('assets/catalogo/produtos.tsv', cache: false),
    ]);
    return _Indice(
      const LineSplitter().convert(comuns).map(ItemDoCatalogo.comum).toList(),
      const LineSplitter()
          .convert(produtos)
          .map(ItemDoCatalogo.deProduto)
          .toList(),
    );
  }

  Future<int> get total async => (await _indice).itens.length;

  /// Common items of [secao], in alphabetical order.
  Future<List<ItemDoCatalogo>> daSecao(Secao secao) async => [
        for (final item in (await _indice).comuns)
          if ((item.secao ?? Catalogo.secaoDe(item.chave)) == secao) item,
      ];

  /// Items whose name or brand has every word of [texto], best ones first.
  Future<List<ItemDoCatalogo>> buscar(String texto, {int limite = 40}) async {
    final gtin = gtinDe(texto.trim());
    final indice = await _indice;
    if (gtin.isNotEmpty) {
      final item = indice.porCodigo[gtin];
      return [if (item != null) item];
    }
    return indice.buscar(texto, limite);
  }

  /// The common item that [nome] stands for, in singular or plural.
  Future<ItemDoCatalogo?> comum(String nome) async =>
      (await _indice).porNome[semPlural(nome)];

  /// The products that share most words with what is written on a package.
  Future<List<ItemDoCatalogo>> reconhecer(
    Iterable<String> textos, {
    int limite = 6,
  }) async =>
      (await _indice).reconhecer(textos, limite);

  /// The product with the barcode [gtin], or null when nobody registered it.
  ///
  /// Throws an [Exception] when the service could not be reached.
  Future<ItemDoCatalogo?> porCodigo(String gtin) async {
    final local = (await _indice).porCodigo[gtin];
    if (local != null) return local;
    if (_consultados.containsKey(gtin)) return _consultados[gtin];
    return _consultados[gtin] = await _consultar(gtin);
  }

  Future<ItemDoCatalogo?> _consultar(String gtin) async {
    final resposta = await _cliente.get(
      Uri.https('world.openfoodfacts.org', '/api/v3/product/$gtin.json', {
        'product_type': 'all',
        'lc': 'pt',
        'fields': 'product_name,product_name_pt,brands,quantity,'
            'image_front_url',
      }),
      // Browsers do not let a page change this header.
      headers: {if (!kIsWeb) 'User-Agent': 'Prateleira/3.1 (Android)'},
    ).timeout(_espera);
    if (resposta.statusCode == 404) return null;
    if (resposta.statusCode != 200) {
      throw http.ClientException('Status ${resposta.statusCode}');
    }
    final corpo = jsonDecode(utf8.decode(resposta.bodyBytes));
    if (corpo is! Map || corpo['product'] is! Map) return null;
    final produto = corpo['product'] as Map;
    String texto(String campo) => switch (produto[campo]) {
          final String valor => valor.trim(),
          final List<dynamic> valores => valores.join(', '),
          _ => '',
        };
    final (nome, medidaNoNome) = separarMedida(
      texto('product_name_pt').isEmpty
          ? texto('product_name')
          : texto('product_name_pt'),
    );
    final medida = limparMedida(texto('quantity'));
    if (nome.isEmpty) return null;
    return ItemDoCatalogo(
      codigo: gtin,
      nome: nome,
      marca: limparMarca(texto('brands')),
      medida: medida.isEmpty ? medidaNoNome : medida,
      foto: FotoDoProduto.lerEndereco(texto('image_front_url')),
    );
  }
}

class _Indice {
  _Indice(this.comuns, List<ItemDoCatalogo> produtos)
      : itens = [...comuns, ...produtos],
        porCodigo = {for (final p in produtos) p.codigo: p},
        porNome = {for (final c in comuns) semPlural(c.nome): c};

  final List<ItemDoCatalogo> comuns;

  /// Common items first, then products from the most to the least popular.
  final List<ItemDoCatalogo> itens;
  final Map<String, ItemDoCatalogo> porCodigo;
  final Map<String, ItemDoCatalogo> porNome;

  /// Text to search in, built on the first search: " leite integral itambe ".
  late final _textos = [
    for (final i in itens)
      ' ${emPalavras(i.comum ? i.nome : '${i.nome} ${i.marca} ${i.medida}')} ',
  ];

  List<ItemDoCatalogo> buscar(String texto, int limite) {
    final palavras = emPalavras(texto).split(' ').where((p) => p.isNotEmpty);
    if (palavras.isEmpty) return const [];
    final termos = [for (final p in palavras) ' $p'];
    // Names that start with what was typed, then whole words, then the rest.
    final grupos = [<int>[], <int>[], <int>[]];
    for (final (i, alvo) in _textos.indexed) {
      if (!termos.every(alvo.contains)) continue;
      final grupo = alvo.startsWith(termos.first)
          ? 0
          : (termos.every((t) => alvo.contains('$t ')) ? 1 : 2);
      grupos[grupo].add(i);
      if (grupos[0].length >= limite * 3) break;
    }
    // The same product often has more than one barcode.
    final vistos = <String>{};
    return grupos
        .expand((g) => g)
        .where((i) => vistos.add(_textos[i]))
        .take(limite)
        .map((i) => itens[i])
        .toList();
  }

  /// How many products have each word. Rare words say more.
  late final Map<String, List<int>> _ocorrencias = () {
    final mapa = <String, List<int>>{};
    for (final (i, alvo) in _textos.indexed) {
      for (final palavra in alvo.trim().split(' ').toSet()) {
        if (palavra.length > 2) (mapa[palavra] ??= []).add(i);
      }
    }
    return mapa;
  }();

  /// Printed on every package, so they tell nothing.
  static const _avisos = {
    'peso', 'liquido', 'liq', 'contem', 'gluten', 'nao', 'ingredientes', //
    'industria', 'brasileira', 'valor', 'energetico', 'porcao', 'fonte',
    'sabor', 'conteudo', 'validade', 'lote', 'para', 'com', 'sem',
    'vitaminas', 'calcio', 'ferro', 'zinco', 'proteinas', 'gorduras',
  };

  /// How much a word says about a product.
  double _peso(String palavra) =>
      math.log(itens.length / (_ocorrencias[palavra]?.length ?? itens.length));

  /// Known words that differ from a misread one by a single letter.
  Iterable<String> _parecidas(String lida) => lida.length < 5
      ? const []
      : _ocorrencias.keys.where((p) => diferemEmUmaLetra(lida, p));

  List<ItemDoCatalogo> reconhecer(Iterable<String> textos, int limite) {
    // What was read, and how sure it is that the name has it.
    final lidas = <String, double>{};
    for (final (linha, texto) in textos.indexed) {
      // The first lines have the largest letters.
      final destaque = 1 / (1 + linha * 0.08);
      // "500g" is often read as "5009".
      final separado = texto.replaceAllMapped(
        RegExp(r'(\d{2,})(9|gr?|ml)\b', caseSensitive: false),
        (m) => '${m[1]} ',
      );
      for (final palavra in emPalavras(separado).split(' ')) {
        if (palavra.length < 3 || _avisos.contains(palavra)) continue;
        if (_ocorrencias.containsKey(palavra)) {
          lidas.putIfAbsent(palavra, () => destaque);
        } else {
          for (final parecida in _parecidas(palavra)) {
            lidas.putIfAbsent(parecida, () => destaque * 0.6);
          }
        }
      }
    }
    final pontos = <int, double>{};
    lidas.forEach((palavra, certeza) {
      final peso = _peso(palavra) * certeza;
      for (final i in _ocorrencias[palavra]!) {
        pontos[i] = (pontos[i] ?? 0) + peso;
      }
    });
    // Prefers names that were read almost whole.
    final notas = pontos.map((i, soma) {
      final total = _textos[i]
          .trim()
          .split(' ')
          .toSet()
          .where(_ocorrencias.containsKey)
          .fold(0.0, (total, p) => total + _peso(p));
      return MapEntry(i, soma * (0.4 + 0.6 * soma / total));
    });
    final melhores = notas.keys.toList()
      ..sort((a, b) {
        final diferenca = notas[b]!.compareTo(notas[a]!);
        return diferenca != 0 ? diferenca : a.compareTo(b);
      });
    return [for (final i in melhores.take(limite)) itens[i]];
  }
}
