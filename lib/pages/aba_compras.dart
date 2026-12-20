import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/catalogo.dart';
import '../models/item_da_lista.dart';
import '../models/movimentacao.dart';
import '../models/planejamento.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/csv.dart';
import '../utils/formatos.dart';
import '../utils/valores.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/itens.dart';
import '../widgets/layout.dart';

/// The shopping list that everyone shares, and what the history suggests
/// buying.
class AbaCompras extends StatefulWidget {
  const AbaCompras({
    super.key,
    required this.sessao,
    required this.produtos,
    required this.aoAbrir,
  });

  final Sessao sessao;
  final List<Produto> produtos;
  final ValueChanged<Produto> aoAbrir;

  @override
  State<AbaCompras> createState() => _AbaComprasState();
}

class _AbaComprasState extends State<AbaCompras> {
  /// Most history entries to read, which limits the cost of opening this.
  static const _limite = 2000;

  /// Suggestions shown before asking for more.
  static const _linhas = 6;

  late final Stream<List<Movimentacao>> _movimentacoes;
  late final Stream<List<ItemDaLista>> _lista;
  final _novo = TextEditingController();
  int _dias = 15;
  bool _todas = false;
  bool _guardando = false;

  Sessao get _sessao => widget.sessao;

  @override
  void initState() {
    super.initState();
    _movimentacoes = _sessao.estoque.watchMovements(limit: _limite);
    _lista = _sessao.lista.watch();
  }

  @override
  void dispose() {
    _novo.dispose();
    super.dispose();
  }

  Future<void> _tentar(Future<void> Function() acao) async {
    try {
      await acao();
    } on Exception {
      if (mounted) {
        mostrarAviso(context, 'Não foi possível salvar. Verifique a conexão.');
      }
    }
  }

  void _adicionar(List<ItemDaLista> itens) => _tentar(
        () => _sessao.lista.adicionar(itens, autor: _sessao.usuario),
      );

  void _adicionarDigitado() {
    final nome = _novo.text.trim();
    if (nome.isEmpty) return;
    _novo.clear();
    final conhecido = widget.produtos
        .where((p) => normalizar(p.nome) == normalizar(nome))
        .firstOrNull;
    _adicionar([ItemDaLista(id: '', nome: nome, produtoId: conhecido?.id)]);
  }

  /// Moves what was bought into the stock, one item at a time, so a failure in
  /// the middle leaves on the list only what was not stored.
  Future<void> _guardar(List<ItemDaLista> comprados) async {
    if (_guardando) return;
    setState(() => _guardando = true);
    await _tentar(() async {
      final existentes = {for (final p in widget.produtos) p.id};
      for (final item in comprados) {
        if (existentes.contains(item.produtoId)) {
          await _sessao.estoque.move(
            produtoId: item.produtoId!,
            tipo: TipoMovimentacao.entrada,
            quantidade: item.quantidade,
            motivo: 'Compra',
            autor: _sessao.usuario,
          );
        } else {
          await _sessao.estoque.add(
            Produto(
              nome: item.nome,
              setor: Catalogo.secaoDe(Catalogo.sugerir(item.nome))
                  .lugar(_sessao.espaco.tipo),
              quantidade: item.quantidade,
            ),
            autor: _sessao.usuario,
          );
        }
        await _sessao.lista.remover(item.id);
      }
      if (mounted) {
        mostrarAviso(
          context,
          comprados.length == 1
              ? '1 item guardado'
              : '${comprados.length} itens guardados',
        );
      }
    });
    if (mounted) setState(() => _guardando = false);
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
      appBar: AppBar(title: const Text('Compras')),
      body: ConteudoDeStream<List<ItemDaLista>>(
        stream: _lista,
        builder: (context, lista) => StreamBuilder<List<Movimentacao>>(
          stream: _movimentacoes,
          builder: (context, historico) => ListaCentralizada(
            larguraMaxima: 1120,
            topo: 0,
            children: [
              DuasColunas(
                primeira: _minhaLista(lista),
                segunda: historico.data == null
                    ? const []
                    : _sugestoes(historico.data!, lista),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _minhaLista(List<ItemDaLista> lista) {
    final comprados = lista.where((i) => i.comprado).toList();
    return [
      TituloDeSecao(_sessao.vocabulario.compras),
      TextField(
        key: const Key('campo-lista'),
        controller: _novo,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        inputFormatters: [
          LengthLimitingTextInputFormatter(Produto.limiteDeTexto),
        ],
        onSubmitted: (_) => _adicionarDigitado(),
        decoration: InputDecoration(
          hintText: 'O que está faltando?',
          prefixIcon: const Icon(Icons.add_shopping_cart),
          suffixIcon: IconButton(
            tooltip: 'Adicionar à lista',
            icon: const Icon(Icons.add_circle),
            onPressed: _adicionarDigitado,
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (lista.isEmpty)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                const Foto('cesta', tamanho: 84),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'A lista está vazia. O que você colocar aqui aparece para '
                    'todos que dividem este espaço.',
                    style: context.textoSuave.copyWith(fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        )
      else
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [for (final i in lista) _itemDaLista(i)]),
          ),
        ),
      if (comprados.isNotEmpty) ...[
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _guardando ? null : () => _guardar(comprados),
          icon: const Icon(Icons.inventory_2_outlined),
          label: Text(
            comprados.length == 1
                ? 'Guardar 1 comprado'
                : 'Guardar ${comprados.length} comprados',
          ),
        ),
      ],
    ];
  }

  Widget _itemDaLista(ItemDaLista item) {
    final produto =
        widget.produtos.where((p) => p.id == item.produtoId).firstOrNull;
    final detalhe = [
      if (item.quantidade > 1 || produto != null)
        '${formatarNumero(item.quantidade)} ${produto?.unidade.sigla ?? 'un'}',
      if (item.autorNome.isNotEmpty) item.autorNome,
    ].join(' · ');
    return Row(
      key: ValueKey(item.id),
      children: [
        Expanded(
          child: MergeSemantics(
            child: InkWell(
              onTap: () => _tentar(
                () => _sessao.lista.marcar(item.id, comprado: !item.comprado),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
                child: Row(
                  children: [
                    Checkbox(
                      value: item.comprado,
                      onChanged: (v) => _tentar(
                        () => _sessao.lista.marcar(item.id, comprado: v!),
                      ),
                    ),
                    Foto(
                      produto?.imagem ?? '',
                      nome: item.nome,
                      tamanho: 44,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.nome,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: item.comprado
                                  ? context.cores.textoSuave
                                  : null,
                              decoration: item.comprado
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          if (detalhe.isNotEmpty)
                            Text(detalhe, style: context.textoSuave),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Tirar ${item.nome} da lista',
          icon: const Icon(Icons.close, size: 20),
          onPressed: () => _tentar(() => _sessao.lista.remover(item.id)),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  List<Widget> _sugestoes(
    List<Movimentacao> movimentacoes,
    List<ItemDaLista> lista,
  ) {
    final plano = Planejamento.calcular(
      produtos: widget.produtos,
      movimentacoes: movimentacoes,
      agora: DateTime.now(),
    );
    final comprar = plano.paraComprar(_dias);
    final naLista = {for (final i in lista) i.produtoId};
    bool jaEsta(ItemPlanejado i) => i.lotes.any((p) => naLista.contains(p.id));
    final faltam = comprar.where((i) => !jaEsta(i)).toList();

    return [
      TituloDeSecao(
        'Sugestões para repor',
        acao: comprar.isEmpty ? null : 'Exportar',
        aoTocar: () => _exportar(plano),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final dias in const [7, 15, 30, 60])
            ChoiceChip(
              label: Text('$dias dias'),
              selected: dias == _dias,
              onSelected: (_) => setState(() => _dias = dias),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (comprar.isEmpty)
        Text(
          'O que você tem dura $_dias dias e ainda cobre o mínimo.',
          style: context.textoSuave.copyWith(fontSize: 15),
        )
      else ...[
        Text(
          '${_contar(comprar.length)} para $_dias dias, cerca de '
          '${formatarMoeda(plano.custoDaCompra(_dias))}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final i in _todas ? comprar : comprar.take(_linhas))
                  _sugestao(i, jaEsta(i)),
                if (!_todas && comprar.length > _linhas)
                  TextButton(
                    onPressed: () => setState(() => _todas = true),
                    child: Text('Ver os ${comprar.length} itens'),
                  ),
              ],
            ),
          ),
        ),
        if (faltam.length > 1) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () =>
                _adicionar([for (final i in faltam) _paraLista(i)]),
            icon: const Icon(Icons.playlist_add),
            label: Text('Pôr os ${faltam.length} na lista'),
          ),
        ],
      ],
    ];
  }

  ItemDaLista _paraLista(ItemPlanejado i) => ItemDaLista(
        id: '',
        nome: i.nome,
        quantidade: i.sugestaoDeCompra(_dias),
        produtoId: i.principal.id,
      );

  Widget _sugestao(ItemPlanejado item, bool naLista) {
    final cores = context.cores;
    final dias = item.diasRestantes;
    final (aviso, cor) = switch (dias) {
      null => ('Abaixo do mínimo', cores.alerta),
      0 => (item.disponivel == 0 ? 'Acabou' : 'Acaba hoje', cores.critico),
      <= 7 => ('Acaba em ${formatarDias(dias)}', cores.alerta),
      _ => ('Dura ${formatarDias(dias)}', cores.textoSuave),
    };
    final sigla = item.principal.unidade.sigla;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => widget.aoAbrir(item.principal),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 0, 8),
              child: Row(
                children: [
                  Foto.de(item.principal, tamanho: 48),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.nome,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Row(
                          children: [
                            Icon(Icons.schedule, size: 14, color: cor),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(aviso, style: context.textoSuave),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '+${formatarNumero(item.sugestaoDeCompra(_dias))} $sigla',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: naLista
              ? '${item.nome} já está na lista'
              : 'Pôr ${item.nome} na lista',
          icon: Icon(
            naLista ? Icons.check_circle : Icons.add_circle_outline,
            color: naLista ? cores.positivo : cores.destaque,
          ),
          onPressed: naLista ? null : () => _adicionar([_paraLista(item)]),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

String _contar(int itens) => itens == 1 ? '1 item' : '$itens itens';
