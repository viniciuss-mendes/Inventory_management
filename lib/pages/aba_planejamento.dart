import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../models/planejamento.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/csv.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/grafico_semanal.dart';
import '../widgets/indicador.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';

/// What to buy, when things run out, and where money is standing still.
///
/// Built only when opened: it reads much more history than the other tabs.
class AbaPlanejamento extends StatefulWidget {
  const AbaPlanejamento({
    super.key,
    required this.produtos,
    required this.aoAbrir,
    this.aoVoltar,
  });

  final List<Produto> produtos;
  final ValueChanged<Produto> aoAbrir;

  /// Set when there is no navigation item to leave this screen with.
  final VoidCallback? aoVoltar;

  @override
  State<AbaPlanejamento> createState() => _AbaPlanejamentoState();
}

class _AbaPlanejamentoState extends State<AbaPlanejamento> {
  /// Most history entries to read, which limits the cost of opening this.
  static const _limite = 2000;

  /// Rows shown before asking for more.
  static const _linhas = 8;

  late final Stream<List<Movimentacao>> _movimentacoes;
  int _dias = 30;
  bool _todos = false;

  @override
  void initState() {
    super.initState();
    _movimentacoes =
        Services.read(context).products.watchMovements(limit: _limite);
  }

  Future<void> _exportar(Planejamento planejamento) async {
    try {
      await Services.read(context).compartilhar(
        'lista-de-compras.csv',
        gerarCsvDeCompra(planejamento, _dias),
      );
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível exportar.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: widget.aoVoltar == null
            ? null
            : BackButton(onPressed: widget.aoVoltar),
        title: const Text('Planejamento'),
      ),
      body: ConteudoDeStream<List<Movimentacao>>(
        stream: _movimentacoes,
        builder: (context, movimentacoes) {
          final planejamento = Planejamento.calcular(
            produtos: widget.produtos,
            movimentacoes: movimentacoes,
            agora: DateTime.now(),
          );
          if (planejamento.itens.every((i) => i.consumo == 0)) {
            return const EstadoVazio(
              icone: Icons.insights,
              titulo: 'Ainda não há saídas para analisar',
              mensagem: 'Registre as saídas do estoque. A previsão de falta e '
                  'a sugestão de compra aparecem aqui.',
            );
          }
          return _conteudo(planejamento);
        },
      ),
    );
  }

  Widget _conteudo(Planejamento p) {
    final parados = p.parados;
    return ListaCentralizada(
      larguraMaxima: 960,
      children: [
        Text(
          'Com base em ${formatarDias(p.diasDeHistorico)} de histórico.',
          style: const TextStyle(color: AppColors.textoSuave),
        ),
        const SizedBox(height: 12),
        _indicadores(p),
        ..._compras(p),
        const TituloDeSecao('Entradas e saídas por semana'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GraficoSemanal(semanas: p.semanas),
          ),
        ),
        if (p.riscos.isNotEmpty) ...[
          const TituloDeSecao('Deve vencer antes de sair'),
          const Text(
            'No ritmo atual, estas unidades passam da validade no estoque.',
            style: TextStyle(color: AppColors.textoSuave),
          ),
          const SizedBox(height: 10),
          Card(
            child: Column(
              children: [
                for (final r in p.riscos)
                  _Linha(
                    titulo: r.produto.nome,
                    detalhe: [
                      if (r.produto.lote != null) 'Lote ${r.produto.lote}',
                      'Val. ${formatarData(r.produto.validade!)}',
                    ].join(' · '),
                    valor: '${formatarNumero(r.unidades)} un.',
                    subvalor: formatarMoeda(r.valor),
                    aoTocar: () => widget.aoAbrir(r.produto),
                  ),
              ],
            ),
          ),
        ],
        if (parados.isNotEmpty) ...[
          const TituloDeSecao('Sem saída no período'),
          Card(
            child: Column(
              children: [
                for (final i in parados.take(_linhas))
                  _Linha(
                    titulo: i.nome,
                    detalhe: i.principal.setor,
                    valor: '${formatarNumero(i.disponivel)} un.',
                    subvalor: formatarMoeda(i.valorDisponivel),
                    aoTocar: () => widget.aoAbrir(i.principal),
                  ),
              ],
            ),
          ),
        ],
        if (p.valorConsumido > 0) ...[
          const TituloDeSecao('Curva ABC'),
          const Text(
            'Os itens A somam cerca de 80% do valor que sai do estoque: são os '
            'que não podem faltar.',
            style: TextStyle(color: AppColors.textoSuave),
          ),
          const SizedBox(height: 10),
          _CurvaAbc(p),
        ],
      ],
    );
  }

  Widget _indicadores(Planejamento p) {
    final acabando =
        p.itens.where((i) => i.consumo > 0 && i.diasRestantes! <= 7).length;
    final valorParado =
        p.parados.fold(0.0, (soma, i) => soma + i.valorDisponivel);
    final giro = p.giro;
    return GradeDeIndicadores([
      Indicador(
        icone: Icons.hourglass_bottom,
        cor: acabando > 0 ? AppColors.alerta : null,
        rotulo: 'Acabam em 7 dias',
        valor: formatarNumero(acabando),
        detalhe: 'contando os em falta',
      ),
      Indicador(
        icone: Icons.autorenew,
        rotulo: 'Giro do estoque',
        valor: giro == null ? '–' : '${formatarDecimal(giro)}×',
        detalhe: 'no período',
      ),
      Indicador(
        icone: Icons.pause_circle_outline,
        rotulo: 'Dinheiro parado',
        valor: formatarMoeda(valorParado),
        detalhe: 'em itens sem saída',
      ),
      Indicador(
        icone: Icons.heart_broken_outlined,
        rotulo: 'Perdas',
        valor: formatarMoeda(p.perdas),
        detalhe: 'avarias e vencidos',
      ),
    ]);
  }

  List<Widget> _compras(Planejamento p) {
    final comprar = p.paraComprar(_dias);
    return [
      TituloDeSecao(
        'Lista de compras',
        acao: comprar.isEmpty ? null : 'Exportar lista',
        aoTocar: () => _exportar(p),
      ),
      Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('Comprar para'),
          for (final dias in const [15, 30, 60])
            ChoiceChip(
              label: Text('$dias dias'),
              selected: dias == _dias,
              onSelected: (_) => setState(() => _dias = dias),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (comprar.isEmpty)
        Text(
          'O estoque atual dura $_dias dias e ainda cobre o mínimo.',
          style: const TextStyle(color: AppColors.textoSuave),
        )
      else ...[
        Text(
          '${_contar(comprar.length)}, cerca de '
          '${formatarMoeda(p.custoDaCompra(_dias))}',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              for (final i in _todos ? comprar : comprar.take(_linhas))
                _itemDeCompra(i),
              if (!_todos && comprar.length > _linhas)
                TextButton(
                  onPressed: () => setState(() => _todos = true),
                  child: Text('Ver os ${comprar.length} itens'),
                ),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _itemDeCompra(ItemPlanejado item) {
    final quantidade = item.sugestaoDeCompra(_dias);
    final diario = item.consumoDiario;
    final dias = item.diasRestantes;
    return _Linha(
      titulo: item.nome,
      detalhe: [
        'Tem ${formatarNumero(item.disponivel)}',
        if (diario != null) 'saem ${formatarDecimal(diario)} por dia',
      ].join(' · '),
      aviso: switch (dias) {
        null => null,
        0 => item.disponivel == 0 ? 'Em falta' : 'Acaba hoje',
        _ => 'Acaba em ${formatarDias(dias)}',
      },
      corDoAviso: switch (dias) {
        0 => AppColors.critico,
        != null && <= 7 => AppColors.alerta,
        _ => AppColors.textoSuave,
      },
      valor: '+${formatarNumero(quantidade)} un.',
      subvalor: item.custo > 0 ? formatarMoeda(quantidade * item.custo) : null,
      aoTocar: () => widget.aoAbrir(item.principal),
    );
  }
}

String _contar(int itens) => itens == 1 ? '1 item' : '$itens itens';

/// A row with a name on the left and an amount on the right.
class _Linha extends StatelessWidget {
  const _Linha({
    required this.titulo,
    required this.detalhe,
    required this.valor,
    required this.aoTocar,
    this.subvalor,
    this.aviso,
    this.corDoAviso,
  });

  final String titulo;
  final String detalhe;
  final String valor;
  final String? subvalor;
  final String? aviso;
  final Color? corDoAviso;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    const suave = TextStyle(fontSize: 13, color: AppColors.textoSuave);
    return InkWell(
      onTap: aoTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Text(detalhe, style: suave),
                  if (aviso case final aviso?)
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: corDoAviso),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            aviso,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  valor,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (subvalor case final subvalor?) Text(subvalor, style: suave),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CurvaAbc extends StatelessWidget {
  const _CurvaAbc(this.planejamento);

  final Planejamento planejamento;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (final classe in ClasseAbc.values)
              if (planejamento.itens.where((i) => i.classe == classe).toList()
                  case final itens when itens.isNotEmpty)
                _classe(classe, itens),
          ],
        ),
      ),
    );
  }

  Widget _classe(ClasseAbc classe, List<ItemPlanejado> itens) {
    final parte = itens.fold(0.0, (s, i) => s + i.valorConsumido) /
        planejamento.valorConsumido;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Text(
            '${classe.name.toUpperCase()}: ${_contar(itens.length)}, '
            '${(parte * 100).round()}% do valor',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: parte,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: AppColors.serieEntrada,
              backgroundColor: AppColors.superficieAlta,
            ),
          ),
          Text(
            itens.map((i) => i.nome).join(', '),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, color: AppColors.textoSuave),
          ),
        ],
      ),
    );
  }
}
