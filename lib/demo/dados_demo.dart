import 'dart:math';

import '../models/app_user.dart';
import '../models/espaco.dart';
import '../models/item_da_lista.dart';
import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../models/unidade.dart';

const marina = AppUser(
  id: 'demo-marina',
  name: 'Marina Costa',
  email: 'marina@example.com',
);

const rafael = AppUser(
  id: 'demo-rafael',
  name: 'Rafael Nunes',
  email: 'rafael@example.com',
);

/// Has an invitation waiting, and no space yet.
const julia = AppUser(
  id: 'demo-julia',
  name: 'Júlia Prado',
  email: 'julia@example.com',
);

const _diego = AppUser(
  id: 'demo-diego',
  name: 'Diego Alves',
  email: 'diego@example.com',
);

const _tiago = AppUser(
  id: 'demo-tiago',
  name: 'Tiago Costa',
  email: 'tiago@example.com',
);

const _bia = AppUser(
  id: 'demo-bia',
  name: 'Bia Costa',
  email: 'bia@example.com',
);

const pessoasDemo = [marina, rafael, julia, _diego, _tiago, _bia];

final mercadoDemo = Espaco(
  id: 'demo-mercado',
  nome: 'Mercado da Vila',
  tipo: TipoDeEspaco.negocio,
  membros: [
    marina.comoMembro(Papel.dono),
    _diego.comoMembro(Papel.participante),
    rafael.comoMembro(Papel.participante),
  ],
);

final casaDemo = Espaco(
  id: 'demo-casa',
  nome: 'Casa dos Costa',
  tipo: TipoDeEspaco.casa,
  membros: [
    marina.comoMembro(Papel.dono),
    _tiago.comoMembro(Papel.administrador),
    _bia.comoMembro(Papel.participante),
  ],
);

Convite conviteDemo(DateTime agora) => Convite(
      id: 'demo-convite',
      espacoId: mercadoDemo.id,
      espacoNome: mercadoDemo.nome,
      tipo: mercadoDemo.tipo,
      email: julia.email,
      papel: Papel.participante,
      autorNome: marina.name,
      expiraEm: agora.add(const Duration(days: 6)),
    );

const listaDaCasaDemo = [
  ItemDaLista(id: 'demo-l1', nome: 'Pão de forma', autorNome: 'Bia Costa'),
  ItemDaLista(
    id: 'demo-l2',
    nome: 'Ovos',
    quantidade: 12,
    produtoId: 'casa-4',
    comprado: true,
    autorNome: 'Tiago Costa',
  ),
  ItemDaLista(
    id: 'demo-l3',
    nome: 'Guardanapo de papel',
    quantidade: 2,
    autorNome: 'Marina Costa',
  ),
];

typedef DadosDemo = ({List<Produto> produtos, List<Movimentacao> historico});

/// Fictional stock of a small grocery store.
DadosDemo gerarMercadoDemo(DateTime agora) => _gerar(
      agora,
      _mercado,
      prefixo: 'demo',
      compra: marina,
      usam: const [rafael, _diego],
      consumo: 'Venda',
      outro: 'Uso interno',
      perda: 'Perda ou avaria',
      folga: 14,
    );

/// Fictional pantry of a family of three.
DadosDemo gerarCasaDemo(DateTime agora) => _gerar(
      agora,
      _casa,
      prefixo: 'casa',
      compra: _tiago,
      usam: const [marina, _tiago, _bia],
      consumo: 'Consumo',
      outro: 'Consumo',
      perda: 'Estragou',
      folga: 3,
    );

/// About four months of history that ends at [agora]. Every entry explains the
/// quantity it leaves.
DadosDemo _gerar(
  DateTime agora,
  List<_Roteiro> roteiro, {
  required String prefixo,
  required AppUser compra,
  required List<AppUser> usam,
  required String consumo,
  required String outro,
  required String perda,
  required int folga,
}) {
  // A fixed seed: every visit tells the same story.
  final sorteio = Random(7);
  final produtos = <Produto>[];
  final historico = <Movimentacao>[];

  DateTime dia(int deslocamento) =>
      DateTime(agora.year, agora.month, agora.day + deslocamento);

  for (final (i, r) in roteiro.indexed) {
    final produto = Produto(
      id: '$prefixo-$i',
      nome: r.nome,
      setor: r.setor,
      // 200 to 299 is the range reserved for codes used inside a store.
      codigo: '20000000${r.codigo ?? (folga == 14 ? 1000 : 2000) + i}',
      quantidade: r.quantidade,
      minimo: r.minimo,
      custo: r.custo,
      unidade: r.unidade,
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
          id: '$prefixo-m${historico.length}',
          produtoId: produto.id!,
          produtoNome: produto.nome,
          tipo: tipo,
          quantidade: variacao,
          saldo: saldo,
          motivo: motivo,
          usuarioNome: autor.name,
          data: data,
          custo: r.custo,
        ),
      );
      saldo -= variacao;
    }

    final reposicao = max(folga - 2, (r.saidaPorDia * 21).round());
    for (var d = r.paradoHa; d < r.diasDeCadastro; d++) {
      final autor = usam[sorteio.nextInt(usam.length)];
      if (saldo >= r.teto(folga)) {
        registrar(d, TipoMovimentacao.entrada, reposicao, 'Compra', compra);
        continue;
      }
      // People buy more on some days than on others, and nothing on a few.
      final saida = r.saidaPorDia < 1
          ? (sorteio.nextDouble() < r.saidaPorDia ? 1 : 0)
          : (r.saidaPorDia * 2 * sorteio.nextDouble()).round();
      if (saida == 0) continue;
      final acaso = sorteio.nextInt(40);
      registrar(
        d,
        TipoMovimentacao.saida,
        -saida,
        acaso == 0
            ? perda
            : acaso < 4
                ? outro
                : consumo,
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
    this.codigo,
    this.unidade = Unidade.un,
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

  /// Last digits of the barcode, when it is also on another item.
  final int? codigo;
  final Unidade unidade;

  /// Walking back in time, the quantity that reveals a purchase.
  int teto(int folga) =>
      max(quantidade + 1, minimo + max(folga, (saidaPorDia * 24).round()));
}

const _mercado = [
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
    codigo: 1007,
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

const _casa = [
  _Roteiro(
    'Arroz branco 5 kg',
    'Despensa',
    21.9,
    quantidade: 2,
    saidaPorDia: 0.12,
    minimo: 1,
    vence: 160,
    unidade: Unidade.pacote,
  ),
  _Roteiro(
    'Feijão carioca 1 kg',
    'Despensa',
    7.2,
    quantidade: 1,
    saidaPorDia: 0.2,
    minimo: 2,
    vence: 95,
    unidade: Unidade.pacote,
  ),
  _Roteiro(
    'Café torrado 500 g',
    'Despensa',
    18.9,
    quantidade: 1,
    saidaPorDia: 0.15,
    minimo: 1,
    vence: 120,
    codigo: 1002,
    unidade: Unidade.pacote,
  ),
  _Roteiro(
    'Leite integral 1 L',
    'Geladeira',
    5.2,
    quantidade: 3,
    saidaPorDia: 0.9,
    minimo: 4,
    vence: 5,
    codigo: 1007,
    unidade: Unidade.litro,
  ),
  _Roteiro(
    'Ovos',
    'Geladeira',
    0.9,
    quantidade: 4,
    saidaPorDia: 2,
    minimo: 6,
    vence: 11,
  ),
  _Roteiro(
    'Iogurte natural 170 g',
    'Geladeira',
    3.1,
    quantidade: 5,
    saidaPorDia: 1,
    minimo: 2,
    vence: 2,
  ),
  _Roteiro(
    'Queijo minas',
    'Geladeira',
    24.5,
    quantidade: 1,
    saidaPorDia: 0.1,
    vence: -1,
    paradoHa: 2,
  ),
  _Roteiro(
    'Banana',
    'Fruteira',
    0.8,
    quantidade: 6,
    saidaPorDia: 2,
    vence: 3,
  ),
  _Roteiro(
    'Maçã',
    'Fruteira',
    1.4,
    quantidade: 7,
    saidaPorDia: 1,
    vence: 12,
  ),
  _Roteiro(
    'Cebola',
    'Fruteira',
    0.7,
    quantidade: 5,
    saidaPorDia: 0.4,
    vence: 24,
  ),
  _Roteiro(
    'Azeite extravirgem 500 ml',
    'Despensa',
    32.9,
    quantidade: 1,
    saidaPorDia: 0.05,
    vence: 300,
  ),
  _Roteiro(
    'Macarrão espaguete 500 g',
    'Despensa',
    4.1,
    quantidade: 4,
    saidaPorDia: 0.2,
    minimo: 2,
    vence: 240,
    unidade: Unidade.pacote,
  ),
  _Roteiro(
    'Molho de tomate',
    'Despensa',
    3.6,
    quantidade: 0,
    saidaPorDia: 0.3,
    minimo: 2,
    paradoHa: 1,
  ),
  _Roteiro(
    'Leite integral 1 L',
    'Despensa',
    5.1,
    quantidade: 8,
    saidaPorDia: 0.1,
    minimo: 4,
    vence: 58,
    diasDeCadastro: 25,
    codigo: 1007,
    unidade: Unidade.litro,
  ),
  _Roteiro(
    'Batata-doce',
    'Fruteira',
    0.008,
    quantidade: 900,
    saidaPorDia: 60,
    minimo: 300,
    vence: 9,
    unidade: Unidade.g,
  ),
  _Roteiro(
    'Detergente neutro 500 ml',
    'Lavanderia',
    2.4,
    quantidade: 2,
    saidaPorDia: 0.12,
    minimo: 1,
  ),
  _Roteiro(
    'Sabão em pó 1,6 kg',
    'Lavanderia',
    17.9,
    quantidade: 1,
    saidaPorDia: 0.05,
    minimo: 1,
    unidade: Unidade.caixa,
  ),
  _Roteiro(
    'Papel higiênico',
    'Banheiro',
    1.7,
    quantidade: 5,
    saidaPorDia: 0.8,
    minimo: 6,
  ),
  _Roteiro(
    'Shampoo 325 ml',
    'Banheiro',
    13.9,
    quantidade: 2,
    saidaPorDia: 0.04,
    minimo: 1,
  ),
  _Roteiro(
    'Creme dental 90 g',
    'Banheiro',
    4.9,
    quantidade: 3,
    saidaPorDia: 0.07,
    minimo: 1,
  ),
  _Roteiro(
    'Caixa de remédios',
    'Banheiro',
    35,
    quantidade: 1,
    vence: 19,
    diasDeCadastro: 110,
  ),
  _Roteiro(
    'Ferramentas',
    'Garagem',
    80,
    quantidade: 1,
    diasDeCadastro: 118,
  ),
];
