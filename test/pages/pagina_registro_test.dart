import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_login.dart';
import 'package:inventory_management/pages/pagina_registro.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  Future<void> preencher(
    WidgetTester tester, {
    String email = 'new@example.com',
    String senha = 'secret1',
    String confirma = 'secret1',
    String nome = 'Nova Pessoa',
  }) async {
    await tester.enterText(find.byKey(const Key('campo-email')), email);
    await tester.enterText(find.byKey(const Key('campo-senha')), senha);
    await tester.enterText(
      find.byKey(const Key('campo-confirma-senha')),
      confirma,
    );
    await tester.enterText(find.byKey(const Key('campo-nome')), nome);
  }

  testWidgets('rejects different passwords', (tester) async {
    await pumpApp(tester, const PaginaRegistro());

    await preencher(tester, confirma: 'other');
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.text('As senhas devem ser iguais'), findsWidgets);
  });

  testWidgets('requires a name', (tester) async {
    await pumpApp(tester, const PaginaRegistro());

    await preencher(tester, nome: '');
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.text('Digite o nome'), findsOneWidget);
  });

  testWidgets('creates a pending user and returns to the login screen',
      (tester) async {
    final users = InMemoryUserRepository();
    await pumpApp(tester, const PaginaRegistro(), users: users);

    await preencher(tester);
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.text('Conta criada'), findsOneWidget);
    final created = await users.getById('new-user');
    expect(created?.role, UserRole.pending);
    expect(created?.name, 'Nova Pessoa');

    await tester.tap(find.text('Ok'));
    await tester.pumpAndSettle();
    expect(find.byType(PaginaLogin), findsOneWidget);
  });

  testWidgets('tells the user when the email is already in use',
      (tester) async {
    await pumpApp(tester, const PaginaRegistro());

    await preencher(tester, email: 'taken@example.com');
    await tester.tap(find.text('Cadastrar'));
    await tester.pumpAndSettle();

    expect(find.text('Este e-mail já está sendo utilizado!'), findsOneWidget);
  });
}
