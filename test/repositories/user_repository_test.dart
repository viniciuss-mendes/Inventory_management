import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/repositories/user_repository.dart';

import '../helpers/fakes.dart';

void main() {
  late FirestoreUserRepository usuarios;

  setUp(
    () =>
        usuarios = FirestoreUserRepository(firestore: FakeFirebaseFirestore()),
  );

  test('an account starts without a profile', () async {
    expect(await usuarios.watchById('missing').first, isNull);
  });

  test('a profile is read back as it was created', () async {
    await usuarios.create(ana);
    await pumpEventQueue();

    final lido = await usuarios.watchById('u1').first;
    expect(lido?.name, 'Ana Lima');
    expect(lido?.email, 'ana@example.com');
  });
}
