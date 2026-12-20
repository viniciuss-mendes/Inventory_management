import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/entrada.dart';
import '../models/item_do_catalogo.dart';
import '../models/produto.dart';
import '../models/secao.dart';
import '../repositories/catalogo_repository.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/codigo_de_barras.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/itens.dart';
import 'cadastro.dart';
import 'folha_de_fala.dart';

/// Where items come from: the catalogue, the camera or the voice.
class PaginaAdicionar extends StatefulWidget {
  const PaginaAdicionar({
    super.key,
    required this.sessao,
    this.produtos = const [],
    this.lido,
  });

  final Sessao sessao;

  /// What is in the space, until the live list arrives.
  final List<Produto> produtos;

  /// A label that nobody knows. Goes with the item that is chosen.
  final CodigoLido? lido;

  @override
  State<PaginaAdicionar> createState() => _PaginaAdicionarState();
}

class _PaginaAdicionarState extends State<PaginaAdicionar> {
  final _busca = TextEditingController();
  final _foco = FocusNode();
  late final CatalogoRepository _catalogo;
  late final Stream<List<Produto>> _estoque;
  late List<Produto> _produtos = widget.produtos;
  late CodigoLido? _lido = widget.lido;
  late final _cadastro = Cadastro(
    sessao: widget.sessao,
    produtos: () => _produtos,
  );

  Secao _secao = Secao.hortifruti;
  late Future<List<ItemDoCatalogo>> _comuns;
  List<ItemDoCatalogo> _achados = const [];

  /// Guesses from a picture, shown until the next search.
  List<ItemDoCatalogo>? _daFoto;
  bool _lendoFoto = false;

  /// Size of the catalogue, for the search hint.
  int? _total;

  @override
  void initState() {
    super.initState();
    _catalogo = Services.read(context).catalogo;
    _estoque = widget.sessao.estoque.watchAll();
    _comuns = _catalogo.daSecao(_secao);
    _busca.addListener(_procurar);
    _catalogo.total.then((total) {
      if (mounted) setState(() => _total = total);
    });
  }

  @override
  void dispose() {
    _busca.dispose();
    _foco.dispose();
    super.dispose();
  }

  Future<void> _procurar() async {
    final texto = _busca.text;
    final achados = await _catalogo.buscar(texto);
    // Something else may have been typed in the meantime.
    if (!mounted || texto != _busca.text) return;
    setState(() {
      _achados = achados;
      if (texto.isNotEmpty) _daFoto = null;
    });
  }

  Future<void> _escolher(ItemDoCatalogo item) async {
    await _cadastro.comItem(context, item, lido: _lido);
    if (mounted) setState(() => _lido = null);
  }

  void _pedirNome(CodigoLido lido) {
    setState(() => _lido = lido);
    _foco.requestFocus();
  }

  Future<void> _escanear() async {
    final lido = await _cadastro.escanear(context);
    if (lido != null && mounted) _pedirNome(lido);
  }

  Future<void> _fotografar() async {
    setState(() => _lendoFoto = true);
    try {
      final foto = await Services.read(context).lerFoto(context);
      if (foto == null || !mounted) return;
      final lido = CodigoLido.ler(foto.codigo);
      if (lido.gtin.isNotEmpty) {
        final (:procurar, continuar: _) =
            await _cadastro.comCodigo(context, lido);
        if (procurar && mounted) _pedirNome(lido);
        return;
      }
      final itens = await _catalogo.reconhecer(foto.textos);
      if (!mounted) return;
      _busca.clear();
      setState(() => _daFoto = itens);
    } on Exception {
      if (mounted) mostrarAviso(context, 'Não foi possível ler a foto.');
    } finally {
      if (mounted) setState(() => _lendoFoto = false);
    }
  }

  void _falar() => mostrarFolhaDeFala(
        context,
        sessao: widget.sessao,
        produtos: _produtos,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adicionar itens')),
      body: StreamBuilder<List<Produto>>(
        stream: _estoque,
        builder: (context, snapshot) {
          _produtos = snapshot.data ?? _produtos;
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListenableBuilder(
                listenable: _busca,
                builder: (context, _) => CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                      sliver: SliverList.list(children: _topo()),
                    ),
                    ..._conteudo(),
                    const SliverToBoxAdapter(child: _Creditos()),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _topo() {
    final total = _total;
    // The three buttons fit side by side on a phone.
    const tamanho = Size(64, 48);
    const margem = EdgeInsets.symmetric(horizontal: 14);
    return [
      if (_lido case final lido?)
        _CodigoSemNome(lido, () => setState(() => _lido = null)),
      TextField(
        key: const Key('campo-catalogo'),
        controller: _busca,
        focusNode: _foco,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: total == null
              ? 'Nome ou marca'
              : 'Procure em ${formatarNumero(total)} produtos',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _busca.text.isEmpty
              ? null
              : IconButton(
                  tooltip: 'Limpar busca',
                  icon: const Icon(Icons.close),
                  onPressed: _busca.clear,
                ),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            style:
                FilledButton.styleFrom(minimumSize: tamanho, padding: margem),
            onPressed: _escanear,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Escanear'),
          ),
          OutlinedButton.icon(
            style:
                OutlinedButton.styleFrom(minimumSize: tamanho, padding: margem),
            onPressed: _falar,
            icon: const Icon(Icons.mic_none),
            label: const Text('Falar'),
          ),
          OutlinedButton.icon(
            style:
                OutlinedButton.styleFrom(minimumSize: tamanho, padding: margem),
            onPressed: _lendoFoto ? null : _fotografar,
            icon: const Icon(Icons.photo_camera_outlined),
            label: Text(_lendoFoto ? 'Lendo…' : 'Foto'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _conteudo() {
    if (_busca.text.trim().isNotEmpty) {
      return [_lista(_achados, 'Não é nenhum destes?')];
    }
    if (_daFoto case final daFoto?) {
      return [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: TituloDeSecao(
              daFoto.isEmpty ? 'Não reconheci a embalagem' : 'Parece ser',
              acao: 'Fechar',
              aoTocar: () => setState(() => _daFoto = null),
            ),
          ),
        ),
        _lista(
          daFoto,
          'Fotografe de frente, com o nome bem visível, ou procure acima.',
        ),
      ];
    }
    return [
      SliverToBoxAdapter(child: _secoes()),
      FutureBuilder<List<ItemDoCatalogo>>(
        future: _comuns,
        builder: (context, snapshot) => _grade(snapshot.data ?? const []),
      ),
      SliverToBoxAdapter(child: _doZero('Não está aqui?')),
    ];
  }

  Widget _secoes() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Row(
        spacing: 8,
        children: [
          for (final s in Secao.values)
            ChoiceChip(
              avatar: Foto(s.imagem, tamanho: 24),
              label: Text(s.label),
              showCheckmark: false,
              selected: s == _secao,
              onSelected: (_) => setState(() {
                _secao = s;
                _comuns = _catalogo.daSecao(s);
              }),
            ),
        ],
      ),
    );
  }

  Widget _grade(List<ItemDoCatalogo> itens) {
    // Larger text needs larger tiles.
    final texto = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 128 * (texto > 1.3 ? 1.5 : 1),
          mainAxisExtent: 92 + 48 * texto,
          mainAxisSpacing: 4,
          crossAxisSpacing: 4,
        ),
        itemCount: itens.length,
        itemBuilder: (context, i) => _Comum(
          itens[i],
          existente: existentePara(_produtos, nome: itens[i].nome),
          aoTocar: () => _escolher(itens[i]),
        ),
      ),
    );
  }

  Widget _lista(List<ItemDoCatalogo> itens, String pergunta) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      sliver: SliverList.builder(
        itemCount: itens.length + 1,
        itemBuilder: (context, i) => i == itens.length
            ? _doZero(pergunta)
            : _Achado(
                itens[i],
                existente: existentePara(
                  _produtos,
                  nome: itens[i].nomeCompleto,
                  codigo: itens[i].codigo,
                ),
                aoTocar: () => _escolher(itens[i]),
              ),
      ),
    );
  }

  Widget _doZero(String pergunta) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        children: [
          Text(
            pergunta,
            textAlign: TextAlign.center,
            style: context.textoSuave.copyWith(fontSize: 15),
          ),
          TextButton.icon(
            onPressed: () => _cadastro.doZero(
              context,
              nome: _busca.text.trim(),
              lido: _lido,
            ),
            icon: const Icon(Icons.edit_outlined, size: 20),
            label: const Text('Cadastrar do zero'),
          ),
        ],
      ),
    );
  }
}

/// Asked by the license of the data and of the photos.
class _Creditos extends StatelessWidget {
  const _Creditos();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Center(
        child: TextButton(
          onPressed: () => launchUrl(Uri.https('br.openfoodfacts.org')),
          child: Text(
            'Produtos e fotos: colaboradores do Open Food Facts '
            '(ODbL e CC BY-SA)',
            textAlign: TextAlign.center,
            style: context.textoSuave.copyWith(fontSize: 12.5),
          ),
        ),
      ),
    );
  }
}

String _quantoTem(Produto p) =>
    'Tem ${formatarNumero(p.quantidade)} ${p.unidade.sigla}';

/// A common item, as a picture to tap.
class _Comum extends StatelessWidget {
  const _Comum(this.item, {required this.existente, required this.aoTocar});

  final ItemDoCatalogo item;
  final Produto? existente;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final existente = this.existente;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Foto.doCatalogo(item, tamanho: 72),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    item.nome,
                    maxLines: existente == null ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      height: 1.15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                if (existente != null)
                  Text(
                    _quantoTem(existente),
                    maxLines: 1,
                    style: context.textoSuave.copyWith(fontSize: 12.5),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A result of the search.
class _Achado extends StatelessWidget {
  const _Achado(this.item, {required this.existente, required this.aoTocar});

  final ItemDoCatalogo item;
  final Produto? existente;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final detalhe = [
      if (item.detalhe.isNotEmpty) item.detalhe,
      if (existente case final p?) _quantoTem(p),
    ].join(' · ');
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: aoTocar,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              spacing: 14,
              children: [
                Foto.doCatalogo(item, tamanho: 56),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nome,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (detalhe.isNotEmpty)
                        Text(detalhe, style: context.textoSuave),
                    ],
                  ),
                ),
                Icon(Icons.add_circle_outline, color: context.cores.destaque),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CodigoSemNome extends StatelessWidget {
  const _CodigoSemNome(this.lido, this.aoEsquecer);

  final CodigoLido lido;
  final VoidCallback aoEsquecer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        spacing: 10,
        children: [
          const Icon(Icons.qr_code_2),
          Expanded(
            child: Text(
              'Escolha o produto do código ${lido.codigo}',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            tooltip: 'Esquecer o código',
            onPressed: aoEsquecer,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}
