import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/catalogo.dart';
import 'package:inventory_management/models/item_do_catalogo.dart';
import 'package:inventory_management/utils/codigo_de_barras.dart';

void main() {
  test('finds a picture from the name', () {
    const esperado = {
      'Arroz branco 5 kg': 'arroz',
      'Água sanitária 1 L': 'alvejante',
      'Água mineral 500 ml': 'agua',
      'Papel higiênico': 'papel',
      'Maçãs': 'maca',
      'Creme de leite': 'lata',
      'Leite com chocolate': 'leite',
      'Biscoito de chocolate ao leite': 'biscoito',
      'Milho para pipoca': 'pipoca',
      'Suco de laranja': 'suco',
      'Pães': 'pao',
      'Cabo USB': Catalogo.padrao,
    };
    for (final MapEntry(key: nome, value: imagem) in esperado.entries) {
      expect(Catalogo.sugerir(nome), imagem, reason: nome);
    }
  });

  test('a chosen picture wins, and an unknown one is replaced', () {
    expect(Catalogo.chave('cafe', nome: 'Arroz'), 'cafe');
    expect(Catalogo.chave('apagada', nome: 'Arroz'), 'arroz');
  });

  test('every picture exists, and none is left over', () {
    final arquivos = Directory('assets/itens')
        .listSync()
        .map((f) => f.uri.pathSegments.last.replaceAll('.webp', ''));
    expect(arquivos, unorderedEquals(Catalogo.imagens.keys));
  });

  test('every common item is complete', () {
    final itens = File('assets/catalogo/comuns.tsv')
        .readAsLinesSync()
        .map(ItemDoCatalogo.comum)
        .toList();
    expect(itens.length, greaterThan(200));
    expect({for (final i in itens) i.nome}, hasLength(itens.length));
    for (final item in itens) {
      expect(Catalogo.imagens, contains(item.imagem), reason: item.nome);
    }
  });

  test('every product has a valid barcode and fits the stored fields', () {
    final codigos = <String>{};
    for (final linha
        in File('assets/catalogo/produtos.tsv').readAsLinesSync()) {
      final item = ItemDoCatalogo.deProduto(linha);
      if (gtinDe(item.codigo) != item.codigo ||
          !codigos.add(item.codigo) ||
          item.nome.isEmpty ||
          item.nomeCompleto.length > 200 ||
          item.imagemDoProduto.length > 40 ||
          (item.imagem.isNotEmpty &&
              !Catalogo.imagens.containsKey(item.imagem)) ||
          (item.foto.isNotEmpty &&
              FotoDoProduto.ler(item.imagemDoProduto) == null)) {
        fail(linha);
      }
    }
    expect(codigos.length, greaterThan(30000));
  });
}
