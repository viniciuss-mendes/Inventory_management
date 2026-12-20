import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/utils/codigo_de_barras.dart';

void main() {
  test('accepts only codes with a valid check digit', () {
    expect(gtinDe('7891000100103'), '7891000100103');
    expect(gtinDe('7891000100104'), '');
    expect(gtinDe('78905498'), '78905498');
    expect(gtinDe('0000000000000'), '');
    expect(gtinDe('CAFE-500'), '');
  });

  test('gives every form of the same product one code', () {
    expect(gtinDe('036000291452'), '0036000291452');
    // Closed box, with the packaging digit in front.
    expect(gtinDe('17891000100100'), '7891000100103');
    expect(mesmoCodigo('036000291452', '0036000291452'), isTrue);
    expect(mesmoCodigo('', ''), isFalse);
    expect(mesmoCodigo('A-1', 'A-1'), isTrue);
  });

  test('reads validity and batch from GS1 codes', () {
    for (final texto in [
      ']d2010789100010010317270331103456',
      '(01)07891000100103(17)270331(10)3456',
      'https://id.gs1.org/01/07891000100103/10/3456?17=270331',
    ]) {
      final lido = CodigoLido.ler(texto);
      expect(lido.codigo, '7891000100103', reason: texto);
      expect(lido.validade, DateTime(2027, 3, 31), reason: texto);
      expect(lido.lote, '3456', reason: texto);
    }
    expect(
      CodigoLido.ler('(01)07891000100103(17)270200').validade,
      DateTime(2027, 2, 28),
    );
  });

  test('keeps any other text as it is', () {
    final lido = CodigoLido.ler(' https://exemplo.com/oferta ');
    expect(lido.codigo, 'https://exemplo.com/oferta');
    expect(lido.gtin, '');
    expect(CodigoLido.ler('2000010005000').interno, isTrue);
    expect(CodigoLido.ler('7891000100103').interno, isFalse);
  });
}
