import 'package:material_ui/material_ui.dart';

import '../models/item_do_catalogo.dart';
import '../repositories/catalogo_repository.dart';
import '../theme/app_theme.dart';
import '../utils/codigo_de_barras.dart';

/// What to do about a barcode.
sealed class ResultadoDoCodigo {}

class CodigoConhecido extends ResultadoDoCodigo {
  CodigoConhecido(this.item);

  final ItemDoCatalogo item;
}

class ProcurarPeloNome extends ResultadoDoCodigo {}

class CadastrarDoZero extends ResultadoDoCodigo {}

/// Looks a barcode up. When nobody knows it, asks how to go on.
Future<ResultadoDoCodigo?> mostrarFolhaDoCodigo(
  BuildContext context, {
  required CatalogoRepository catalogo,
  required CodigoLido lido,
}) {
  return showModalBottomSheet<ResultadoDoCodigo>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FolhaDoCodigo(catalogo: catalogo, lido: lido),
  );
}

class _FolhaDoCodigo extends StatefulWidget {
  const _FolhaDoCodigo({required this.catalogo, required this.lido});

  final CatalogoRepository catalogo;
  final CodigoLido lido;

  @override
  State<_FolhaDoCodigo> createState() => _FolhaDoCodigoState();
}

class _FolhaDoCodigoState extends State<_FolhaDoCodigo> {
  /// Labels of a single shop, and codes that are not a barcode, mean nothing
  /// to anyone else.
  late bool _procurando = widget.lido.gtin.isNotEmpty && !widget.lido.interno;
  bool _semConexao = false;

  @override
  void initState() {
    super.initState();
    if (_procurando) _procurar();
  }

  Future<void> _procurar() async {
    try {
      final item = await widget.catalogo.porCodigo(widget.lido.gtin);
      if (!mounted) return;
      if (item != null) {
        Navigator.pop(context, CodigoConhecido(item));
        return;
      }
      setState(() => _procurando = false);
    } on Exception {
      if (!mounted) return;
      setState(() {
        _procurando = false;
        _semConexao = true;
      });
    }
  }

  void _tentarDeNovo() {
    setState(() {
      _procurando = true;
      _semConexao = false;
    });
    _procurar();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: _procurando ? _busca() : _decisao(),
      ),
    );
  }

  List<Widget> _busca() => [
        const Center(child: CircularProgressIndicator()),
        const SizedBox(height: 20),
        Text(
          'Procurando ${widget.lido.codigo}…',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
      ];

  List<Widget> _decisao() {
    void procurar() => Navigator.pop(context, ProcurarPeloNome());
    const rotulo = Text('Procurar pelo nome');
    return [
      Text(
        _semConexao ? 'Não deu para consultar' : 'Este código é novo por aqui',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 4),
      Text(
        widget.lido.codigo,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: context.textoSuave,
      ),
      const SizedBox(height: 12),
      Text(
        _semConexao
            ? 'O código não está no catálogo do app, e a consulta pela '
                'internet falhou.'
            : 'Diga qual é o produto uma vez. Na próxima leitura, ele já '
                'aparece.',
      ),
      const SizedBox(height: 20),
      if (_semConexao) ...[
        FilledButton(
          onPressed: _tentarDeNovo,
          child: const Text('Tentar de novo'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: procurar, child: rotulo),
      ] else
        FilledButton(onPressed: procurar, child: rotulo),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: () => Navigator.pop(context, CadastrarDoZero()),
        child: const Text('Cadastrar do zero'),
      ),
    ];
  }
}
