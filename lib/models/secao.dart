import 'espaco.dart';

/// Part of a market. Tells where an item is usually kept, at home and in a
/// shop.
enum Secao {
  hortifruti('Frutas e verduras', 'Geladeira', 'Hortifruti', 'banana'),
  mercearia('Mercearia', 'Despensa', 'Mercearia', 'arroz'),
  padaria('Padaria', 'Despensa', 'Padaria', 'pao'),
  frios('Frios e laticínios', 'Geladeira', 'Frios', 'queijo'),
  carnes('Carnes', 'Freezer', 'Açougue', 'carne'),
  doces('Doces e lanches', 'Despensa', 'Mercearia', 'chocolate'),
  bebidas('Bebidas', 'Despensa', 'Bebidas', 'suco'),
  limpeza('Limpeza', 'Lavanderia', 'Limpeza', 'limpeza'),
  higiene('Higiene e bebê', 'Banheiro', 'Higiene', 'shampoo'),
  farmacia('Farmácia', 'Banheiro', 'Farmácia', 'remedio'),
  pet('Animais', 'Lavanderia', 'Pet', 'racao'),
  utilidades('Casa e ferramentas', 'Despensa', 'Utilidades', 'ferramenta');

  const Secao(this.label, this._naCasa, this._noNegocio, this.imagem);

  final String label;
  final String _naCasa;
  final String _noNegocio;

  /// Picture that stands for the section.
  final String imagem;

  String lugar(TipoDeEspaco tipo) => switch (tipo) {
        TipoDeEspaco.casa => _naCasa,
        TipoDeEspaco.negocio => _noNegocio,
      };
}
