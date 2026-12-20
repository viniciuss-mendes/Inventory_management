import 'package:material_ui/material_ui.dart';

import '../models/analise.dart';
import '../models/movimentacao.dart';
import '../models/planejamento.dart';
import '../models/produto.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/graficos.dart';
import '../widgets/layout.dart';

/// Where the money goes, what gets used, what is wasted and what expires.
class AbaAnalises extends StatefulWidget {
  const AbaAnalises({
    super.key,
    required this.sessao,
    required this.produtos,
    required this.aoAbrir,
  });

  final Sessao sessao;
  final List<Produto> produtos;
  final ValueChanged<Produto> aoAbrir;

  @override
  State<AbaAnalises> createState() => _AbaAnalisesState();
}

class _AbaAnalisesState extends State<AbaAnalises> {
  /// Most history entries to read, which limits the cost of opening this.
  static const _limite = 2000;

  late final Stream<List<Movimentacao>> _movimentacoes;
  int _dias = 30;
  DateTime? _diaEscolhido;

  @override
  void initState() {
    super.initState();
    _movimentacoes = widget.sessao.estoque.watchMovements(limit: _limite);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Análises')),
      body: ConteudoDeStream<List<Movimentacao>>(
        stream: _movimentacoes,
        builder: (context, movimentacoes) {
          final agora = DateTime.now();
          if (!movimentacoes.any((m) => m.ehConsumo || m.ehPerda)) {
            return const EstadoVazio(
              imagem: 'ferramenta',
              titulo: 'Ainda não há o que analisar',
              mensagem: 'Registre o que for usando. Gastos, desperdício e '
                  'hábitos aparecem aqui.',
            );
          }
          return _conteudo(
            Analise.calcular(
              produtos: widget.produtos,
              movimentacoes: movimentacoes,
              agora: agora,
              dias: _dias,
            ),
            Planejamento.calcular(
              produtos: widget.produtos,
              movimentacoes: movimentacoes,
              agora: agora,
            ),
          );
        },
      ),
    );
  }

  Widget _conteudo(Analise a, Planejamento p) {
    final consumo = widget.sessao.vocabulario.consumo;
    return ListaCentralizada(
      larguraMaxima: 1120,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final dias in const [7, 30, 90])
              ChoiceChip(
                label: Text('$dias dias'),
                selected: dias == _dias,
                onSelected: (_) => setState(() => _dias = dias),
              ),
          ],
        ),
        const SizedBox(height: 16),
        _Totais(analise: a, rotuloDoConsumo: consumo),
        const SizedBox(height: 16),
        _Cartao(
          titulo: 'Comprado e consumido',
          child: GraficoDeGastos(
            key: ValueKey(_dias),
            trechos: a.trechos,
            rotuloDoConsumo: consumo,
          ),
        ),
        DuasColunas(
          primeira: [
            _Cartao(
              titulo: 'O que vence nas próximas semanas',
              child: _calendario(a),
            ),
            if (a.maisUsados.isNotEmpty)
              _Cartao(
                titulo: 'Mais usados em $_dias dias',
                semMargem: true,
                child: Column(
                  children: [
                    for (final u in a.maisUsados.take(6))
                      _LinhaDeItem(
                        produto: u.produto,
                        valor: '${formatarNumero(u.unidades)} '
                            '${u.produto.unidade.sigla}',
                        aoTocar: () => widget.aoAbrir(u.produto),
                      ),
                  ],
                ),
              ),
            if (p.riscos.isNotEmpty) _riscos(p),
          ],
          segunda: [
            if (a.porSetor.isNotEmpty)
              _Cartao(
                titulo: 'Onde está o seu dinheiro',
                child: BarrasHorizontais(
                  fatias: a.porSetor,
                  formatar: formatarMoeda,
                ),
              ),
            _Cartao(
              titulo: 'Dias de maior movimento',
              child: GraficoDaSemana(a.porDiaDaSemana),
            ),
            if (a.porPessoa.length > 1)
              _Cartao(
                titulo: 'Quem mais registra',
                child: BarrasHorizontais(
                  fatias: a.porPessoa,
                  formatar: (v) =>
                      v == 1 ? '1 registro' : '${formatarNumero(v)} registros',
                ),
              ),
            if (p.parados.isNotEmpty) _parados(p),
            if (p.valorConsumido > 0) _abc(p),
          ],
        ),
      ],
    );
  }

  Widget _calendario(Analise a) {
    final comAlgo = a.validades.where((d) => d.produtos.isNotEmpty);
    if (comAlgo.isEmpty) {
      return Text(
        'Nada vence nas próximas cinco semanas.',
        style: context.textoSuave.copyWith(fontSize: 15),
      );
    }
    final escolhido = comAlgo.firstWhere(
      (d) => d.dia == _diaEscolhido,
      orElse: () => comAlgo.first,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CalendarioDeValidade(
          dias: a.validades,
          escolhido: escolhido.dia,
          aoEscolher: (d) => setState(() => _diaEscolhido = d),
        ),
        const SizedBox(height: 14),
        Text(
          'Em ${formatarDiaEMes(escolhido.dia)}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        for (final p in escolhido.produtos)
          _LinhaDeItem(
            margem: 0,
            produto: p,
            valor: '${formatarNumero(p.quantidade)} ${p.unidade.sigla}',
            aoTocar: () => widget.aoAbrir(p),
          ),
      ],
    );
  }

  Widget _riscos(Planejamento p) {
    final total = p.riscos.fold(0.0, (s, r) => s + r.valor);
    return _Cartao(
      titulo: 'Deve vencer antes de usar',
      detalhe: 'No ritmo atual, ${formatarMoeda(total)} passam da validade.',
      semMargem: true,
      child: Column(
        children: [
          for (final r in p.riscos.take(6))
            _LinhaDeItem(
              produto: r.produto,
              detalhe: 'Vence em ${formatarData(r.produto.validade!)}',
              valor: '${formatarNumero(r.unidades)} ${r.produto.unidade.sigla}',
              aoTocar: () => widget.aoAbrir(r.produto),
            ),
        ],
      ),
    );
  }

  Widget _parados(Planejamento p) {
    final total = p.parados.fold(0.0, (s, i) => s + i.valorDisponivel);
    return _Cartao(
      titulo: 'Parados há mais de um mês',
      detalhe: 'Ninguém usou estes itens: ${formatarMoeda(total)} guardados.',
      semMargem: true,
      child: Column(
        children: [
          for (final i in p.parados.take(6))
            _LinhaDeItem(
              produto: i.principal,
              valor: formatarMoeda(i.valorDisponivel),
              aoTocar: () => widget.aoAbrir(i.principal),
            ),
        ],
      ),
    );
  }

  Widget _abc(Planejamento p) {
    final giro = p.giro;
    return _Cartao(
      titulo: 'Curva ABC',
      detalhe: 'Os itens A somam cerca de 80% do valor usado: são os que não '
          'podem faltar.'
          '${giro == null ? '' : ' Giro de ${formatarDecimal(giro)} vezes em '
              '${formatarDias(p.diasDeHistorico)}.'}',
      child: BarrasHorizontais(
        formatar: (v) => '${(v * 100).round()}%',
        fatias: [
          for (final classe in ClasseAbc.values)
            if (p.itens.where((i) => i.classe == classe).toList()
                case final itens when itens.isNotEmpty)
              (
                nome: '${classe.name.toUpperCase()}: '
                    '${itens.map((i) => i.nome).join(', ')}',
                valor: itens.fold(0.0, (s, i) => s + i.valorConsumido) /
                    p.valorConsumido,
              ),
        ],
      ),
    );
  }
}

/// The three totals of the period, with how they changed.
class _Totais extends StatelessWidget {
  const _Totais({required this.analise, required this.rotuloDoConsumo});

  final Analise analise;
  final String rotuloDoConsumo;

  @override
  Widget build(BuildContext context) {
    final a = analise;
    final desperdicio = a.desperdicio;
    final totais = [
      _Total('Comprado', a.comprado, a.compradoAntes),
      _Total(rotuloDoConsumo, a.consumido, a.consumidoAntes),
      _Total(
        'Desperdício',
        a.perdido,
        a.perdidoAntes,
        detalhe: desperdicio == null
            ? null
            : '${formatarDecimal(desperdicio * 100)}% do que saiu',
      ),
    ];
    return Vitrine(
      raio: 28,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
        child: LayoutBuilder(
          builder: (context, limites) => limites.maxWidth < 560
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 16,
                  children: totais,
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 20,
                  children: [for (final t in totais) Expanded(child: t)],
                ),
        ),
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total(this.rotulo, this.valor, this.antes, {this.detalhe});

  final String rotulo;
  final double valor;
  final double? antes;
  final String? detalhe;

  @override
  Widget build(BuildContext context) {
    final variacao = Analise.variacao(valor, antes);
    final mudanca = variacao == null
        ? null
        : variacao.abs() < 0.005
            ? 'igual ao período anterior'
            : '${formatarNumero((variacao.abs() * 100).round())}% '
                '${variacao > 0 ? 'a mais' : 'a menos'} que antes';
    const suave = TextStyle(fontSize: 14, color: Cores.sobreVitrineSuave);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            rotulo,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Cores.etiqueta,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              formatarMoeda(valor),
              style: const TextStyle(
                fontFamily: fonteDeTitulo,
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: Cores.sobreVitrine,
              ),
            ),
          ),
          if ([detalhe, mudanca].nonNulls.join(', ') case final texto
              when texto.isNotEmpty)
            Text(texto, style: suave),
        ],
      ),
    );
  }
}

class _Cartao extends StatelessWidget {
  const _Cartao({
    required this.titulo,
    required this.child,
    this.detalhe,
    this.semMargem = false,
  });

  final String titulo;
  final String? detalhe;
  final Widget child;

  /// Whether [child] reaches the sides, as rows that can be tapped do.
  final bool semMargem;

  @override
  Widget build(BuildContext context) {
    const lado = 20.0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Card(
        child: Padding(
          padding: EdgeInsets.only(top: lado, bottom: semMargem ? 10 : lado),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: lado),
                child: Semantics(
                  header: true,
                  child: Text(
                    titulo,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              if (detalhe case final detalhe?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(lado, 4, lado, 0),
                  child: Text(detalhe, style: context.textoSuave),
                ),
              SizedBox(height: semMargem ? 6 : 16),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: semMargem ? 0 : lado),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LinhaDeItem extends StatelessWidget {
  const _LinhaDeItem({
    required this.produto,
    required this.valor,
    required this.aoTocar,
    this.detalhe,
    this.margem = 20,
  });

  final Produto produto;
  final String? detalhe;
  final String valor;
  final VoidCallback aoTocar;
  final double margem;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: aoTocar,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: margem, vertical: 8),
        child: Row(
          children: [
            Foto.de(produto, tamanho: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produto.nome,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(detalhe ?? produto.setor, style: context.textoSuave),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(valor, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
