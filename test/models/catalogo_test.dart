import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/catalogo.dart';

void main() {
  test('finds a picture from the name', () {
    const esperado = {
      'Arroz branco 5 kg': 'arroz',
      'Água sanitária 1 L': 'limpeza',
      'Água mineral 500 ml': 'agua',
      'Papel higiênico': 'papel',
      'Maçãs': 'maca',
      'Creme de leite': 'iogurte',
      'Salmão': Catalogo.padrao,
      'Cabo USB': Catalogo.padrao,
    };
    for (final MapEntry(key: nome, value: imagem) in esperado.entries) {
      expect(Catalogo.sugerir(nome), imagem, reason: nome);
    }
  });

  test('a chosen picture wins, and an unknown one is replaced', () {
    expect(Catalogo.arquivo('cafe', nome: 'Arroz'), endsWith('/cafe.webp'));
    expect(Catalogo.arquivo('apagada', nome: 'Arroz'), endsWith('/arroz.webp'));
  });

  test('every picture exists, and none is left over', () {
    final arquivos = Directory('assets/itens')
        .listSync()
        .map((f) => f.uri.pathSegments.last.replaceAll('.webp', ''));
    expect(arquivos, unorderedEquals(Catalogo.imagens.keys));
  });
}
