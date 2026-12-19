import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../models/produto.dart';
import '../services/services.dart';
import '../widgets/message_dialog.dart';

class PaginaAdicionarProduto extends StatefulWidget {
  const PaginaAdicionarProduto({super.key});

  @override
  State<PaginaAdicionarProduto> createState() => _PaginaAdicionarProdutoState();
}

class _PaginaAdicionarProdutoState extends State<PaginaAdicionarProduto> {
  static final _formatoData = DateFormat('dd/MM/yyyy');

  final _controllerNome = TextEditingController();
  final _controllerSetor = TextEditingController();
  final _controllerLote = TextEditingController();
  final _controllerQuantidade = TextEditingController();
  final _controllerFabricacao = TextEditingController();
  final _controllerValidade = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  DateTime? _fabricacao;
  DateTime? _validade;
  bool _salvando = false;

  @override
  void dispose() {
    _controllerNome.dispose();
    _controllerSetor.dispose();
    _controllerLote.dispose();
    _controllerQuantidade.dispose();
    _controllerFabricacao.dispose();
    _controllerValidade.dispose();
    super.dispose();
  }

  Future<void> _escolherData({
    required TextEditingController controller,
    required DateTime? atual,
    required void Function(DateTime) aoEscolher,
  }) async {
    final hoje = DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: atual ?? hoje,
      firstDate: DateTime(2000),
      lastDate: DateTime(hoje.year + 20),
    );
    if (escolhida == null) return;
    setState(() {
      aoEscolher(escolhida);
      controller.text = _formatoData.format(escolhida);
    });
  }

  Future<void> _adicionar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;

    final produto = Produto(
      nome: _controllerNome.text.trim(),
      setor: _controllerSetor.text.trim(),
      lote: int.parse(_controllerLote.text),
      quantidade: int.parse(_controllerQuantidade.text),
      fabricacao: _fabricacao!,
      validade: _validade!,
    );

    final services = Services.of(context);
    final navigator = Navigator.of(context);
    setState(() => _salvando = true);

    try {
      await services.products.add(produto);
      if (!mounted) return;
      await showMessageDialog(context, title: 'Registro efetuado');
      navigator.pop();
    } catch (_) {
      if (!mounted) return;
      await showMessageDialog(
        context,
        title: 'Erro!',
        message: 'Não foi possível salvar o produto. Tente novamente.',
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  String? _obrigatorio(String? value, String mensagem) {
    return (value == null || value.trim().isEmpty) ? mensagem : null;
  }

  @override
  Widget build(BuildContext context) {
    const estilo = TextStyle(fontSize: 20, color: Colors.black);

    return Scaffold(
      appBar: AppBar(title: const Text('Adicionar um Produto')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              key: const Key('campo-nome'),
              style: estilo,
              decoration: const InputDecoration(labelText: 'Nome:'),
              controller: _controllerNome,
              validator: (v) => _obrigatorio(v, 'Digite o nome'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: const Key('campo-setor'),
              style: estilo,
              decoration: const InputDecoration(labelText: 'Setor:'),
              controller: _controllerSetor,
              validator: (v) => _obrigatorio(v, 'Digite o setor do produto'),
            ),
            const SizedBox(height: 10),
            TextFormField(
              key: const Key('campo-lote'),
              style: estilo,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Lote:'),
              controller: _controllerLote,
              validator: (v) => _obrigatorio(v, 'Digite o lote do produto'),
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('campo-quantidade'),
              style: estilo,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Quantidade:'),
              controller: _controllerQuantidade,
              validator: (v) =>
                  _obrigatorio(v, 'Digite a quantidade do produto'),
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('campo-fabricacao'),
              style: estilo,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Fabricação:',
                suffixIcon: Icon(Icons.calendar_today),
              ),
              controller: _controllerFabricacao,
              onTap: () => _escolherData(
                controller: _controllerFabricacao,
                atual: _fabricacao,
                aoEscolher: (d) => _fabricacao = d,
              ),
              validator: (v) => _obrigatorio(v, 'Informe a data de fabricação'),
            ),
            const SizedBox(height: 20),
            TextFormField(
              key: const Key('campo-validade'),
              style: estilo,
              readOnly: true,
              decoration: const InputDecoration(
                labelText: 'Validade:',
                suffixIcon: Icon(Icons.calendar_today),
              ),
              controller: _controllerValidade,
              onTap: () => _escolherData(
                controller: _controllerValidade,
                atual: _validade,
                aoEscolher: (d) => _validade = d,
              ),
              validator: (v) {
                final faltando = _obrigatorio(v, 'Informe a data de validade');
                if (faltando != null) return faltando;
                if (_fabricacao != null &&
                    _validade != null &&
                    _validade!.isBefore(_fabricacao!)) {
                  return 'A validade não pode ser anterior à fabricação';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            Center(
              child: ElevatedButton(
                onPressed: _salvando ? null : _adicionar,
                child: const Text('Adicionar', style: TextStyle(fontSize: 20)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
