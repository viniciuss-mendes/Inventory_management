import 'app_user.dart';

/// What a space keeps track of. It changes the words on the screens and the
/// reasons offered for each stock change, never the data behind them.
enum TipoDeEspaco {
  casa('casa', 'Casa', diasDeAviso: 7),
  negocio('negocio', 'Negócio', diasDeAviso: 30);

  const TipoDeEspaco(this.valor, this.label, {required this.diasDeAviso});

  /// Stored in Firestore.
  final String valor;
  final String label;

  /// How far ahead expiry dates are flagged. Fresh food would always be flagged
  /// at home with the notice that a shop needs.
  final int diasDeAviso;

  static TipoDeEspaco fromValor(String? valor) =>
      values.firstWhere((t) => t.valor == valor, orElse: () => negocio);
}

/// What a person can do in a space.
enum Papel {
  dono('dono', 'Titular', 'Tem acesso a tudo e não pode ser removido'),
  administrador(
    'admin',
    'Administrador',
    'Gerencia itens, convida e remove pessoas',
  ),
  participante(
    'participante',
    'Participante',
    'Consulta, cadastra e movimenta itens',
  );

  const Papel(this.valor, this.label, this.descricao);

  /// Stored in Firestore.
  final String valor;
  final String label;
  final String descricao;

  /// Unknown values get the role with the fewest privileges.
  static Papel fromValor(String? valor) =>
      values.firstWhere((p) => p.valor == valor, orElse: () => participante);

  /// Invites and removes people, and deletes items.
  bool get podeGerir => this != participante;
}

/// Someone who shares a space.
class Membro {
  const Membro({
    required this.id,
    required this.nome,
    required this.email,
    required this.papel,
  });

  final String id;
  final String nome;
  final String email;
  final Papel papel;
}

/// A stock shared by everyone in [membros]: a home, a shop, a storeroom.
class Espaco {
  const Espaco({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.membros,
  });

  /// Builds a space from a Firestore document.
  factory Espaco.fromMap(String id, Map<String, dynamic> map) {
    final dono = map['dono'];
    final admins = (map['admins'] as List?) ?? const [];
    final membros = (map['membros'] as Map?) ?? const {};
    return Espaco(
      id: id,
      nome: (map['nome'] as String?) ?? '',
      tipo: TipoDeEspaco.fromValor(map['tipo'] as String?),
      membros: [
        for (final MapEntry(key: uid, value: dados) in membros.entries)
          Membro(
            id: '$uid',
            nome: ((dados as Map)['nome'] as String?) ?? '',
            email: (dados['email'] as String?) ?? '',
            papel: uid == dono
                ? Papel.dono
                : admins.contains(uid)
                    ? Papel.administrador
                    : Papel.participante,
          ),
      ]..sort(_porPapel),
    );
  }

  /// Longest name that the Firestore rules accept.
  static const limiteDoNome = 60;

  /// Most people that can share a space.
  static const limiteDeMembros = 30;

  final String id;
  final String nome;
  final TipoDeEspaco tipo;

  /// The owner first, then administrators, then everyone else.
  final List<Membro> membros;

  Membro? membro(String uid) => membros.where((m) => m.id == uid).firstOrNull;

  Espaco copyWith({String? nome, List<Membro>? membros}) => Espaco(
        id: id,
        nome: nome ?? this.nome,
        tipo: tipo,
        membros:
            membros == null ? this.membros : ([...membros]..sort(_porPapel)),
      );

  static int _porPapel(Membro a, Membro b) {
    final papel = a.papel.index.compareTo(b.papel.index);
    return papel != 0 ? papel : a.nome.compareTo(b.nome);
  }
}

/// An invitation to share a space. Only the owner of [email] can accept it.
class Convite {
  const Convite({
    required this.id,
    required this.espacoId,
    required this.espacoNome,
    required this.tipo,
    required this.email,
    required this.papel,
    required this.autorNome,
    required this.expiraEm,
  });

  static const validade = Duration(days: 7);

  final String id;
  final String espacoId;
  final String espacoNome;
  final TipoDeEspaco tipo;

  /// Always in lowercase.
  final String email;
  final Papel papel;
  final String autorNome;
  final DateTime expiraEm;

  bool expirou(DateTime agora) => !agora.isBefore(expiraEm);
}

/// Why an invitation could not be created or accepted.
enum FalhaDeConvite {
  jaParticipa('Esta pessoa já participa.'),
  jaConvidado('Já existe um convite aberto para este e-mail.'),
  expirado('Este convite não vale mais. Peça um novo.'),
  cheio('Este espaço já tem o máximo de pessoas.');

  const FalhaDeConvite(this.mensagem);

  final String mensagem;
}

class ConviteException implements Exception {
  const ConviteException(this.falha);

  final FalhaDeConvite falha;
}

/// Turns an account into a member with a given role.
extension ComoMembro on AppUser {
  Membro comoMembro(Papel papel) =>
      Membro(id: id, nome: name, email: email, papel: papel);
}
