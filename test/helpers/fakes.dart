import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/produto.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/repositories/auth_repository.dart';
import 'package:inventory_management/repositories/product_repository.dart';
import 'package:inventory_management/repositories/user_repository.dart';

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.validEmail = 'ana@example.com',
    this.validPassword = 'secret1',
    this.userId = 'u1',
  });

  final String validEmail;
  final String validPassword;
  final String userId;

  bool signedOut = false;
  String? registeredEmail;

  @override
  Future<String> signIn({
    required String email,
    required String password,
  }) async {
    if (email == validEmail && password == validPassword) return userId;
    throw const AuthException(AuthFailure.invalidCredentials);
  }

  @override
  Future<String> register({
    required String email,
    required String password,
  }) async {
    if (email == 'taken@example.com') {
      throw const AuthException(AuthFailure.emailInUse);
    }
    registeredEmail = email;
    return 'new-user';
  }

  @override
  Future<void> signOut() async => signedOut = true;
}

class InMemoryUserRepository implements UserRepository {
  InMemoryUserRepository([Iterable<AppUser> users = const []]) {
    for (final user in users) {
      _users[user.id] = user;
    }
  }

  final Map<String, AppUser> _users = {};

  @override
  Future<AppUser?> getById(String id) async => _users[id];

  @override
  Stream<List<AppUser>> watchManageable() {
    return Stream.value(
      _users.values
          .where(
            (u) => u.role == UserRole.pending || u.role == UserRole.employee,
          )
          .toList(),
    );
  }

  @override
  Future<void> create(AppUser user) async => _users[user.id] = user;

  @override
  Future<void> updateRole(String userId, UserRole role) async {
    _users[userId] = _users[userId]!.copyWith(role: role);
  }
}

class InMemoryProductRepository implements ProductRepository {
  InMemoryProductRepository([Iterable<Produto> products = const []])
      : items = List.of(products);

  final List<Produto> items;

  @override
  Stream<List<Produto>> watchAll() => Stream.value(List.of(items));

  @override
  Future<void> add(Produto produto) async => items.add(produto);
}
