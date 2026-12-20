import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/models/item_do_catalogo.dart';
import 'package:inventory_management/models/secao.dart';
import 'package:inventory_management/repositories/catalogo_repository.dart';

import '../helpers/fakes.dart';

void main() {
  final catalogoCompleto = CatalogoRepository(arquivos: ArquivosDoApp());

  List<String> nomes(List<ItemDoCatalogo> itens) =>
      [for (final i in itens) i.nome];

  test('searches by name and brand, in any order and without accents',
      () async {
    final catalogo = catalogoDeTeste();
    expect(nomes(await catalogo.buscar('leite')), [
      'Leite Condensado',
      'Leite Integral',
    ]);
    expect(nomes(await catalogo.buscar('itambe lei')), ['Leite Integral']);
    expect(nomes(await catalogo.buscar('7891962036984')), ['Wafer Chocolate']);
    expect(await catalogo.buscar('  '), isEmpty);
    expect(await catalogo.buscar('eite'), isEmpty);
  });

  test('common items are found by section, in singular or plural', () async {
    final catalogo = catalogoDeTeste();
    expect(nomes(await catalogo.daSecao(Secao.hortifruti)), ['Banana']);
    expect((await catalogo.comum('bananas'))?.nome, 'Banana');
    expect((await catalogo.comum('ovo'))?.nome, 'Ovos');
    expect(await catalogo.comum('banana prata'), isNull);
    final arroz = (await catalogo.comum('arroz'))!;
    expect(arroz.lugar(TipoDeEspaco.casa), 'Despensa');
    expect(arroz.lugar(TipoDeEspaco.negocio), 'Mercearia');
  });

  test('recognizes a package from what is written on it', () async {
    final catalogo = catalogoDeTeste();
    final itens =
        await catalogo.reconhecer(['ITAMBÉ', 'Leite UHT', 'Integral']);
    expect(itens.first.codigo, '7896051130116');
    expect(await catalogo.reconhecer(['xyz']), isEmpty);
  });

  // Texts that ML Kit read in photos of real packages, mistakes included.
  for (final (codigo, textos) in [
    (
      '7891000104842',
      ['Nestle', '1kg', 'suodeu/', 'MEIO AMARGO', 'CHOCOLATE', 'PROFISSIONAL'],
    ),
    (
      '7891095200399',
      ['yok', 'FARINHA DE MILHO AMARELA', '5009', 'FARINHA BIJU DE MLHO'],
    ),
    (
      '7891515547226',
      ['RÚSTICA', 'Batata', 'Sadia', 'BAAAS PRE AITAS', 'PESO LIQ 1.05 kg'],
    ),
    (
      '7891962064840',
      ['Salgade', 'PANETTONE', '1Bauducca', 'QUEIJO', '809', 'FEITO COM'],
    ),
  ]) {
    test('recognizes ${textos[1]} among all products', () async {
      final [primeiro, ...] = await catalogoCompleto.reconhecer(textos);
      expect(primeiro.codigo, codigo);
    });
  }

  group('a code that is not in the app', () {
    const codigo = '7896004000855';

    test('is asked once to Open Food Facts', () async {
      final pedidos = <http.Request>[];
      final catalogo = catalogoDeTeste((pedido) async {
        pedidos.add(pedido);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'product': {
                'product_name': '',
                'product_name_pt': 'SUCRILHOS ORIGINAL 250G',
                'brands': "kellogg's, Outra",
                'image_front_url': 'https://images.openfoodfacts.org/images/'
                    'products/789/600/400/0855/front_pt.7.400.jpg',
              },
            }),
          ),
          200,
        );
      });

      final item = (await catalogo.porCodigo(codigo))!;
      expect(item.nome, 'Sucrilhos original');
      expect(item.marca, "Kellogg's");
      expect(item.medida, '250 g');
      expect(item.imagemDoProduto, 'off:$codigo:pt.7');
      await catalogo.porCodigo(codigo);
      expect(pedidos.single.url.path, '/api/v3/product/$codigo.json');
    });

    test('may be unknown there too', () async {
      expect(await catalogoDeTeste().porCodigo(codigo), isNull);
    });

    test('is asked again after a failure', () async {
      var falhar = true;
      final catalogo = catalogoDeTeste(
        (_) async => http.Response('{}', falhar ? 503 : 404),
      );
      await expectLater(catalogo.porCodigo(codigo), throwsException);
      falhar = false;
      expect(await catalogo.porCodigo(codigo), isNull);
    });
  });

  test('a photo is stored as a short reference', () {
    for (final (foto, endereco) in [
      (
        const FotoDoProduto('7891000100103', 'pt.59'),
        'https://images.openfoodfacts.org/images/products/789/100/010/0103/'
            'front_pt.59.200.jpg',
      ),
      (
        const FotoDoProduto('78939301', 'b:fr.6'),
        'https://images.openbeautyfacts.org/images/products/78939301/'
            'front_fr.6.200.jpg',
      ),
    ]) {
      expect(foto.endereco(200), endereco);
      expect(FotoDoProduto.lerEndereco(endereco), foto.foto);
      expect(FotoDoProduto.ler(foto.referencia)?.endereco(200), endereco);
    }
    expect(FotoDoProduto.ler('cafe'), isNull);
    expect(FotoDoProduto.ler('off:1/../../x:pt.1'), isNull);
    expect(FotoDoProduto.lerEndereco('https://exemplo.com/a.jpg'), '');
  });
}
