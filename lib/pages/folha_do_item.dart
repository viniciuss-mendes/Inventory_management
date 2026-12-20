import 'package:material_ui/material_ui.dart';

import '../models/entrada.dart';
import '../models/item_do_catalogo.dart';
import '../models/produto.dart';
import '../models/unidade.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/codigo_de_barras.dart';
import '../utils/formatos.dart';
import '../widgets/campos.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

enum FimDoItem { guardado, lerProximo, completar }

/// How the sheet of an item ended. [produto] has what was filled in.
typedef ResultadoDoItem = ({FimDoItem fim, Produto produto});

/// Stores an item of the catalogue: only the quantity has to be chosen.
Future<ResultadoDoItem?> mostrarFolhaDoItem(
  BuildContext context, {
  required Sessao sessao,
  required ItemDoCatalogo item,
  required List<Produto> produtos,
  CodigoLido? lido,
}) {
  return showModalBottomSheet<ResultadoDoItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FolhaDoItem(
      sessao: sessao,
      item: item,
      produtos: produtos,
      lido: lido,
    ),
  );
}

class _FolhaDoItem extends StatefulWidget {
  const _FolhaDoItem({
    required this.sessao,
    required this.item,
    required this.produtos,
    this.lido,
  });

  final Sessao sessao;
  final ItemDoCatalogo item;
  final List<Produto> produtos;

  /// The label that was scanned to get here.
  final CodigoLido? lido;

  @override
  State<_FolhaDoItem> createState() => _FolhaDoItemState();
}

class _FolhaDoItemState extends State<_FolhaDoItem> {
  late Unidade _unidade = _item.unidade;
  late final _quantidade = TextEditingController(
    text: passoDe(_item.unidade) == 1 ? '1' : '500',
  );
  late String _lugar = _item.lugar(widget.sessao.espaco.tipo);
  late DateTime? _validade = widget.lido?.validade;
  bool _salvando = false;
  String? _erro;

  ItemDoCatalogo get _item => widget.item;

  int get _informado => int.tryParse(_quantidade.text) ?? 0;

  String get _codigo => widget.lido?.codigo ?? _item.codigo;

  /// Where the units go when the item is already here.
  Produto? get _existente {
    final existente = existentePara(
      widget.produtos,
      nome: _item.nomeCompleto,
      codigo: _codigo,
      validade: _validade,
    );
    if (existente == null) return null;
    final comparavel =
        converterQuantidade(_informado, _unidade, existente.unidade) != null;
    return comparavel ? existente : null;
  }

  Produto get _produto => Produto(
        nome: _item.nomeCompleto,
        quantidade: _informado,
        setor: _lugar,
        codigo: _codigo,
        validade: _validade,
        lote: int.tryParse(widget.lido?.lote ?? ''),
        unidade: _unidade,
        imagem: _item.imagemDoProduto,
      );

  @override
  void dispose() {
    _quantidade.dispose();
    super.dispose();
  }

  Future<void> _guardar(FimDoItem fim) async {
    if (_salvando || _informado == 0) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final produto = _produto;
    try {
      await widget.sessao.guardar(Entrada(produto, existente: _existente));
      if (!mounted) return;
      mostrarAviso(
        context,
        'Guardado: ${formatarNumero(produto.quantidade)} '
        '${produto.unidade.sigla} de ${produto.nome}',
      );
      Navigator.pop(context, (fim: fim, produto: produto));
    } on Exception {
      if (!mounted) return;
      setState(() {
        _salvando = false;
        _erro = 'Não foi possível guardar. Verifique sua conexão.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existente = _existente;
    final vocabulario = widget.sessao.vocabulario;
    final lugares = {
      _item.lugar(widget.sessao.espaco.tipo),
      for (final p in widget.produtos)
        if (p.setor.isNotEmpty) p.setor,
      ...vocabulario.setores,
    };
    final detalhe = _item.detalhe;
    final pode = _informado > 0 && !_salvando;
    return SingleChildScrollView(
      // Keeps the form above the keyboard.
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            spacing: 16,
            children: [
              Foto.doCatalogo(_item, tamanho: 104),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _item.nome,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (detalhe.isNotEmpty)
                      Text(detalhe, style: context.textoSuave),
                    if (_codigo.isNotEmpty)
                      Text(_codigo, style: context.textoSuave),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          CampoDeQuantidade(
            campo: const Key('campo-quanto'),
            controller: _quantidade,
            passo: passoDe(_unidade),
            aoMudar: () => setState(() {}),
          ),
          const SizedBox(height: 14),
          _Opcoes(
            titulo: 'Contar em',
            opcoes: {for (final u in Unidade.values) u: u.label},
            atual: _unidade,
            aoEscolher: (u) => setState(() => _unidade = u),
          ),
          const SizedBox(height: 14),
          if (existente == null)
            _Opcoes(
              titulo: vocabulario.setor,
              opcoes: {for (final l in lugares.take(8)) l: l},
              atual: _lugar,
              aoEscolher: (l) => setState(() => _lugar = l),
            )
          else
            Row(
              spacing: 10,
              children: [
                Icon(Icons.merge, size: 20, color: context.cores.positivo),
                Expanded(
                  child: Text(
                    'Você já tem ${formatarNumero(existente.quantidade)} '
                    '${existente.unidade.sigla} em ${existente.setor}. '
                    'Vai somar.',
                  ),
                ),
              ],
            ),
          const SizedBox(height: 14),
          CampoDeData(
            key: const Key('campo-validade-rapida'),
            rotulo: 'Validade (opcional)',
            data: _validade,
            aoMudar: (d) => setState(() => _validade = d),
          ),
          if (_erro case final erro?) ...[
            const SizedBox(height: 12),
            Text(
              erro,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.cores.critico),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: pode ? () => _guardar(FimDoItem.guardado) : null,
            child: RotuloOuProgresso('Guardar', ocupado: _salvando),
          ),
          const SizedBox(height: 8),
          if (widget.lido != null)
            OutlinedButton.icon(
              onPressed: pode ? () => _guardar(FimDoItem.lerProximo) : null,
              icon: const Icon(Icons.qr_code_scanner),
              label: const Text('Guardar e ler o próximo'),
            ),
          if (existente == null)
            TextButton(
              onPressed: _salvando
                  ? null
                  : () => Navigator.pop(
                        context,
                        (fim: FimDoItem.completar, produto: _produto),
                      ),
              child: const Text('Completar com mínimo, custo e lote'),
            ),
        ],
      ),
    );
  }
}

/// One choice among a few, in a row that scrolls sideways.
class _Opcoes<T> extends StatelessWidget {
  const _Opcoes({
    required this.titulo,
    required this.opcoes,
    required this.atual,
    required this.aoEscolher,
  });

  final String titulo;
  final Map<T, String> opcoes;
  final T atual;
  final ValueChanged<T> aoEscolher;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: context.textoSuave),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: 8,
            children: [
              for (final MapEntry(key: opcao, value: rotulo) in opcoes.entries)
                ChoiceChip(
                  label: Text(rotulo),
                  selected: opcao == atual,
                  onSelected: (_) => aoEscolher(opcao),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
