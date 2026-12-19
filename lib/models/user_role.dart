/// Access level of a user.
///
/// The [label] is the value stored in the `role` field of the `users`
/// collection in Firestore, so existing documents keep working.
enum UserRole {
  pending('Aguardando permissão'),
  employee('Funcionário'),
  admin('Administrador');

  const UserRole(this.label);

  final String label;

  /// Parses a stored value. Unknown or missing values are treated as
  /// [UserRole.pending], the role with the fewest privileges.
  static UserRole fromLabel(String? label) {
    return UserRole.values.firstWhere(
      (role) => role.label == label,
      orElse: () => UserRole.pending,
    );
  }

  bool get canManageStock =>
      this == UserRole.employee || this == UserRole.admin;

  bool get canManageUsers => this == UserRole.admin;
}
