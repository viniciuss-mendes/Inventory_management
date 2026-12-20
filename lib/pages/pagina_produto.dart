import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../models/planejamento.dart';
import '../models/produto.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import 'folha_movimentacao.dart';
import 'pagina_formulario_produto.dart';

/// Details of a product, stock changes and its own history.
class PaginaProduto extends StatefulWidget {
  const PaginaProduto({
    super.key,
    required this.produtoId,
    required this.sessao,
    this.aoExcluir,
  });

  final String produtoId;
  final Sessao sessao;

  /// Called after the product is deleted, when these details are shown next to
  /// a list. Otherwise this is a screen of its own, and closes.
  final VoidCallback? aoExcluir;

  @override
  State<PaginaProduto> createState() => _PaginaProdutoState();
}

class _PaginaProdutoState extends State<PaginaProduto> {
  late final Stream<Produto?> _produto;
  late final Stream<List<Movimentacao>> _historico;

  @override
  void initState() {
    super.initState();
    final produtos = widget.sessao.estoque;
    _produto = produtos.watchById(widget.produtoId);
    _historico =
        produtos.watchMovements(produtoId: widget.produtoId, limit: 50);
  }

  Future<void> _excluir(Produto produto) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir ${produto.nome}?',
      mensagem: 'O item não pode ser recuperado. As movimentações continuam '
          'no histórico.',
      acao: 'Excluir',
    );
    if (!ok || !mounted) return;
    try {
      await widget.sessao.estoque.delete(produto.id!);
      if (!mounted) return;
      mostrarAviso(context, 'Item excluído');
      if (widget.aoExcluir case final aoExcluir?) {
        aoExcluir();
      } else {
        Navigator.pop(context);
      }
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível excluir.');
    }
  }

  void _editar(Produto produto) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaginaFormularioProduto(
          sessao: widget.sessao,
          produto: produto,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Produto?>(
      stream: _produto,
      builder: (context, snapshot) {
        final produto = snapshot.data;
        if (produto == null) {
          return Scaffold(
            appBar: AppBar(),
            body: snapshot.hasError
                ? const EstadoVazio.erro()
                : snapshot.connectionState == ConnectionState.waiting
                    ? const Center(child: CircularProgressIndicator())
                    : const EstadoVazio(
                        imagem: 'caixa',
                        titulo: 'Este item não existe mais',
                      ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            actions: [
              IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => _editar(produto),
              ),
              if (widget.sessao.papel.podeGerir)
                IconButton(
                  tooltip: 'Excluir',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _excluir(produto),
                ),
            ],
          ),
          body: StreamBuilder<List<Movimentacao>>(
            stream: _historico,
            builder: (context, historico) =>
                _conteudo(context, produto, historico),
          ),
        );
      },
    );
  }

  Widget _conteudo(
    BuildContext context,
    Produto p,
    AsyncSnapshot<List<Movimentacao>> historico,
  ) {
    final movimentacoes = historico.data ?? const <Movimentacao>[];
    final vocabulario = widget.sessao.vocabulario;
    void movimentar(TipoMovimentacao tipo) => mostrarFolhaDeMovimentacao(
          context,
          produto: p,
          sessao: widget.sessao,
          tipo: tipo,
        );

    return ListaCentralizada(
      topo: 0,
      children: [
        SizedBox(
          height: 230,
          child: CenaFlutuante([
            ItemFlutuante(
              p.imagem,
              Alignment.center,
              nome: p.nome,
              tamanho: 196,
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Text(
          p.nome,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 10),
        Center(child: ChipDeSituacao(p.situacao(DateTime.now()))),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(vocabulario.emEstoque, style: context.textoSuave),
                QuantidadeDoProduto(p, tamanho: 44),
                const SizedBox(height: 14),
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => movimentar(TipoMovimentacao.entrada),
                        icon: const Icon(Icons.south_west, size: 18),
                        label: Text(vocabulario.entrada),
                      ),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: p.semEstoque
                            ? null
                            : () => movimentar(TipoMovimentacao.saida),
                        icon: const Icon(Icons.north_east, size: 18),
                        label: Text(vocabulario.saida),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => movimentar(TipoMovimentacao.ajuste),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Corrigir a quantidade'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _Linha(vocabulario.setor, p.setor),
                if (p.codigo.isNotEmpty) _Linha('Código', p.codigo),
                if (p.lote != null) _Linha('Lote', '${p.lote}'),
                if (p.minimo > 0)
                  _Linha(
                    'Avisar quando chegar a',
                    '${formatarNumero(p.minimo)} ${p.unidade.sigla}',
                  ),
                if (p.custo > 0) ...[
                  _Linha('Custo unitário', formatarMoeda(p.custo)),
                  _Linha('Valor guardado', formatarMoeda(p.valorTotal)),
                ],
                if (p.fabricacao != null)
                  _Linha('Fabricação', formatarData(p.fabricacao!)),
                if (p.validade != null) _Linha('Validade', _validade(p)),
              ],
            ),
          ),
        ),
        if (_previsao(p, movimentacoes) case final previsao?) ...[
          const SizedBox(height: 12),
          previsao,
        ],
        const TituloDeSecao('Histórico do item'),
        if (movimentacoes.isEmpty)
          Text(
            historico.hasError
                ? 'Não foi possível carregar o histórico.'
                : 'Nenhuma movimentação registrada.',
            style: context.textoSuave,
          )
        else
          Card(
            child: Column(
              children: [
                for (final m in movimentacoes)
                  ItemDeMovimentacao(
                    movimentacao: m,
                    mostrarProduto: false,
                    mostrarDia: true,
                  ),
              ],
            ),
          ),
      ],
    );
  }

  /// How long this batch lasts, going by its own history. Null until something
  /// leaves the stock.
  Widget? _previsao(Produto p, List<Movimentacao> movimentacoes) {
    final agora = DateTime.now();
    final item = Planejamento.calcular(
      produtos: [p],
      movimentacoes: movimentacoes,
      agora: agora,
    ).itens.single;
    final diario = item.consumoDiario;
    final dias = item.diasRestantes;
    if (diario == null || dias == null) return null;
    final fim = DateTime(agora.year, agora.month, agora.day + dias);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            _Linha(
              'Uso médio',
              '${formatarDecimal(diario)} ${p.unidade.sigla} por dia',
            ),
            _Linha(
              'Previsão de acabar',
              item.disponivel == 0
                  ? 'já acabou'
                  : dias == 0
                      ? 'hoje'
                      : dias > 365
                          ? 'em mais de um ano'
                          : 'em ${formatarDias(dias)} (${formatarData(fim)})',
            ),
          ],
        ),
      ),
    );
  }

  static String _validade(Produto p) {
    final dias = p.diasParaVencer(DateTime.now())!;
    final prazo = switch (dias) {
      < 0 => 'vencido',
      0 => 'vence hoje',
      1 => 'vence amanhã',
      <= Produto.avisoPadrao => 'em $dias dias',
      _ => null,
    };
    final data = formatarData(p.validade!);
    return prazo == null ? data : '$data ($prazo)';
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.rotulo, this.valor);

  final String rotulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(rotulo, style: context.textoSuave),
          const SizedBox(width: 16),
          Expanded(child: Text(valor, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
