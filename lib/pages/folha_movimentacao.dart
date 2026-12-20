import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/movimentacao.dart';
import '../models/produto.dart';
import '../services/sessao.dart';
import '../theme/app_theme.dart';
import '../utils/formatos.dart';
import '../widgets/estados.dart';
import '../widgets/layout_autenticacao.dart' show RotuloOuProgresso;

/// Opens the form that records an entry, an exit or a physical count.
Future<void> mostrarFolhaDeMovimentacao(
  BuildContext context, {
  required Produto produto,
  required Sessao sessao,
  required TipoMovimentacao tipo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _FolhaMovimentacao(produto: produto, sessao: sessao, tipo: tipo),
  );
}

class _FolhaMovimentacao extends StatefulWidget {
  const _FolhaMovimentacao({
    required this.produto,
    required this.sessao,
    required this.tipo,
  });

  final Produto produto;
  final Sessao sessao;
  final TipoMovimentacao tipo;

  @override
  State<_FolhaMovimentacao> createState() => _FolhaMovimentacaoState();
}

class _FolhaMovimentacaoState extends State<_FolhaMovimentacao> {
  late final _quantidade = TextEditingController(
    text: widget.tipo == TipoMovimentacao.ajuste
        ? '${widget.produto.quantidade}'
        : '1',
  );
  late String _motivo = _motivos.first;
  bool _salvando = false;
  String? _erro;

  List<String> get _motivos => widget.sessao.vocabulario.motivos(widget.tipo);

  int? get _informado => int.tryParse(_quantidade.text);

  /// Stock after confirming, or null while the quantity is not valid.
  int? get _saldo {
    final informado = _informado;
    if (informado == null) return null;
    if (informado == 0 && widget.tipo != TipoMovimentacao.ajuste) return null;
    try {
      return widget.produto.quantidade +
          Movimentacao.calcularVariacao(
            tipo: widget.tipo,
            atual: widget.produto.quantidade,
            informado: informado,
          );
    } on EstoqueInsuficienteException {
      return null;
    }
  }

  @override
  void dispose() {
    _quantidade.dispose();
    super.dispose();
  }

  void _somar(int passo) {
    final novo = (_informado ?? 0) + passo;
    if (novo < 0) return;
    setState(() => _quantidade.text = '$novo');
  }

  Future<void> _confirmar() async {
    if (_salvando || _saldo == null) return;
    setState(() {
      _salvando = true;
      _erro = null;
    });
    try {
      await widget.sessao.estoque.move(
        produtoId: widget.produto.id!,
        tipo: widget.tipo,
        quantidade: _informado!,
        motivo: _motivo,
        autor: widget.sessao.usuario,
      );
      if (!mounted) return;
      mostrarAviso(context, 'Quantidade atualizada');
      Navigator.pop(context);
    } on EstoqueInsuficienteException catch (e) {
      // Someone else moved this product while the form was open.
      _falhar('Só há ${e.disponivel} ${widget.produto.unidade.sigla}.');
    } on ProdutoInexistenteException {
      _falhar('Este item foi excluído.');
    } on Exception {
      _falhar('Não foi possível registrar. Verifique sua conexão.');
    }
  }

  void _falhar(String mensagem) {
    if (!mounted) return;
    setState(() {
      _salvando = false;
      _erro = mensagem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final saldo = _saldo;
    final contagem = widget.tipo == TipoMovimentacao.ajuste;
    final excedeu = widget.tipo == TipoMovimentacao.saida &&
        (_informado ?? 0) > widget.produto.quantidade;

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
          Text(
            widget.sessao.vocabulario.acao(widget.tipo),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(widget.produto.nome, style: context.textoSuave),
          const SizedBox(height: 20),
          Row(
            spacing: 12,
            children: [
              IconButton.filledTonal(
                tooltip: 'Diminuir',
                onPressed: () => _somar(-1),
                icon: const Icon(Icons.remove),
              ),
              Expanded(
                child: TextField(
                  key: const Key('campo-movimentacao'),
                  controller: _quantidade,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(9),
                  ],
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    fontFamily: fonteDeTitulo,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: InputDecoration(
                    labelText: contagem ? 'Quantidade contada' : 'Quantidade',
                    errorText:
                        excedeu ? 'Só há ${widget.produto.quantidade}' : null,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Aumentar',
                onPressed: () => _somar(1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text('Motivo', style: context.textoSuave),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in _motivos)
                ChoiceChip(
                  label: Text(m),
                  selected: m == _motivo,
                  onSelected: (_) => setState(() => _motivo = m),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            saldo == null
                ? 'Informe a quantidade'
                : 'De ${formatarNumero(widget.produto.quantidade)} para '
                    '${formatarNumero(saldo)} ${widget.produto.unidade.sigla}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          if (_erro case final erro?) ...[
            const SizedBox(height: 12),
            Text(
              erro,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.cores.critico),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: saldo == null || _salvando ? null : _confirmar,
            child: RotuloOuProgresso('Confirmar', ocupado: _salvando),
          ),
        ],
      ),
    );
  }
}
