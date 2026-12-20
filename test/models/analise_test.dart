import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/analise.dart';
import 'package:inventory_management/models/movimentacao.dart';
import 'package:inventory_management/models/produto.dart';

void main() {
  // A Tuesday.
  final agora = DateTime(2026, 6, 30, 12);
  DateTime ha(int dias) => DateTime(2026, 6, 30 - dias, 12);

  Produto produto(
    String id, {
    int quantidade = 1,
    double custo = 1,
    String setor = 'Despensa',
    DateTime? validade,
  }) =>
      Produto(
        id: id,
        nome: id,
        setor: setor,
        quantidade: quantidade,
        custo: custo,
        validade: validade,
      );

  Movimentacao mov(
    int diasAtras,
    int variacao, {
    String id = 'a',
    String motivo = 'Consumo',
    String quem = 'Ana',
    double custo = 2,
  }) =>
      Movimentacao(
        produtoId: id,
        produtoNome: id,
        tipo: variacao < 0 ? TipoMovimentacao.saida : TipoMovimentacao.entrada,
        quantidade: variacao,
        saldo: 0,
        motivo: motivo,
        usuarioNome: quem,
        data: ha(diasAtras),
        custo: custo,
      );

  Analise calcular({
    List<Produto> produtos = const [],
    List<Movimentacao> historico = const [],
    int dias = 7,
  }) =>
      Analise.calcular(
        produtos: produtos,
        movimentacoes: [...historico]..sort((a, b) => b.data.compareTo(a.data)),
        agora: agora,
        dias: dias,
      );

  test('separates what was bought, used and lost', () {
    final a = calcular(
      historico: [
        mov(3, 10),
        mov(2, -4),
        mov(1, -1, motivo: 'Estragou'),
      ],
    );

    expect((a.comprado, a.consumido, a.perdido), (20, 8, 2));
    expect(a.desperdicio, closeTo(0.2, 0.001));
    expect(a.vazia, isFalse);
    expect(calcular().vazia, isTrue);
    expect(calcular().desperdicio, isNull);
  });

  test('the parts of every period cover it without gaps', () {
    for (final dias in [7, 30, 90]) {
      final trechos = calcular(dias: dias).trechos;
      expect(trechos.first.inicio, DateTime(2026, 6, 30 - dias + 1));
      expect(trechos.last.fim, DateTime(2026, 6, 30));
      for (var i = 1; i < trechos.length; i++) {
        final anterior = trechos[i - 1].fim;
        expect(
          trechos[i].inicio,
          DateTime(anterior.year, anterior.month, anterior.day + 1),
        );
      }
    }
  });

  test('puts each change in the part it belongs to', () {
    final a = calcular(historico: [mov(6, 1), mov(0, 5), mov(7, 100)]);

    expect(a.trechos.map((t) => t.comprado), [2, 0, 0, 0, 0, 0, 10]);
  });

  test('compares with the period before only when it is complete', () {
    final completo = calcular(historico: [mov(20, 1), mov(8, -10), mov(1, -5)]);
    expect(completo.consumidoAntes, 20);
    expect(Analise.variacao(completo.consumido, completo.consumidoAntes), -0.5);

    final incompleto = calcular(historico: [mov(8, -10), mov(1, -5)]);
    expect(incompleto.consumidoAntes, isNull);
    expect(Analise.variacao(10, incompleto.consumidoAntes), isNull);
    expect(Analise.variacao(10, 0), isNull);
  });

  test('ranks items, people and days of the week', () {
    final a = calcular(
      produtos: [produto('a'), produto('b'), produto('c')],
      historico: [
        mov(0, -2),
        mov(1, -5, id: 'b', quem: 'Bia'),
        mov(1, -1, quem: 'Bia'),
        mov(0, -9, id: 'apagado', quem: ''),
      ],
    );

    expect(a.maisUsados.map((u) => (u.produto.id, u.unidades)), [
      ('b', 5),
      ('a', 3),
    ]);
    expect(a.porPessoa.map((f) => (f.nome, f.valor)), [('Bia', 2), ('Ana', 1)]);
    expect(a.porDiaDaSemana, [6, 11, 0, 0, 0, 0, 0]);
  });

  test('small places are added together', () {
    final a = calcular(
      produtos: [
        for (var i = 1; i <= 8; i++)
          produto('p$i', setor: 'S$i', custo: i * 10),
        produto('sem custo', setor: 'Nada', custo: 0),
      ],
    );

    expect(a.porSetor, hasLength(6));
    expect(a.porSetor.first.nome, 'S8');
    expect(a.porSetor.last, (nome: 'Outros', valor: 60));
  });

  test('the calendar goes five weeks ahead and skips what is over', () {
    final a = calcular(
      produtos: [
        produto('hoje', validade: ha(0)),
        produto('limite', validade: ha(-34)),
        produto('longe', validade: ha(-35)),
        produto('vencido', validade: ha(1)),
        produto('acabou', quantidade: 0, validade: ha(-1)),
      ],
    );

    expect(a.validades, hasLength(35));
    expect(a.validades.first.produtos.single.id, 'hoje');
    expect(a.validades.last.produtos.single.id, 'limite');
    expect(a.validades.expand((d) => d.produtos), hasLength(2));
  });
}
