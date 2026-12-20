import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../utils/formatos.dart';
import '../utils/valores.dart';
import '../widgets/estados.dart';
import '../widgets/itens.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

/// Creates a product, or edits [produto] when one is given.
///
/// The quantity is only asked on creation. After that it changes through stock
/// movements, which keep the history complete.
class PaginaFormularioProduto extends StatefulWidget {
  const PaginaFormularioProduto({
    super.key,
    required this.usuario,
    this.produto,
    this.codigo = '',
    this.setores = const [],
  });

  final AppUser usuario;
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
    );

    final produtos = Services.read(context).products;
    setState(() => _salvando = true);
    try {
      if (_editando) {
        await produtos.update(produto);
      } else {
        await produtos.add(produto, autor: widget.usuario);
      }
      if (!mounted) return;
      mostrarAviso(
        context,
        _editando ? 'Alterações salvas' : 'Produto cadastrado',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar produto' : 'Novo produto'),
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
                    decoration: const InputDecoration(labelText: 'Setor *'),
                    validator: _obrigatorio('Digite o setor'),
                  ),
                  if (widget.setores.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        children: [
                          for (final s in widget.setores.take(6))
                            ActionChip(
                              label: Text(s),
                              onPressed: () => _setor.text = s,
                            ),
                        ],
                      ),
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
                        labelText: 'Quantidade em estoque *',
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
                      labelText: 'Estoque mínimo',
                      helperText: 'Avisamos quando chegar a essa quantidade',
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
                      _editando ? 'Salvar alterações' : 'Cadastrar produto',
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
          borderRadius: BorderRadius.circular(14),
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
