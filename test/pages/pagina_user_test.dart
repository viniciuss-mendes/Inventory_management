import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_funcionarios.dart';
import 'package:inventory_management/pages/pagina_user.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  const ana = AppUser(
    id: 'u1',
    name: 'Ana',
    email: 'ana@example.com',
    role: UserRole.pending,
  );

  group('PaginaFuncionarios', () {
    testWidgets('lists pending users and employees but not admins',
        (tester) async {
      final users = InMemoryUserRepository([
        ana,
        const AppUser(
          id: 'u2',
          name: 'Bia',
          email: 'bia@example.com',
          role: UserRole.employee,
        ),
        const AppUser(
          id: 'u3',
          name: 'Caio',
          email: 'caio@example.com',
          role: UserRole.admin,
        ),
      ]);
      await pumpApp(tester, const PaginaFuncionarios(), users: users);

      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Bia'), findsOneWidget);
      expect(find.text('Caio'), findsNothing);
    });

    testWidgets('opens the details of a user', (tester) async {
      await pumpApp(
        tester,
        const PaginaFuncionarios(),
        users: InMemoryUserRepository([ana]),
      );

      await tester.tap(find.text('Ana'));
      await tester.pumpAndSettle();

      expect(find.byType(PaginaUser), findsOneWidget);
    });
  });

  group('PaginaUser', () {
    testWidgets('shows a message for an unknown user', (tester) async {
      await pumpApp(tester, const PaginaUser(userId: 'missing'));

      expect(find.text('Usuário não encontrado'), findsOneWidget);
    });

    testWidgets('only enables Salvar after the role changes', (tester) async {
      await pumpApp(
        tester,
        const PaginaUser(userId: 'u1'),
        users: InMemoryUserRepository([ana]),
      );

      ElevatedButton salvar() => tester.widget<ElevatedButton>(
            find.widgetWithText(ElevatedButton, 'Salvar'),
          );
      expect(salvar().onPressed, isNull);

      await tester.tap(find.text('Funcionário'));
      await tester.pumpAndSettle();

      expect(salvar().onPressed, isNotNull);
    });

    testWidgets('saves the new role', (tester) async {
      final users = InMemoryUserRepository([ana]);
      await pumpApp(tester, const PaginaUser(userId: 'u1'), users: users);

      await tester.tap(find.text('Administrador'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar'));
      await tester.pumpAndSettle();

      expect((await users.getById('u1'))?.role, UserRole.admin);
    });
  });
}
