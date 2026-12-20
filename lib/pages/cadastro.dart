import 'package:material_ui/material_ui.dart';

import '../models/item_do_catalogo.dart';
import '../models/produto.dart';
import '../services/services.dart';
import '../services/sessao.dart';
import '../utils/codigo_de_barras.dart';
import 'aba_produtos.dart' show setoresDe;
import 'folha_do_codigo.dart';
import 'folha_do_item.dart';
import 'pagina_formulario_produto.dart';

/// The steps to store an item, shared by every screen that starts them.
class Cadastro {
  const Cadastro({required this.sessao, required this.produtos});

  final Sessao sessao;

  /// What is in the space right now.
  final List<Produto> Function() produtos;

  List<Produto> _comCodigo(CodigoLido lido) =>
      produtos().where((p) => mesmoCodigo(p.codigo, lido.codigo)).toList();

  /// Opens the camera and stores what is scanned, until someone stops.
  ///
  /// Completes with the label that has to be looked up by name, if any.
  /// [aoEncontrar] takes over the items that are already in the space.
  Future<CodigoLido?> escanear(
    BuildContext context, {
    void Function(List<Produto> itens)? aoEncontrar,
  }) async {
    while (context.mounted) {
      final codigo = await Services.read(context).escanear(context);
      if (codigo == null || !context.mounted) return null;
      final lido = CodigoLido.ler(codigo);
      final conhecidos = _comCodigo(lido);
      if (aoEncontrar != null && conhecidos.isNotEmpty) {
        aoEncontrar(conhecidos);
        return null;
      }
      final (:procurar, :continuar) = await comCodigo(context, lido);
      if (procurar) return lido;
      if (!continuar) return null;
    }
    return null;
  }

  /// Stores the product of a label that was already read.
  Future<({bool procurar, bool continuar})> comCodigo(
    BuildContext context,
    CodigoLido lido,
  ) async {
    const fim = (procurar: false, continuar: false);
    final conhecido = _comCodigo(lido).firstOrNull;
    final ItemDoCatalogo item;
    if (conhecido != null) {
      // Someone already said what it is, in this very space.
      item = ItemDoCatalogo(
        codigo: lido.codigo,
        nome: conhecido.nome,
        imagem: conhecido.imagem,
        unidade: conhecido.unidade,
      );
    } else {
      final resultado = await mostrarFolhaDoCodigo(
        context,
        catalogo: Services.read(context).catalogo,
        lido: lido,
      );
      switch (resultado) {
        case CodigoConhecido(item: final achado):
          item = achado;
        case ProcurarPeloNome():
          return (procurar: true, continuar: false);
        case CadastrarDoZero():
          if (context.mounted) await doZero(context, lido: lido);
          return fim;
        case null:
          return fim;
      }
    }
    if (!context.mounted) return fim;
    final proximo = await comItem(context, item, lido: lido);
    return (procurar: false, continuar: proximo);
  }

  /// Stores [item]. Completes with true to go on to the next one.
  Future<bool> comItem(
    BuildContext context,
    ItemDoCatalogo item, {
    CodigoLido? lido,
  }) async {
    final resultado = await mostrarFolhaDoItem(
      context,
      sessao: sessao,
      item: item,
      produtos: produtos(),
      lido: lido,
    );
    if (resultado?.fim == FimDoItem.completar && context.mounted) {
      await _abrirFormulario(context, resultado!.produto);
    }
    return resultado?.fim == FimDoItem.lerProximo;
  }

  Future<void> doZero(
    BuildContext context, {
    String nome = '',
    CodigoLido? lido,
  }) =>
      _abrirFormulario(
        context,
        Produto(
          nome: nome,
          quantidade: 0,
          setor: '',
          codigo: lido?.codigo ?? '',
          validade: lido?.validade,
          lote: int.tryParse(lido?.lote ?? ''),
        ),
      );

  Future<void> _abrirFormulario(BuildContext context, Produto modelo) =>
      Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => PaginaFormularioProduto(
            sessao: sessao,
            modelo: modelo,
            setores: setoresDe(produtos()),
          ),
        ),
      );
}
