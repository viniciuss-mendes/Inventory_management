import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/produto.dart';
import '../services/services.dart';
import 'pagina_adicionar_produto.dart';

class PaginaEstoque extends StatefulWidget {
  const PaginaEstoque({super.key});

  @override
  State<PaginaEstoque> createState() => _PaginaEstoqueState();
}

class _PaginaEstoqueState extends State<PaginaEstoque> {
  late final Stream<List<Produto>> _produtos;

  @override
  void initState() {
    super.initState();
    _produtos = Services.read(context).products.watchAll();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Estoque'), centerTitle: true),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Adicionar produto',
        child: const Icon(Icons.add),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PaginaAdicionarProduto()),
          );
        },
      ),
      body: StreamBuilder<List<Produto>>(
        stream: _produtos,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Erro: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final produtos = snapshot.data!;
          if (produtos.isEmpty) {
            return const Center(child: Text('Nada por aqui ainda'));
          }

          return ListView.builder(
            itemCount: produtos.length,
            itemBuilder: (context, i) => _ProdutoCard(produto: produtos[i]),
          );
        },
      ),
    );
  }
}

class _ProdutoCard extends StatelessWidget {
  const _ProdutoCard({required this.produto});

  final Produto produto;

  static final _data = DateFormat('dd/MM/yyyy');

  @override
  Widget build(BuildContext context) {
    final vencido = produto.isExpired(DateTime.now());
    const small = TextStyle(fontSize: 12);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Nome: ', style: small),
                Text('Setor: ', style: small),
                Text('Lote: ', style: small),
                Text('Quantidade: ', style: small),
                Text('Fabricação: ', style: small),
                Text('Validade: ', style: small),
              ],
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(produto.nome, style: small),
                Text(produto.setor, style: small),
                Text('${produto.lote}', style: small),
                Text('${produto.quantidade}', style: small),
                Text(_data.format(produto.fabricacao), style: small),
                Text(
                  vencido
                      ? '${_data.format(produto.validade)} (vencido)'
                      : _data.format(produto.validade),
                  style: vencido ? small.copyWith(color: Colors.red) : small,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
