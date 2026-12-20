import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';

DateTime _asDate(Object? value) => value as DateTime;

Produto _produto({
  int quantidade = 10,
  int minimo = 0,
  DateTime? fabricacao,
  DateTime? validade,
}) {
  return Produto(
    nome: 'Leite',
    quantidade: quantidade,
    setor: 'Laticínios',
    minimo: minimo,
    fabricacao: fabricacao,
    validade: validade,
  );
}

void main() {
  group('Produto.fromMap', () {
    test('reads a complete document', () {
      final produto = Produto.fromMap(
        'abc',
        {
          'nome': 'Arroz',
          'setor': 'Alimentos',
          'codigo': '789',
          'minimo': 5,
          'custo': 12,
          'lote': 12,
          'quantidade': 40,
          'fabricacao': DateTime(2026, 1, 10),
          'validade': DateTime(2026, 12, 10),
        },
        toDate: _asDate,
      );

      expect(produto.id, 'abc');
      expect(produto.codigo, '789');
      expect(produto.minimo, 5);
      expect(produto.valorTotal, 480);
      expect(produto.lote, 12);
      expect(produto.validade, DateTime(2026, 12, 10));
    });

    test('accepts numbers stored as text and missing fields', () {
      final produto = Produto.fromMap(
        'x',
        {'nome': 'Feijão', 'setor': 'A', 'lote': '7', 'quantidade': '3'},
        toDate: _asDate,
      );

      expect(produto.lote, 7);
      expect(produto.quantidade, 3);
      expect(produto.minimo, 0);
      expect(produto.validade, isNull);
    });
  });

  group('expiry', () {
    final produto = _produto(validade: DateTime(2026, 1, 31));

    test('is still good on the expiry date, and expired the day after', () {
      expect(produto.isExpired(DateTime(2026, 1, 31, 18)), isFalse);
      expect(produto.isExpired(DateTime(2026, 2, 1)), isTrue);
    });

    test('is flagged during the warning period', () {
      expect(produto.isExpiringSoon(DateTime(2025, 12, 31)), isFalse);
      expect(produto.isExpiringSoon(DateTime(2026, 1, 1)), isTrue);
      expect(produto.isExpiringSoon(DateTime(2026, 2, 1)), isFalse);
    });

    test('a home is warned later than a shop', () {
      final emCasa = produto.copyWith(diasDeAviso: 7);
      expect(emCasa.isExpiringSoon(DateTime(2026, 1, 23)), isFalse);
      expect(emCasa.isExpiringSoon(DateTime(2026, 1, 24)), isTrue);
    });

    test('products without an expiry date never expire', () {
      expect(_produto().isExpired(DateTime(2999)), isFalse);
    });

    test('rejects an expiry date before the manufacturing date', () {
      final invalid = _produto(
        fabricacao: DateTime(2026, 5),
        validade: DateTime(2026),
      );
      expect(invalid.hasValidDates, isFalse);
      expect(produto.hasValidDates, isTrue);
    });
  });

  test('situacao reports the most urgent problem', () {
    final agora = DateTime(2026, 6, 1);
    SituacaoProduto situacao(Produto p) => p.situacao(agora);

    expect(
      situacao(_produto(validade: DateTime(2026, 5))),
      SituacaoProduto.vencido,
    );
    expect(
      situacao(_produto(quantidade: 0, validade: DateTime(2026, 5))),
      SituacaoProduto.semEstoque,
    );
    expect(
      situacao(_produto(validade: DateTime(2026, 6, 10))),
      SituacaoProduto.vencendo,
    );
    expect(situacao(_produto(minimo: 10)), SituacaoProduto.baixo);
    expect(situacao(_produto(minimo: 9)), SituacaoProduto.normal);
  });

  test('calcularVariacao signs the change and never goes below zero', () {
    int variacao(TipoMovimentacao tipo, int informado) =>
        Movimentacao.calcularVariacao(
          tipo: tipo,
          atual: 5,
          informado: informado,
        );

    expect(variacao(TipoMovimentacao.entrada, 3), 3);
    expect(variacao(TipoMovimentacao.saida, 5), -5);
    expect(variacao(TipoMovimentacao.ajuste, 2), -3);
    expect(
      () => variacao(TipoMovimentacao.saida, 6),
      throwsA(isA<EstoqueInsuficienteException>()),
    );
  });
}
