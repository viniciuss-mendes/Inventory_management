import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/planejamento.dart';
import 'package:inventory_management/models/produto.dart';

void main() {
  final agora = DateTime(2026, 6, 30, 12);
  DateTime ha(int dias) => DateTime(2026, 6, 30 - dias, 12);

  Produto produto(
    String id, {
    int quantidade = 0,
    int minimo = 0,
    double custo = 1,
    String codigo = '',
    DateTime? validade,
  }) =>
      Produto(
        id: id,
        nome: id,
        setor: 's',
        quantidade: quantidade,
        minimo: minimo,
        custo: custo,
        codigo: codigo,
        validade: validade,
      );

  Movimentacao mov(
    String id,
    int diasAtras,
    int variacao, {
    TipoMovimentacao? tipo,
    String motivo = 'Venda',
  }) =>
      Movimentacao(
        produtoId: id,
        produtoNome: id,
        tipo: tipo ??
            (variacao < 0 ? TipoMovimentacao.saida : TipoMovimentacao.entrada),
        quantidade: variacao,
        saldo: 0,
        motivo: motivo,
        usuarioNome: 'Ana',
        data: ha(diasAtras),
      );

  Movimentacao cadastro(String id, int diasAtras, int quantidade) => mov(
        id,
        diasAtras,
        quantidade,
        tipo: TipoMovimentacao.ajuste,
        motivo: Movimentacao.motivoInicial,
      );

  Planejamento calcular(List<Produto> produtos, List<Movimentacao> historico) =>
      Planejamento.calcular(
        produtos: produtos,
        movimentacoes: [...historico]..sort((a, b) => b.data.compareTo(a.data)),
        agora: agora,
      );

  group('forecast', () {
    test('divides what is left by the daily consumption', () {
      final item = calcular(
        [produto('a', quantidade: 25)],
        [cadastro('a', 30, 85), mov('a', 20, -30), mov('a', 10, -30)],
      ).itens.single;

      expect(item.consumo, 60);
      expect(item.consumoDiario, closeTo(2, 0.001));
      expect(item.diasRestantes, 12);
    });

    test('days without stock do not lower the consumption', () {
      // Sold 40 in 10 days, then spent 20 days with nothing to sell.
      final item = calcular(
        [produto('a')],
        [cadastro('a', 30, 40), mov('a', 20, -40)],
      ).itens.single;

      expect(item.consumoDiario, closeTo(4, 0.001));
      expect(item.diasRestantes, 0);
      expect(item.sugestaoDeCompra(30), 120);
    });

    test('losses, counts and purchases are not consumption', () {
      final p = calcular(
        [produto('a', quantidade: 10, custo: 2)],
        [
          cadastro('a', 30, 20),
          mov('a', 12, -4, motivo: 'Perda ou avaria'),
          mov('a', 11, -3, motivo: 'Vencimento'),
          mov('a', 10, -8, tipo: TipoMovimentacao.ajuste),
          mov('a', 9, 5, motivo: 'Compra'),
        ],
      );

      expect(p.itens.single.consumo, 0);
      expect(p.itens.single.diasRestantes, isNull);
      expect(p.perdas, 14);
    });

    test('one busy first day does not become a forecast', () {
      final item = calcular(
        [produto('a', quantidade: 86)],
        [cadastro('a', 1, 100), mov('a', 0, -14)],
      ).itens.single;

      expect(item.consumoDiario, closeTo(2, 0.001));
    });

    test('only the last 90 days count', () {
      final p = calcular(
        [produto('a', quantidade: 10)],
        [cadastro('a', 200, 1000), mov('a', 120, -900), mov('a', 45, -90)],
      );

      expect(p.diasDeHistorico, 90);
      expect(p.itens.single.consumo, 90);
      expect(p.itens.single.consumoDiario, closeTo(1, 0.001));
    });

    test('a history cut short is not taken for days without consumption', () {
      // The list was limited and starts at an exit made 10 days ago.
      final p = calcular(
        [produto('a', quantidade: 10)],
        [mov('a', 10, -10), mov('a', 5, -10)],
      );

      expect(p.diasDeHistorico, 10);
      expect(p.itens.single.consumoDiario, closeTo(2, 0.001));
    });

    test('expired units are not available', () {
      final item = calcular(
        [produto('a', quantidade: 50, minimo: 5, validade: ha(1))],
        [cadastro('a', 30, 80), mov('a', 15, -30)],
      ).itens.single;

      expect(item.disponivel, 0);
      expect(item.sugestaoDeCompra(30), 35);
    });

    test('works without any history', () {
      final p = calcular([produto('a', quantidade: 3, minimo: 5)], []);

      expect(p.giro, isNull);
      expect(p.semanas, hasLength(1));
      expect(p.itens.single.diasRestantes, isNull);
      expect(p.itens.single.sugestaoDeCompra(30), 2);
      expect(calcular([], []).itens, isEmpty);
    });
  });

  test('batches with the same barcode are planned as one product', () {
    final p = calcular(
      [
        produto('novo', quantidade: 40, codigo: '789', validade: ha(-80)),
        produto('velho', quantidade: 20, codigo: '789', validade: ha(-60)),
        produto('outro', quantidade: 1),
      ],
      [
        cadastro('velho', 60, 80),
        mov('velho', 30, -60),
        cadastro('novo', 30, 40),
      ],
    );

    final item = p.itens.firstWhere((i) => i.lotes.length == 2);
    expect(p.itens, hasLength(2));
    expect(item.principal.id, 'velho');
    expect(item.disponivel, 60);
    expect(item.consumoDiario, closeTo(1, 0.001));
    expect(item.diasRestantes, 60);
  });

  test('the history of deleted products is left out of the plan', () {
    final p = calcular(
      [produto('a', quantidade: 5)],
      [cadastro('apagado', 30, 50), mov('apagado', 10, -50)],
    );

    expect(p.itens.single.consumo, 0);
    expect(p.valorConsumido, 0);
  });

  test('the shopping list puts what runs out first on top', () {
    final p = calcular(
      [
        produto('folgado', quantidade: 500),
        produto('logo', quantidade: 10, custo: 3),
        produto('falta', custo: 2),
        produto('minimo', quantidade: 1, minimo: 4),
      ],
      [
        for (final id in ['folgado', 'logo', 'falta']) ...[
          cadastro(id, 30, 30),
          mov(id, 0, -30),
        ],
      ],
    );

    expect(p.paraComprar(30).map((i) => i.nome), ['falta', 'logo', 'minimo']);
    // 30 units of 2, 20 of 3 and 3 of 1.
    expect(p.custoDaCompra(30), 123);
  });

  group('expiry risk', () {
    test('counts what will be left on the last day', () {
      final p = calcular(
        [produto('a', quantidade: 50, custo: 2, validade: ha(-10))],
        [cadastro('a', 30, 80), mov('a', 0, -30)],
      );

      expect(p.riscos.single.unidades, 40);
      expect(p.riscos.single.valor, 80);
    });

    test('uses the batch that expires first before the next one', () {
      final p = calcular(
        [
          produto('1', quantidade: 10, codigo: 'x', validade: ha(-10)),
          produto('2', quantidade: 30, codigo: 'x', validade: ha(-20)),
        ],
        [cadastro('1', 30, 40), cadastro('2', 30, 30), mov('1', 0, -30)],
      );

      // One unit a day: ten from the first batch, then ten from the second.
      expect(p.riscos.single.produto.id, '2');
      expect(p.riscos.single.unidades, 20);
    });

    test('ignores dates that are too far to tell, and what has expired', () {
      final p = calcular(
        [
          produto('longe', quantidade: 10, validade: ha(-200)),
          produto('vencido', quantidade: 10, validade: ha(2)),
        ],
        [cadastro('longe', 30, 10)],
      );

      expect(p.riscos, isEmpty);
    });
  });

  test('the ABC classes follow the value that leaves the stock', () {
    final valores = {'a': 80, 'b': 15, 'c': 5};
    final p = calcular(
      [for (final id in valores.keys) produto(id), produto('parado')],
      [
        for (final MapEntry(key: id, value: v) in valores.entries) ...[
          cadastro(id, 30, v),
          mov(id, 5, -v),
        ],
      ],
    );

    ClasseAbc? classe(String id) =>
        p.itens.firstWhere((i) => i.nome == id).classe;
    expect(classe('a'), ClasseAbc.a);
    expect(classe('b'), ClasseAbc.b);
    expect(classe('c'), ClasseAbc.c);
    expect(classe('parado'), isNull);
  });

  test('turnover compares what was used with the average stock', () {
    // 20 units for 15 days, then 10 for 15 days: 15 on average.
    final p = calcular(
      [produto('a', quantidade: 10, custo: 7)],
      [cadastro('a', 30, 20), mov('a', 15, -10)],
    );

    expect(p.giro, closeTo(10 / 15, 0.001));
  });

  test('idle items had stock for a month and nobody took any', () {
    final p = calcular(
      [
        produto('parado', quantidade: 2, custo: 10),
        produto('recente', quantidade: 2),
        produto('usado', quantidade: 2),
      ],
      [
        cadastro('parado', 60, 2),
        cadastro('recente', 5, 2),
        cadastro('usado', 60, 3),
        mov('usado', 50, -1),
      ],
    );

    expect(p.parados.map((i) => i.nome), ['parado']);
  });

  test('weeks end today and leave counts out', () {
    final p = calcular(
      [produto('a', quantidade: 1)],
      [
        cadastro('a', 20, 10),
        mov('a', 8, 5, motivo: 'Compra'),
        mov('a', 6, -3),
        mov('a', 0, -2),
      ],
    );

    expect(p.semanas.map((s) => (s.entradas, s.saidas)), [
      (0, 0),
      (5, 0),
      (0, 5),
    ]);
    expect(p.semanas.last.inicio, DateTime(2026, 6, 24));
  });
}
