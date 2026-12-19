import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/produto.dart';

DateTime _asDate(Object? value) => value as DateTime;

void main() {
  group('Produto.fromMap', () {
    test('reads a complete document', () {
      final produto = Produto.fromMap(
        'abc',
        {
          'nome': 'Arroz',
          'setor': 'Alimentos',
          'lote': 12,
          'quantidade': 40,
          'fabricacao': DateTime(2026, 1, 10),
          'validade': DateTime(2026, 12, 10),
        },
        toDate: _asDate,
      );

      expect(produto.id, 'abc');
      expect(produto.nome, 'Arroz');
      expect(produto.setor, 'Alimentos');
      expect(produto.lote, 12);
      expect(produto.quantidade, 40);
      expect(produto.validade, DateTime(2026, 12, 10));
    });

    test('accepts numbers stored as text by older versions', () {
      final produto = Produto.fromMap(
        'x',
        {
          'nome': 'Feijão',
          'setor': 'Alimentos',
          'lote': '7',
          'quantidade': '3',
          'fabricacao': DateTime(2026, 1, 1),
          'validade': DateTime(2026, 2, 1),
        },
        toDate: _asDate,
      );

      expect(produto.lote, 7);
      expect(produto.quantidade, 3);
    });
  });

  group('expiry', () {
    final produto = Produto(
      nome: 'Leite',
      quantidade: 1,
      setor: 'Laticínios',
      lote: 1,
      fabricacao: DateTime(2026, 1, 1),
      validade: DateTime(2026, 1, 31),
    );

    test('is expired after the expiry date', () {
      expect(produto.isExpired(DateTime(2026, 2, 1)), isTrue);
    });

    test('is not expired before the expiry date', () {
      expect(produto.isExpired(DateTime(2026, 1, 15)), isFalse);
    });

    test('rejects an expiry date before the manufacturing date', () {
      final invalid = Produto(
        nome: 'Leite',
        quantidade: 1,
        setor: 'Laticínios',
        lote: 1,
        fabricacao: DateTime(2026, 5, 1),
        validade: DateTime(2026, 1, 1),
      );

      expect(invalid.hasValidDates, isFalse);
      expect(produto.hasValidDates, isTrue);
    });
  });
}
