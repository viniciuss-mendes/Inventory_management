import 'dart:math';

import '../models/app_user.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../models/user_role.dart';

const marina = AppUser(
  id: 'demo-marina',
  name: 'Marina Costa',
  email: 'marina@example.com',
  role: UserRole.admin,
);

const rafael = AppUser(
  id: 'demo-rafael',
  name: 'Rafael Nunes',
  email: 'rafael@example.com',
  role: UserRole.employee,
);

const julia = AppUser(
  id: 'demo-julia',
  name: 'Júlia Prado',
  email: 'julia@example.com',
  role: UserRole.pending,
);

const _diego = AppUser(
  id: 'demo-diego',
  name: 'Diego Alves',
  email: 'diego@example.com',
  role: UserRole.employee,
);

const equipeDemo = [marina, rafael, julia, _diego];

/// Fictional stock of a small grocery store, with about four months of history
/// that ends at [agora]. Every entry explains the quantity it leaves.
({List<Produto> produtos, List<Movimentacao> historico}) gerarDadosDemo(
  DateTime agora,
) {
  // A fixed seed: every visit tells the same story.
  final sorteio = Random(7);
  final produtos = <Produto>[];
  final historico = <Movimentacao>[];

  DateTime dia(int deslocamento) =>
      DateTime(agora.year, agora.month, agora.day + deslocamento);

  for (final (i, r) in _roteiro.indexed) {
    final produto = Produto(
      id: 'demo-$i',
      nome: r.nome,
      setor: r.setor,
      // 200 to 299 is the range reserved for codes used inside a store.
      codigo: '20000000${1000 + (r.mesmoCodigoDe ?? i)}',
      quantidade: r.quantidade,
      minimo: r.minimo,
      custo: r.custo,
      lote: r.vence == null ? null : 300 + i,
      fabricacao: r.vence == null ? null : dia(r.vence! - 180),
      validade: r.vence == null ? null : dia(r.vence!),
    );
    produtos.add(produto);

    // Written backwards, from today's quantity to the day it was registered.
    var saldo = r.quantidade;
    void registrar(
      int diasAtras,
      TipoMovimentacao tipo,
      int variacao,
      String motivo,
      AppUser autor,
    ) {
      final data = dia(-diasAtras).add(
        Duration(hours: 8 + sorteio.nextInt(10), minutes: sorteio.nextInt(60)),
      );
      if (data.isAfter(agora)) return;
      historico.add(
        Movimentacao(
          id: 'demo-m${historico.length}',
          produtoId: produto.id!,
          produtoNome: produto.nome,
          tipo: tipo,
          quantidade: variacao,
          saldo: saldo,
          motivo: motivo,
          usuarioNome: autor.name,
          data: data,
        ),
      );
      saldo -= variacao;
    }

    final reposicao = max(12, (r.saidaPorDia * 21).round());
    for (var d = r.paradoHa; d < r.diasDeCadastro; d++) {
      final autor = sorteio.nextBool() ? rafael : _diego;
      if (saldo >= r.teto) {
        registrar(d, TipoMovimentacao.entrada, reposicao, 'Compra', marina);
        continue;
      }
      // People buy more on some days than on others, and nothing on a few.
      final saida = (r.saidaPorDia * 2 * sorteio.nextDouble()).round();
      if (saida == 0) continue;
      final acaso = sorteio.nextInt(40);
      registrar(
        d,
        TipoMovimentacao.saida,
        -saida,
        acaso == 0
            ? 'Perda ou avaria'
            : acaso < 4
                ? 'Uso interno'
                : 'Venda',
        autor,
      );
    }
    registrar(
      r.diasDeCadastro,
      TipoMovimentacao.ajuste,
      saldo,
      Movimentacao.motivoInicial,
      marina,
    );
  }

  historico.sort((a, b) => b.data.compareTo(a.data));
  return (produtos: produtos, historico: historico);
}

class _Roteiro {
  const _Roteiro(
    this.nome,
    this.setor,
    this.custo, {
    required this.quantidade,
    this.saidaPorDia = 0,
    this.minimo = 0,
    this.vence,
    this.paradoHa = 0,
    this.diasDeCadastro = 120,
    this.mesmoCodigoDe,
  });

  final String nome;
  final String setor;
  final double custo;

  /// Quantity in stock today.
  final int quantidade;
  final double saidaPorDia;
  final int minimo;

  /// Days until it expires.
  final int? vence;

  /// Days since the last change.
  final int paradoHa;
  final int diasDeCadastro;

  /// Position of the product that this one is another batch of.
  final int? mesmoCodigoDe;

  /// Walking back in time, the quantity that reveals a purchase.
  int get teto =>
      max(quantidade + 1, minimo + max(14, (saidaPorDia * 24).round()));
}

const _roteiro = [
  _Roteiro(
    'Arroz branco 5 kg',
    'Mercearia',
    19.9,
    quantidade: 86,
    saidaPorDia: 5,
    minimo: 20,
  ),
  _Roteiro(
    'Feijão carioca 1 kg',
    'Mercearia',
    6.4,
    quantidade: 18,
    saidaPorDia: 6,
    minimo: 25,
  ),
  _Roteiro(
    'Café torrado 500 g',
    'Mercearia',
    17.5,
    quantidade: 22,
    saidaPorDia: 5,
    minimo: 15,
    vence: 140,
  ),
  _Roteiro(
    'Açúcar cristal 1 kg',
    'Mercearia',
    3.9,
    quantidade: 74,
    saidaPorDia: 3,
    minimo: 20,
  ),
  _Roteiro(
    'Óleo de soja 900 ml',
    'Mercearia',
    6.8,
    quantidade: 61,
    saidaPorDia: 4,
    minimo: 20,
    vence: 210,
  ),
  _Roteiro(
    'Macarrão espaguete 500 g',
    'Mercearia',
    3.2,
    quantidade: 95,
    saidaPorDia: 4,
    minimo: 24,
  ),
  _Roteiro(
    'Azeite extravirgem 500 ml',
    'Mercearia',
    29.9,
    quantidade: 34,
    saidaPorDia: 1,
    minimo: 6,
  ),
  _Roteiro(
    'Leite integral 1 L',
    'Laticínios',
    4.6,
    quantidade: 48,
    saidaPorDia: 4,
    minimo: 30,
    vence: 9,
  ),
  _Roteiro(
    'Leite integral 1 L',
    'Laticínios',
    4.8,
    quantidade: 60,
    saidaPorDia: 3,
    minimo: 30,
    vence: 41,
    diasDeCadastro: 20,
    mesmoCodigoDe: 7,
  ),
  _Roteiro(
    'Iogurte natural 170 g',
    'Laticínios',
    2.7,
    quantidade: 14,
    saidaPorDia: 2,
    minimo: 10,
    vence: -3,
    paradoHa: 4,
  ),
  _Roteiro(
    'Queijo minas 500 g',
    'Laticínios',
    21.5,
    quantidade: 26,
    saidaPorDia: 1.2,
    minimo: 6,
    vence: 12,
  ),
  _Roteiro(
    'Manteiga com sal 200 g',
    'Laticínios',
    9.8,
    quantidade: 31,
    saidaPorDia: 2,
    minimo: 10,
    vence: 64,
  ),
  _Roteiro(
    'Água mineral 1,5 L',
    'Bebidas',
    1.9,
    quantidade: 120,
    saidaPorDia: 8,
    minimo: 40,
  ),
  _Roteiro(
    'Suco de uva integral 1 L',
    'Bebidas',
    12.4,
    quantidade: 9,
    saidaPorDia: 2,
    minimo: 8,
    vence: 95,
  ),
  _Roteiro(
    'Refrigerante cola 2 L',
    'Bebidas',
    6.9,
    quantidade: 0,
    saidaPorDia: 4,
    minimo: 24,
    paradoHa: 2,
  ),
  _Roteiro(
    'Detergente neutro 500 ml',
    'Limpeza',
    2.1,
    quantidade: 88,
    saidaPorDia: 3,
    minimo: 20,
  ),
  _Roteiro(
    'Sabão em pó 1,6 kg',
    'Limpeza',
    16.9,
    quantidade: 41,
    saidaPorDia: 2,
    minimo: 12,
  ),
  _Roteiro(
    'Água sanitária 2 L',
    'Limpeza',
    5.3,
    quantidade: 37,
    saidaPorDia: 2,
    minimo: 10,
    vence: 120,
  ),
  _Roteiro(
    'Papel higiênico 12 rolos',
    'Higiene',
    15.8,
    quantidade: 27,
    saidaPorDia: 3,
    minimo: 15,
  ),
  _Roteiro(
    'Creme dental 90 g',
    'Higiene',
    4.2,
    quantidade: 66,
    saidaPorDia: 2,
    minimo: 15,
  ),
  _Roteiro(
    'Shampoo 325 ml',
    'Higiene',
    11.9,
    quantidade: 29,
    saidaPorDia: 1,
    minimo: 8,
  ),
  _Roteiro(
    'Panetone 400 g',
    'Sazonais',
    14.5,
    quantidade: 52,
    vence: 38,
    diasDeCadastro: 70,
  ),
  _Roteiro(
    'Churrasqueira portátil',
    'Sazonais',
    89,
    quantidade: 7,
    diasDeCadastro: 110,
  ),
];
