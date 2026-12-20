import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/catalogo.dart';
import '../models/produto.dart';
import '../models/unidade.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../utils/valores.dart';
import '../widgets/estados.dart';
import '../widgets/foto.dart';
import '../widgets/itens.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

/// Creates a product, or edits [produto] when one is given.
///
/// The quantity is only asked on creation. After that it changes through stock
/// movements, which keep the history complete.
class PaginaFormularioProduto extends StatefulWidget {
  const PaginaFormularioProduto({
    super.key,
    required this.sessao,
    this.produto,
    this.codigo = '',
    this.setores = const [],
  });

  final Sessao sessao;
  final Produto? produto;

  /// Barcode that was just scanned, for a new product.
  final String codigo;

  /// Existing sectors, offered as suggestions.
  final List<String> setores;

  @override
  State<PaginaFormularioProduto> createState() =>
      _PaginaFormularioProdutoState();
}

class _PaginaFormularioProdutoState extends State<PaginaFormularioProduto> {
  static final _digitos = [
    FilteringTextInputFormatter.digitsOnly,
    LengthLimitingTextInputFormatter(9),
  ];

  static final _limite = [
    LengthLimitingTextInputFormatter(Produto.limiteDeTexto),
  ];

  final _formKey = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: _original?.nome);
  late final _setor = TextEditingController(text: _original?.setor);
  late final _codigo =
      TextEditingController(text: _original?.codigo ?? widget.codigo);
  late final _lote = TextEditingController(text: '${_original?.lote ?? ''}');
  late final _minimo = TextEditingController(
    text: (_original?.minimo ?? 0) == 0 ? '' : '${_original!.minimo}',
  );
  late final _custo = TextEditingController(
    text: (_original?.custo ?? 0) == 0
        ? ''
        : _original!.custo.toStringAsFixed(2).replaceAll('.', ','),
  );
  final _quantidade = TextEditingController();

  late Unidade _unidade = _original?.unidade ?? Unidade.un;
  late String _imagem = _original?.imagem ?? '';
  late DateTime? _fabricacao = _original?.fabricacao;
  late DateTime? _validade = _original?.validade;
  bool _salvando = false;

  Produto? get _original => widget.produto;
  bool get _editando => _original != null;

  @override
  void dispose() {
    for (final c in [
      _nome,
      _setor,
      _codigo,
      _lote,
      _minimo,
      _custo,
      _quantidade,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escanear() async {
    final codigo = await Services.read(context).escanear(context);
    if (codigo != null && mounted) _codigo.text = codigo;
  }

  Future<void> _salvar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;

    final produto = Produto(
      id: _original?.id,
      nome: _nome.text.trim(),
      setor: _setor.text.trim(),
      codigo: _codigo.text.trim(),
      lote: int.tryParse(_lote.text),
      minimo: int.tryParse(_minimo.text) ?? 0,
      custo: lerValor(_custo.text) ?? 0,
      quantidade: _original?.quantidade ?? int.parse(_quantidade.text),
      fabricacao: _fabricacao,
      validade: _validade,
      unidade: _unidade,
      imagem: _imagem,
    );

    final produtos = widget.sessao.estoque;
    setState(() => _salvando = true);
    try {
      if (_editando) {
        await produtos.update(produto);
      } else {
        await produtos.add(produto, autor: widget.sessao.usuario);
      }
      if (!mounted) return;
      mostrarAviso(
        context,
        _editando ? 'Alterações salvas' : 'Item cadastrado',
      );
      Navigator.pop(context);
    } on Exception {
      if (!mounted) return;
      mostrarAviso(context, 'Não foi possível salvar. Verifique sua conexão.');
      setState(() => _salvando = false);
    }
  }

  static FormFieldValidator<String> _obrigatorio(String mensagem) =>
      (v) => (v == null || v.trim().isEmpty) ? mensagem : null;

  Future<void> _escolherImagem() async {
    final escolhida = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _FolhaDeImagens(atual: _imagem),
    );
    if (escolhida != null && mounted) setState(() => _imagem = escolhida);
  }

  @override
  Widget build(BuildContext context) {
    final setor = widget.sessao.vocabulario.setor;
    final setores = widget.setores.isEmpty
        ? widget.sessao.vocabulario.setores
        : widget.setores;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar item' : 'Novo item'),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListenableBuilder(
                    listenable: _nome,
                    builder: (context, _) => _Imagem(
                      imagem: _imagem,
                      nome: _nome.text,
                      aoTrocar: _escolherImagem,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    key: const Key('campo-nome'),
                    controller: _nome,
                    inputFormatters: _limite,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Nome *'),
                    validator: _obrigatorio('Digite o nome'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('campo-setor'),
                    controller: _setor,
                    inputFormatters: _limite,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: '$setor *'),
                    validator: _obrigatorio('Preencha este campo'),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in setores.take(6))
                          ActionChip(
                            label: Text(s),
                            onPressed: () => _setor.text = s,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<Unidade>(
                    key: const Key('campo-unidade'),
                    initialValue: _unidade,
                    decoration: const InputDecoration(labelText: 'Contar em'),
                    items: [
                      for (final u in Unidade.values)
                        DropdownMenuItem(
                          value: u,
                          child: Text('${u.label} (${u.sigla})'),
                        ),
                    ],
                    onChanged: (u) => setState(() => _unidade = u!),
                  ),
                  if (!_editando) ...[
                    const SizedBox(height: 14),
                    TextFormField(
                      key: const Key('campo-quantidade'),
                      controller: _quantidade,
                      keyboardType: TextInputType.number,
                      inputFormatters: _digitos,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Quantidade agora *',
                      ),
                      validator: _obrigatorio('Digite a quantidade'),
                    ),
                  ],
                  const TituloDeSecao('Controle (opcional)'),
                  TextFormField(
                    key: const Key('campo-codigo'),
                    controller: _codigo,
                    // A scanned QR code skips the formatters.
                    inputFormatters: _limite,
                    validator: (v) => v!.trim().length > Produto.limiteDeTexto
                        ? 'Código muito longo'
                        : null,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Código de barras ou SKU',
                      suffixIcon: IconButton(
                        tooltip: 'Escanear código',
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: _escanear,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('campo-minimo'),
                    controller: _minimo,
                    keyboardType: TextInputType.number,
                    inputFormatters: _digitos,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Avisar quando chegar a',
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const Key('campo-custo'),
                    controller: _custo,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Custo unitário',
                      prefixText: r'R$ ',
                    ),
                    validator: (v) => v!.trim().isEmpty || lerValor(v) != null
                        ? null
                        : 'Valor inválido. Exemplo: 12,50',
                  ),
                  const TituloDeSecao('Lote e validade (opcional)'),
                  TextFormField(
                    key: const Key('campo-lote'),
                    controller: _lote,
                    keyboardType: TextInputType.number,
                    inputFormatters: _digitos,
                    decoration: const InputDecoration(labelText: 'Lote'),
                  ),
                  const SizedBox(height: 14),
                  _CampoDeData(
                    key: const Key('campo-fabricacao'),
                    rotulo: 'Fabricação',
                    data: _fabricacao,
                    aoMudar: (d) => setState(() => _fabricacao = d),
                  ),
                  const SizedBox(height: 14),
                  _CampoDeData(
                    key: const Key('campo-validade'),
                    rotulo: 'Validade',
                    data: _validade,
                    aoMudar: (d) => setState(() => _validade = d),
                    validar: () => _fabricacao != null &&
                            _validade != null &&
                            _validade!.isBefore(_fabricacao!)
                        ? 'A validade não pode ser anterior à fabricação'
                        : null,
                  ),
                  const SizedBox(height: 28),
                  FilledButton(
                    onPressed: _salvando ? null : _salvar,
                    child: RotuloOuProgresso(
                      _editando ? 'Salvar alterações' : 'Cadastrar item',
                      ocupado: _salvando,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The picture of the item, which follows the name until someone picks one.
class _Imagem extends StatelessWidget {
  const _Imagem({
    required this.imagem,
    required this.nome,
    required this.aoTrocar,
  });

  final String imagem;
  final String nome;
  final VoidCallback aoTrocar;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: CenaFlutuante([
            ItemFlutuante(
              imagem,
              Alignment.center,
              nome: nome,
              tamanho: 136,
            ),
          ]),
        ),
        TextButton.icon(
          onPressed: aoTrocar,
          icon: const Icon(Icons.photo_library_outlined, size: 18),
          label: const Text('Trocar imagem'),
        ),
      ],
    );
  }
}

class _FolhaDeImagens extends StatelessWidget {
  const _FolhaDeImagens({required this.atual});

  final String atual;

  @override
  Widget build(BuildContext context) {
    final cores = context.cores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Escolha a imagem',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, ''),
                child: const Text('Automática'),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.extent(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            maxCrossAxisExtent: 112,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final MapEntry(key: chave, value: rotulo)
                  in Catalogo.imagens.entries)
                Semantics(
                  button: true,
                  label: rotulo,
                  selected: chave == atual,
                  child: Material(
                    color: chave == atual
                        ? cores.superficieAlta
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => Navigator.pop(context, chave),
                      child: Center(child: Foto(chave, tamanho: 80)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens a calendar when tapped. The date can be cleared.
class _CampoDeData extends StatelessWidget {
  const _CampoDeData({
    super.key,
    required this.rotulo,
    required this.data,
    required this.aoMudar,
    this.validar,
  });

  final String rotulo;
  final DateTime? data;
  final ValueChanged<DateTime?> aoMudar;
  final String? Function()? validar;

  Future<void> _escolher(BuildContext context) async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: data ?? hoje,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 20),
    );
    if (escolhida != null) aoMudar(escolhida);
  }

  @override
  Widget build(BuildContext context) {
    return FormField<DateTime>(
      validator: (_) => validar?.call(),
      builder: (campo) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _escolher(context),
          child: InputDecorator(
            isEmpty: data == null,
            decoration: InputDecoration(
              labelText: rotulo,
              errorText: campo.errorText,
              suffixIcon: data == null
                  ? const Icon(Icons.calendar_today_outlined)
                  : IconButton(
                      tooltip: 'Limpar data',
                      icon: const Icon(Icons.close),
                      onPressed: () => aoMudar(null),
                    ),
            ),
            child: data == null
                ? null
                : Text(
                    formatarData(data!),
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
          ),
        ),
      ),
    );
  }
}
