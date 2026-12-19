import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/produto.dart';

/// Access to the stock. Screens depend on this interface, not on Firestore,
/// which keeps them easy to test.
abstract class ProductRepository {
  Stream<List<Produto>> watchAll();

  Future<void> add(Produto produto);
}

class FirestoreProductRepository implements ProductRepository {
  FirestoreProductRepository({FirebaseFirestore? firestore})
      : _collection =
            (firestore ?? FirebaseFirestore.instance).collection('estoque');

  final CollectionReference<Map<String, dynamic>> _collection;

  @override
  Stream<List<Produto>> watchAll() {
    return _collection.snapshots().map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => Produto.fromMap(
                  doc.id,
                  doc.data(),
                  toDate: _timestampToDate,
                ),
              )
              .toList(),
        );
  }

  @override
  Future<void> add(Produto produto) {
    return _collection.add({
      'nome': produto.nome,
      'setor': produto.setor,
      'lote': produto.lote,
      'quantidade': produto.quantidade,
      'fabricacao': Timestamp.fromDate(produto.fabricacao),
      'validade': Timestamp.fromDate(produto.validade),
    });
  }

  static DateTime _timestampToDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
