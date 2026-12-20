import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/espaco.dart';
import 'sem_conexao_exception.dart';

/// Access to spaces, the people in them and the invitations to join.
abstract class EspacoRepository {
  /// The spaces that [uid] takes part in, in alphabetical order.
  ///
  /// Emits [SemConexaoException] while they cannot be loaded.
  Stream<List<Espaco>> watchDe(String uid);

  /// Creates a space owned by [dono] and returns its id.
  Future<String> criar({
    required String nome,
    required TipoDeEspaco tipo,
    required AppUser dono,
  });

  Future<void> renomear(Espaco espaco, String nome);

  Future<void> mudarPapel(Espaco espaco, String uid, Papel papel);

  /// Removes someone. People also use it to leave by themselves.
  Future<void> remover(Espaco espaco, String uid);

  /// Invites the owner of [email]. Throws [ConviteException].
  Future<Convite> convidar({
    required Espaco espaco,
    required String email,
    required Papel papel,
    required AppUser autor,
  });

  /// Open invitations of a space. Only for those who manage it.
  Stream<List<Convite>> watchConvites(String espacoId);

  /// Open invitations that [email] received, from any space.
  Stream<List<Convite>> watchConvitesPara(String email);

  /// Joins the space. Throws [ConviteException].
  Future<void> aceitar(Convite convite, AppUser usuario);

  /// Cancels an invitation that was sent, or declines one that was received.
  Future<void> descartar(Convite convite);
}

class FirestoreEspacoRepository implements EspacoRepository {
  FirestoreEspacoRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _espacos =>
      _firestore.collection('espacos');

  CollectionReference<Map<String, dynamic>> get _convites =>
      _firestore.collection('convites');

  @override
  Stream<List<Espaco>> watchDe(String uid) {
    return _espacos
        .where('membrosIds', arrayContains: uid)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) {
        throw const SemConexaoException();
      }
      return [for (final d in snapshot.docs) Espaco.fromMap(d.id, d.data())]
        ..sort((a, b) => a.nome.compareTo(b.nome));
    });
  }

  @override
  Future<String> criar({
    required String nome,
    required TipoDeEspaco tipo,
    required AppUser dono,
  }) async {
    final doc = _espacos.doc();
    // Transactions fail without a connection, instead of waiting for one.
    await _firestore.runTransaction((transaction) async {
      transaction.set(doc, {
        'nome': nome,
        'tipo': tipo.valor,
        'dono': dono.id,
        'admins': <String>[],
        'membrosIds': [dono.id],
        'membros': {dono.id: _dados(dono)},
        'criadoEm': FieldValue.serverTimestamp(),
      });
    });
    return doc.id;
  }

  @override
  Future<void> renomear(Espaco espaco, String nome) =>
      _atualizar(espaco.id, {'nome': nome});

  @override
  Future<void> mudarPapel(Espaco espaco, String uid, Papel papel) =>
      _atualizar(espaco.id, {
        'admins': papel == Papel.administrador
            ? FieldValue.arrayUnion([uid])
            : FieldValue.arrayRemove([uid]),
      });

  @override
  Future<void> remover(Espaco espaco, String uid) => _atualizar(espaco.id, {
        'membrosIds': FieldValue.arrayRemove([uid]),
        'admins': FieldValue.arrayRemove([uid]),
        'membros.$uid': FieldValue.delete(),
      });

  Future<void> _atualizar(String id, Map<String, Object> campos) {
    return _firestore.runTransaction((transaction) async {
      transaction.update(_espacos.doc(id), campos);
    });
  }

  @override
  Future<Convite> convidar({
    required Espaco espaco,
    required String email,
    required Papel papel,
    required AppUser autor,
  }) async {
    final destino = email.trim().toLowerCase();
    final abertos = await _convites
        .where('espacoId', isEqualTo: espaco.id)
        .get(const GetOptions(source: Source.server));
    conferirConvite(espaco, destino, abertos.docs.map(_paraConvite));

    final doc = _convites.doc();
    final convite = Convite(
      id: doc.id,
      espacoId: espaco.id,
      espacoNome: espaco.nome,
      tipo: espaco.tipo,
      email: destino,
      papel: papel,
      autorNome: autor.name,
      // A little less than the limit, in case this clock runs ahead.
      expiraEm: DateTime.now()
          .add(Convite.validade)
          .subtract(const Duration(minutes: 10)),
    );
    await _firestore.runTransaction((transaction) async {
      transaction.set(doc, {
        'espacoId': convite.espacoId,
        'espacoNome': convite.espacoNome,
        'tipo': convite.tipo.valor,
        'email': convite.email,
        'papel': convite.papel.valor,
        'autorNome': convite.autorNome,
        'expiraEm': Timestamp.fromDate(convite.expiraEm),
      });
    });
    return convite;
  }

  @override
  Stream<List<Convite>> watchConvites(String espacoId) =>
      _abertos(_convites.where('espacoId', isEqualTo: espacoId));

  @override
  Stream<List<Convite>> watchConvitesPara(String email) =>
      _abertos(_convites.where('email', isEqualTo: email.toLowerCase()));

  Stream<List<Convite>> _abertos(Query<Map<String, dynamic>> consulta) {
    return consulta.snapshots().map((snapshot) {
      final agora = DateTime.now();
      return snapshot.docs
          .map(_paraConvite)
          .where((c) => !c.expirou(agora))
          .toList()
        ..sort((a, b) => a.expiraEm.compareTo(b.expiraEm));
    });
  }

  @override
  Future<void> aceitar(Convite convite, AppUser usuario) async {
    final administrador = convite.papel == Papel.administrador;
    try {
      // The space cannot be read before joining it, so nothing is read here:
      // the security rules compare this write with the invitation.
      await _firestore.runTransaction((transaction) async {
        transaction
          ..update(_espacos.doc(convite.espacoId), {
            'membrosIds': FieldValue.arrayUnion([usuario.id]),
            'membros.${usuario.id}': {
              ..._dados(usuario),
              'convite': convite.id,
            },
            if (administrador) 'admins': FieldValue.arrayUnion([usuario.id]),
          })
          ..delete(_convites.doc(convite.id));
      });
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') {
        throw const ConviteException(FalhaDeConvite.expirado);
      }
      rethrow;
    }
  }

  @override
  Future<void> descartar(Convite convite) {
    return _firestore.runTransaction((transaction) async {
      transaction.delete(_convites.doc(convite.id));
    });
  }

  static Map<String, Object> _dados(AppUser usuario) =>
      {'nome': usuario.name, 'email': usuario.email.toLowerCase()};

  static Convite _paraConvite(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Convite(
      id: doc.id,
      espacoId: (data['espacoId'] as String?) ?? '',
      espacoNome: (data['espacoNome'] as String?) ?? '',
      tipo: TipoDeEspaco.fromValor(data['tipo'] as String?),
      email: (data['email'] as String?) ?? '',
      papel: Papel.fromValor(data['papel'] as String?),
      autorNome: (data['autorNome'] as String?) ?? '',
      expiraEm: (data['expiraEm'] as Timestamp?)?.toDate() ?? DateTime(2000),
    );
  }
}

/// Throws when inviting [email] to [espaco] would not make sense.
void conferirConvite(Espaco espaco, String email, Iterable<Convite> abertos) {
  if (espaco.membros.any((m) => m.email.toLowerCase() == email)) {
    throw const ConviteException(FalhaDeConvite.jaParticipa);
  }
  final agora = DateTime.now();
  final validos = abertos.where((c) => !c.expirou(agora)).toList();
  if (validos.any((c) => c.email == email)) {
    throw const ConviteException(FalhaDeConvite.jaConvidado);
  }
  if (espaco.membros.length + validos.length >= Espaco.limiteDeMembros) {
    throw const ConviteException(FalhaDeConvite.cheio);
  }
}
