import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/item_da_lista.dart';

/// Access to the shopping list of a space.
abstract class ListaRepository {
  /// In the order the items were added.
  Stream<List<ItemDaLista>> watch();

  /// Adds several items at once. Their ids and authors are filled in here.
  Future<void> adicionar(List<ItemDaLista> itens, {required AppUser autor});

  Future<void> marcar(String id, {required bool comprado});

  Future<void> remover(String id);
}

class FirestoreListaRepository implements ListaRepository {
  FirestoreListaRepository(String espacoId, {FirebaseFirestore? firestore})
      : _lista = (firestore ?? FirebaseFirestore.instance)
            .collection('espacos')
            .doc(espacoId)
            .collection('lista');

  final CollectionReference<Map<String, dynamic>> _lista;

  @override
  Stream<List<ItemDaLista>> watch() {
    return _lista.orderBy('criadoEm').snapshots().map(
          (snapshot) => [
            for (final doc in snapshot.docs)
              ItemDaLista(
                id: doc.id,
                nome: (doc.data()['nome'] as String?) ?? '',
                quantidade: (doc.data()['quantidade'] as num?)?.toInt() ?? 1,
                produtoId: doc.data()['produtoId'] as String?,
                comprado: doc.data()['comprado'] == true,
                autorNome: (doc.data()['autorNome'] as String?) ?? '',
              ),
          ],
        );
  }

  @override
  Future<void> adicionar(List<ItemDaLista> itens, {required AppUser autor}) {
    return _lista.firestore.runTransaction((transaction) async {
      for (final item in itens) {
        transaction.set(_lista.doc(), {
          'nome': item.nome,
          'quantidade': item.quantidade,
          if (item.produtoId != null) 'produtoId': item.produtoId,
          'comprado': false,
          'autorNome': autor.name,
          'criadoEm': FieldValue.serverTimestamp(),
        });
      }
    });
  }

  /// Not a transaction, so it also works in a shop with a bad signal: it is
  /// sent as soon as there is a connection.
  @override
  Future<void> marcar(String id, {required bool comprado}) =>
      _lista.doc(id).update({'comprado': comprado});

  @override
  Future<void> remover(String id) => _lista.doc(id).delete();
}
