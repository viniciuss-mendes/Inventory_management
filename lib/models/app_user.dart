import 'user_role.dart';

/// A person who can sign in to the app.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  /// Builds a user from a Firestore document.
  factory AppUser.fromMap(String id, Map<String, dynamic> map) {
    return AppUser(
      id: id,
      name: (map['nome'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      role: UserRole.fromLabel(map['role'] as String?),
    );
  }

  final String id;
  final String name;
  final String email;
  final UserRole role;

  /// Fields stored in Firestore. The id is the document id, not a field.
  Map<String, dynamic> toMap() => {
        'nome': name,
        'email': email,
        'role': role.label,
      };

  AppUser copyWith({UserRole? role}) {
    return AppUser(id: id, name: name, email: email, role: role ?? this.role);
  }
}
