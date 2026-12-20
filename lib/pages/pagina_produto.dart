import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/movimentacao.dart';
import '../models/planejamento.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';
import 'folha_movimentacao.dart';
import 'pagina_formulario_produto.dart';

/// Details of a product, stock changes and its own history.
class PaginaProduto extends StatefulWidget {
  const PaginaProduto({
    super.key,
    required this.produtoId,
    required this.usuario,
    this.aoExcluir,
  });

  final String produtoId;
  final AppUser usuario;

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
    final produtos = Services.read(context).products;
    _produto = produtos.watchById(widget.produtoId);
    _historico =
        produtos.watchMovements(produtoId: widget.produtoId, limit: 50);
  }

  Future<void> _excluir(Produto produto) async {
    final ok = await confirmar(
      context,
      titulo: 'Excluir ${produto.nome}?',
      mensagem: 'O produto sai do estoque e não pode ser recuperado. As '
          'movimentações continuam no histórico.',
      acao: 'Excluir',
    );
    if (!ok || !mounted) return;
    try {
      await Services.read(context).products.delete(produto.id!);
      if (!mounted) return;
      mostrarAviso(context, 'Produto excluído');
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
          usuario: widget.usuario,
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
                        icone: Icons.inventory_2_outlined,
                        titulo: 'Este produto não existe mais',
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
              if (widget.usuario.role.canManageUsers)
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
    void movimentar(TipoMovimentacao tipo) => mostrarFolhaDeMovimentacao(
          context,
          produto: p,
          usuario: widget.usuario,
          tipo: tipo,
        );

    return ListaCentralizada(
      topo: 0,
      children: [
        Text(
          p.nome,
          style: Theme.of(context)
              .textTheme
              .headlineSmall
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: ChipDeSituacao(p.situacao(DateTime.now())),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Em estoque',
                  style: TextStyle(color: AppColors.textoSuave),
                ),
                Text(
                  '${formatarNumero(p.quantidade)} un.',
                  style: const TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => movimentar(TipoMovimentacao.entrada),
                        icon: const Icon(Icons.south_west, size: 18),
                        label: const Text('Entrada'),
                      ),
                    ),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: p.semEstoque
                            ? null
                            : () => movimentar(TipoMovimentacao.saida),
                        icon: const Icon(Icons.north_east, size: 18),
                        label: const Text('Saída'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                TextButton.icon(
                  onPressed: () => movimentar(TipoMovimentacao.ajuste),
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Corrigir pela contagem física'),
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
                _Linha('Setor', p.setor),
                if (p.codigo.isNotEmpty) _Linha('Código', p.codigo),
                if (p.lote != null) _Linha('Lote', '${p.lote}'),
                if (p.minimo > 0)
                  _Linha('Estoque mínimo', '${formatarNumero(p.minimo)} un.'),
                if (p.custo > 0) ...[
                  _Linha('Custo unitário', formatarMoeda(p.custo)),
                  _Linha('Valor em estoque', formatarMoeda(p.valorTotal)),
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
        const TituloDeSecao('Histórico do produto'),
        if (movimentacoes.isEmpty)
          Text(
            historico.hasError
                ? 'Não foi possível carregar o histórico.'
                : 'Nenhuma movimentação registrada.',
            style: const TextStyle(color: AppColors.textoSuave),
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
            _Linha('Saída média', '${formatarDecimal(diario)} un. por dia'),
            _Linha(
              'Previsão de falta',
              item.disponivel == 0
                  ? 'já está em falta'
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
      <= Produto.diasDeAviso => 'em $dias dias',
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
          Text(rotulo, style: const TextStyle(color: AppColors.textoSuave)),
          const SizedBox(width: 16),
          Expanded(child: Text(valor, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
