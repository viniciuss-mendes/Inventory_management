import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_login.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  testWidgets('shows validation errors when the form is empty', (tester) async {
    await pumpApp(tester, const PaginaLogin());

    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.text('Nenhum email fornecido'), findsOneWidget);
    expect(find.text('Nenhuma senha fornecida'), findsOneWidget);
  });

  testWidgets('shows an error dialog for wrong credentials', (tester) async {
    await pumpApp(tester, const PaginaLogin());

    await tester.enterText(
      find.byKey(const Key('campo-email')),
      'ana@example.com',
    );
    await tester.enterText(find.byKey(const Key('campo-senha')), 'wrong');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(
      find.text('Credenciais incorretas ou mal formatadas!'),
      findsOneWidget,
    );
    expect(find.byType(PaginaPrincipal), findsNothing);
  });

  testWidgets('opens the home screen after a successful login', (tester) async {
    final users = InMemoryUserRepository([
      const AppUser(
        id: 'u1',
        name: 'Ana',
        email: 'ana@example.com',
        role: UserRole.employee,
      ),
    ]);
    await pumpApp(tester, const PaginaLogin(), users: users);

    await tester.enterText(
      find.byKey(const Key('campo-email')),
      'ana@example.com',
    );
    await tester.enterText(find.byKey(const Key('campo-senha')), 'secret1');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    expect(find.byType(PaginaPrincipal), findsOneWidget);
    expect(find.byType(PaginaLogin), findsNothing);
  });
}
