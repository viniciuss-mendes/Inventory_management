import 'package:material_ui/material_ui.dart';

import '../models/produto.dart';
import '../theme/app_theme.dart';
import '../utils/valores.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';

enum FiltroProduto {
  todos('Todos'),
  baixo('Estoque baixo'),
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
    required this.produtos,
    required this.busca,
    required this.filtro,
    required this.aoFiltrar,
    required this.aoAbrir,
    required this.aoCriar,
    required this.aoEscanear,
    this.selecionado,
    this.detalhes,
  });

  final List<Produto> produtos;
  final TextEditingController busca;
  final FiltroProduto filtro;
  final ValueChanged<FiltroProduto> aoFiltrar;
  final ValueChanged<Produto> aoAbrir;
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
        SizedBox(width: 380, child: _painelDaLista()),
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
        title: const Text('Produtos'),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.aoCriar,
        icon: const Icon(Icons.add),
        label: const Text('Produto'),
        tooltip: 'Adicionar produto',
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
                    hintText: 'Nome, setor, lote ou código',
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
        icone: Icons.inventory_2_outlined,
        titulo: 'Nenhum produto ainda',
        mensagem: 'Cadastre o primeiro para começar a controlar o estoque.',
        acao: FilledButton(
          onPressed: widget.aoCriar,
          child: const Text('Cadastrar produto'),
        ),
      );
    }
    if (visiveis.isEmpty) {
      return EstadoVazio(
        icone: Icons.search_off,
        titulo: 'Nenhum produto encontrado',
        acao: OutlinedButton(
          onPressed: _limpar,
          child: const Text('Limpar filtros'),
        ),
      );
    }
    return ListView.separated(
      // Room for the floating button below the last product.
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: visiveis.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) => ItemDeProduto(
        produto: visiveis[i],
        selecionado:
            widget.detalhes != null && visiveis[i].id == widget.selecionado,
        aoTocar: () => widget.aoAbrir(visiveis[i]),
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({
    required this.filtro,
    required this.aoFiltrar,
    required this.setores,
    required this.setor,
    required this.aoEscolherSetor,
  });

  final FiltroProduto filtro;
  final ValueChanged<FiltroProduto> aoFiltrar;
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
              tooltip: 'Filtrar por setor',
              // An empty value stands for every sector: a null value would
              // mean that the menu was dismissed.
              onSelected: (s) => aoEscolherSetor(s.isEmpty ? null : s),
              itemBuilder: (context) => [
                const PopupMenuItem(value: '', child: Text('Todos os setores')),
                for (final s in setores)
                  PopupMenuItem(value: s, child: Text(s)),
              ],
              child: Chip(
                avatar: const Icon(Icons.category_outlined, size: 18),
                label: Text(setor ?? 'Setor'),
                backgroundColor:
                    setor == null ? null : AppColors.superficieAlta,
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
