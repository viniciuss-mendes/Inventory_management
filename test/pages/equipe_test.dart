import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_funcionarios.dart';
import 'package:inventory_management/pages/pagina_user.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  const bia = AppUser(
    id: 'u2',
    name: 'Bia',
    email: 'bia@example.com',
    role: UserRole.pending,
  );

  testWidgets('lists pending people first and hides admins', (tester) async {
    await pumpApp(
      tester,
      home: const PaginaFuncionarios(),
      users: InMemoryUserRepository([
        ana,
        bia,
        const AppUser(
          id: 'u3',
          name: 'Caio',
          email: 'caio@example.com',
          role: UserRole.admin,
        ),
      ]),
    );

    expect(
      tester.getTopLeft(find.text('Bia')).dy,
      lessThan(tester.getTopLeft(find.text('Ana Lima')).dy),
    );
    expect(find.text('Caio'), findsNothing);
  });

  testWidgets('shows a message for an unknown user', (tester) async {
    await pumpApp(tester, home: const PaginaUser(userId: 'missing'));

    expect(find.text('Usuário não encontrado'), findsOneWidget);
  });

  testWidgets('approves an employee', (tester) async {
    final users = InMemoryUserRepository([bia]);
    await pumpApp(tester, home: const PaginaUser(userId: 'u2'), users: users);

    FilledButton salvar() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Salvar'));
    expect(salvar().onPressed, isNull);

    await tester.tocar(find.text('Funcionário'));
    expect(salvar().onPressed, isNotNull);
    await tester.tocar(find.text('Salvar'));

    expect((await users.getById('u2'))?.role, UserRole.employee);
  });

  testWidgets('asks before making someone an admin', (tester) async {
    final users = InMemoryUserRepository([bia]);
    await pumpApp(tester, home: const PaginaUser(userId: 'u2'), users: users);

    await tester.tocar(find.text('Administrador'));
    await tester.tocar(find.text('Salvar'));
    expect((await users.getById('u2'))?.role, UserRole.pending);

    await tester.tocar(find.text('Confirmar'));
    expect((await users.getById('u2'))?.role, UserRole.admin);
  });
}
