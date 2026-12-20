/// Something to buy, on the list that everyone in a space shares.
class ItemDaLista {
  const ItemDaLista({
    required this.id,
    required this.nome,
    this.quantidade = 1,
    this.produtoId,
    this.comprado = false,
    this.autorNome = '',
  });

  final String id;
  final String nome;
  final int quantidade;

  /// The product to restock. Null for something that is not registered yet.
  final String? produtoId;
  final bool comprado;
  final String autorNome;

  ItemDaLista copyWith({String? id, bool? comprado}) => ItemDaLista(
        id: id ?? this.id,
        nome: nome,
        quantidade: quantidade,
        produtoId: produtoId,
        comprado: comprado ?? this.comprado,
        autorNome: autorNome,
      );
}
