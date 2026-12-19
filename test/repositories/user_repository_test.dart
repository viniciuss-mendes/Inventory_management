import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/repositories/user_repository.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late FirestoreUserRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = FirestoreUserRepository(firestore: firestore);
  });

  const ana = AppUser(
    id: 'u1',
    name: 'Ana',
    email: 'ana@example.com',
    role: UserRole.pending,
  );

  test('getById returns null for an unknown user', () async {
    expect(await repository.getById('missing'), isNull);
  });

  test('create then getById round-trips a user', () async {
    await repository.create(ana);

    final loaded = await repository.getById('u1');

    expect(loaded?.name, 'Ana');
    expect(loaded?.email, 'ana@example.com');
    expect(loaded?.role, UserRole.pending);
  });

  test('updateRole persists the new role', () async {
    await repository.create(ana);

    await repository.updateRole('u1', UserRole.employee);

    expect((await repository.getById('u1'))?.role, UserRole.employee);
  });

  test('watchManageable lists pending users and employees, not admins',
      () async {
    await repository.create(ana);
    await repository
        .create(ana.copyWith(role: UserRole.employee).toSaved('u2'));
    await repository.create(ana.copyWith(role: UserRole.admin).toSaved('u3'));

    final users = await repository.watchManageable().first;

    expect(users.map((u) => u.id), unorderedEquals(['u1', 'u2']));
  });
}

extension on AppUser {
  AppUser toSaved(String newId) =>
      AppUser(id: newId, name: name, email: email, role: role);
}
