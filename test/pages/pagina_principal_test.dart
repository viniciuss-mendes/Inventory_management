import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_login.dart';
import 'package:inventory_management/pages/pagina_principal.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

InMemoryUserRepository _usersWith(UserRole role) {
  return InMemoryUserRepository([
    AppUser(id: 'u1', name: 'Ana', email: 'ana@example.com', role: role),
  ]);
}

void main() {
  const noPermission = 'Você não tem permissão para visualizar essa página';

  testWidgets('pending users see no actions', (tester) async {
    await pumpApp(
      tester,
      const PaginaPrincipal(loggedUserId: 'u1'),
      users: _usersWith(UserRole.pending),
    );

    expect(find.text(noPermission), findsOneWidget);
    expect(find.bySemanticsLabel('Estoque'), findsNothing);
  });

  testWidgets('unknown users see no actions', (tester) async {
    await pumpApp(
      tester,
      const PaginaPrincipal(loggedUserId: 'missing'),
    );

    expect(find.text(noPermission), findsOneWidget);
  });

  testWidgets('employees only manage stock', (tester) async {
    await pumpApp(
      tester,
      const PaginaPrincipal(loggedUserId: 'u1'),
      users: _usersWith(UserRole.employee),
    );

    expect(find.bySemanticsLabel('Estoque'), findsOneWidget);
    expect(find.bySemanticsLabel('Funcionários'), findsNothing);
  });

  testWidgets('admins manage stock and employees', (tester) async {
    await pumpApp(
      tester,
      const PaginaPrincipal(loggedUserId: 'u1'),
      users: _usersWith(UserRole.admin),
    );

    expect(find.bySemanticsLabel('Estoque'), findsOneWidget);
    expect(find.bySemanticsLabel('Funcionários'), findsOneWidget);
  });

  testWidgets('logging out signs out and returns to the login screen',
      (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(
      tester,
      const PaginaPrincipal(loggedUserId: 'u1'),
      auth: auth,
      users: _usersWith(UserRole.employee),
    );

    await tester.tap(find.byTooltip('Sair'));
    await tester.pumpAndSettle();

    expect(auth.signedOut, isTrue);
    expect(find.byType(PaginaLogin), findsOneWidget);
  });
}
