import 'package:material_ui/material_ui.dart';

import '../models/produto.dart';
import '../models/vocabulario.dart';
import '../utils/valores.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';

enum FiltroProduto {
  todos('Todos'),
  baixo('Acabando'),
  vencendo('Vencendo'),
  vencidos('Vencidos');

  const FiltroProduto(this.label);

  final String label;

  bool aceita(Produto p, DateTime agora) => switch (this) {
        todos => true,
        baixo => p.estoqueBaixo,
        vencendo => p.situacao(agora) == SituacaoProduto.vencendo,
        vencidos => p.situacao(agora) == SituacaoProduto.vencido,
      };
}

enum OrdemProduto {
  nome('Nome'),
  menorQuantidade('Menor quantidade'),
  validade('Validade mais próxima'),
  maiorValor('Maior valor em estoque');

  const OrdemProduto(this.label);

  final String label;

  int comparar(Produto a, Produto b) {
    final resultado = switch (this) {
      nome => 0,
      menorQuantidade => a.quantidade.compareTo(b.quantidade),
      validade => _validade(a).compareTo(_validade(b)),
      maiorValor => b.valorTotal.compareTo(a.valorTotal),
    };
    if (resultado != 0) return resultado;
    return normalizar(a.nome).compareTo(normalizar(b.nome));
  }

  // Products that do not expire go last.
  static DateTime _validade(Produto p) => p.validade ?? DateTime(9999);
}

/// Distinct sectors of [produtos], in alphabetical order.
List<String> setoresDe(List<Produto> produtos) {
  return produtos
      .map((p) => p.setor)
      .where((s) => s.isNotEmpty)
      .toSet()
      .toList()
    ..sort((a, b) => normalizar(a).compareTo(normalizar(b)));
}

/// Searchable list of products with status and sector filters.
class AbaProdutos extends StatefulWidget {
  const AbaProdutos({
    super.key,
    required this.vocabulario,
    required this.produtos,
    required this.busca,
    required this.filtro,
    required this.aoFiltrar,
    required this.aoAbrir,
    required this.aoUsar,
    required this.aoCriar,
    required this.aoEscanear,
    this.selecionado,
    this.detalhes,
  });

  final Vocabulario vocabulario;
  final List<Produto> produtos;
  final TextEditingController busca;
  final FiltroProduto filtro;
  final ValueChanged<FiltroProduto> aoFiltrar;
  final ValueChanged<Produto> aoAbrir;

  /// Takes one unit without opening the item.
  final ValueChanged<Produto> aoUsar;
  final VoidCallback aoCriar;
  final VoidCallback aoEscanear;

  /// Id of the product shown in [detalhes].
  final String? selecionado;

  /// Shown next to the list. Null when there is only room for the list.
  final Widget? detalhes;

  @override
  State<AbaProdutos> createState() => _AbaProdutosState();
}

class _AbaProdutosState extends State<AbaProdutos> {
  OrdemProduto _ordem = OrdemProduto.nome;
  String? _setor;

  List<Produto> _filtrar(String? setor) {
    final agora = DateTime.now();
    final termo = normalizar(widget.busca.text.trim());
    return widget.produtos.where((p) {
      if (!widget.filtro.aceita(p, agora)) return false;
      if (setor != null && p.setor != setor) return false;
      return normalizar('${p.nome} ${p.setor} ${p.codigo} ${p.lote ?? ''}')
          .contains(termo);
    }).toList()
      ..sort(_ordem.comparar);
  }

  void _limpar() {
    widget.busca.clear();
    setState(() => _setor = null);
    widget.aoFiltrar(FiltroProduto.todos);
  }

  @override
  Widget build(BuildContext context) {
    final detalhes = widget.detalhes;
    if (detalhes == null) return _painelDaLista();
    return Row(
      children: [
        SizedBox(width: 440, child: _painelDaLista()),
        const VerticalDivider(),
        Expanded(child: detalhes),
      ],
    );
  }

  Widget _painelDaLista() {
    final setores = setoresDe(widget.produtos);
    // The selected sector disappears when its last product is deleted.
    final setor = setores.contains(_setor) ? _setor : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.vocabulario.itens),
        actions: [
          PopupMenuButton<OrdemProduto>(
            tooltip: 'Ordenar',
            icon: const Icon(Icons.sort),
            initialValue: _ordem,
            onSelected: (o) => setState(() => _ordem = o),
            itemBuilder: (context) => [
              for (final o in OrdemProduto.values)
                PopupMenuItem(value: o, child: Text(o.label)),
            ],
          ),
        ],
      ),
      floatingActionButton: Padding(
        // Clear of the floating bar.
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: FloatingActionButton.extended(
          onPressed: widget.aoCriar,
          icon: const Icon(Icons.add),
          label: const Text('Novo item'),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.busca,
        builder: (context, _) {
          final visiveis = _filtrar(setor);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  key: const Key('campo-busca'),
                  controller: widget.busca,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText:
                        'Nome, ${widget.vocabulario.setor.toLowerCase()} ou '
                        'código',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: widget.busca.text.isEmpty
                        ? IconButton(
                            tooltip: 'Escanear código',
                            icon: const Icon(Icons.qr_code_scanner),
                            onPressed: widget.aoEscanear,
                          )
                        : IconButton(
                            tooltip: 'Limpar busca',
                            icon: const Icon(Icons.close),
                            onPressed: widget.busca.clear,
                          ),
                  ),
                ),
              ),
              _Filtros(
                filtro: widget.filtro,
                aoFiltrar: widget.aoFiltrar,
                rotuloDoSetor: widget.vocabulario.setor,
                setores: setores,
                setor: setor,
                aoEscolherSetor: (s) => setState(() => _setor = s),
              ),
              Expanded(child: _lista(visiveis)),
            ],
          );
        },
      ),
    );
  }

  Widget _lista(List<Produto> visiveis) {
    if (widget.produtos.isEmpty) {
      return EstadoVazio(
        imagem: 'cesta',
        titulo: 'Nada por aqui ainda',
        mensagem: 'Cadastre o primeiro item para começar.',
        acao: FilledButton(
          onPressed: widget.aoCriar,
          child: const Text('Cadastrar item'),
        ),
      );
    }
    if (visiveis.isEmpty) {
      return EstadoVazio(
        icone: Icons.search_off,
        titulo: 'Nenhum item encontrado',
        acao: OutlinedButton(
          onPressed: _limpar,
          child: const Text('Limpar filtros'),
        ),
      );
    }
    // Larger text needs taller cards.
    final texto = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return GridView.builder(
      // Room for the floating button below the last item.
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        96 + MediaQuery.paddingOf(context).bottom,
      ),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 230 * (texto > 1.3 ? 2 : 1),
        mainAxisExtent: 140 + 124 * texto,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
      ),
      itemCount: visiveis.length,
      itemBuilder: (context, i) {
        final produto = visiveis[i];
        return CartaoDeProduto(
          key: ValueKey(produto.id),
          produto: produto,
          selecionado:
              widget.detalhes != null && produto.id == widget.selecionado,
          aoTocar: () => widget.aoAbrir(produto),
          aoUsar: produto.semEstoque ? null : () => widget.aoUsar(produto),
          rotuloDeUso: widget.vocabulario.saida,
        );
      },
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.filtro,
    required this.aoFiltrar,
    required this.rotuloDoSetor,
    required this.setores,
    required this.setor,
    required this.aoEscolherSetor,
  });

  final FiltroProduto filtro;
  final ValueChanged<FiltroProduto> aoFiltrar;
  final String rotuloDoSetor;
  final List<String> setores;
  final String? setor;
  final ValueChanged<String?> aoEscolherSetor;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        spacing: 8,
        children: [
          if (setores.length > 1)
            PopupMenuButton<String>(
              tooltip: 'Filtrar por ${rotuloDoSetor.toLowerCase()}',
              // An empty value stands for every sector: a null value would
              // mean that the menu was dismissed.
              onSelected: (s) => aoEscolherSetor(s.isEmpty ? null : s),
              itemBuilder: (context) => [
                const PopupMenuItem(value: '', child: Text('Todos')),
                for (final s in setores)
                  PopupMenuItem(value: s, child: Text(s)),
              ],
              child: Chip(
                avatar: const Icon(Icons.place_outlined, size: 18),
                label: Text(setor ?? rotuloDoSetor),
              ),
            ),
          for (final f in FiltroProduto.values)
            ChoiceChip(
              label: Text(f.label),
              selected: f == filtro,
              onSelected: (_) => aoFiltrar(f),
            ),
        ],
      ),
    );
  }
}
