import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/utils/texto_do_produto.dart';

void main() {
  test('tidies up names', () {
    expect(limparNome('BISCOITO  DE POLVILHO'), 'Biscoito de polvilho');
    expect(limparNome('Leite Moça'), 'Leite Moça');
    expect(limparNome('pão De Forma'), 'Pão de Forma');
    expect(limparNome('  '), '');
    expect(limparNome('a' * 200).length, 80);
  });

  test('keeps the first brand', () {
    expect(limparMarca('nestlé,Moça'), 'Nestlé');
    expect(limparMarca('PIRACANJUBA'), 'Piracanjuba');
    expect(limparMarca('AMA'), 'AMA');
    expect(limparMarca(''), '');
  });

  test('writes sizes in one way', () {
    const esperado = {
      '395G': '395 g',
      '1 litro': '1 L',
      '1.5 l': '1,5 L',
      '500 gramas': '500 g',
      '12 unidades': '12 un',
      'grande': '',
      '0 g': '',
    };
    for (final MapEntry(key: texto, value: medida) in esperado.entries) {
      expect(limparMedida(texto), medida, reason: texto);
    }
  });

  test('moves the size out of the name', () {
    expect(separarMedida('Nutella 350g'), ('Nutella', '350 g'));
    expect(separarMedida('Óleo de soja (900 ml)'), ('Óleo de soja', '900 ml'));
    expect(separarMedida('Cacau 70%'), ('Cacau 70%', ''));
  });
}
