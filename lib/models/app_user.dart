/// A person who can sign in to the app.
class AppUser {
  const AppUser({required this.id, required this.name, required this.email});

  /// Builds a user from a Firestore document.
  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      id: id,
      name: (map['nome'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
    );
  }

  final String id;
  final String name;
  final String email;

  String get primeiroNome => name.trim().split(RegExp(r'\s+')).first;

  /// Fields stored in Firestore. The id is the document id, not a field.
  Map<String, dynamic> toMap() => {'nome': name, 'email': email};
}
