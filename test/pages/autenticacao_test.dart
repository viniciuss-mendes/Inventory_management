import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/app_user.dart';
import 'package:inventory_management/models/user_role.dart';
import 'package:inventory_management/pages/pagina_login.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:inventory_management/repositories/auth_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  Future<void> preencher(
    WidgetTester tester,
    Map<String, String> campos,
  ) async {
    for (final MapEntry(:key, :value) in campos.entries) {
      await tester.enterText(find.byKey(Key(key)), value);
    }
  }

  group('login', () {
    testWidgets('validates the form', (tester) async {
      await pumpApp(tester);

      await tester.tocar(find.text('Entrar'));
      expect(find.text('Digite o e-mail'), findsOneWidget);
      expect(find.text('Digite a senha'), findsOneWidget);

      await preencher(tester, {'campo-email': 'ana'});
      await tester.tocar(find.text('Entrar'));
      expect(find.text('E-mail mal formatado'), findsOneWidget);
    });

    testWidgets('explains wrong credentials', (tester) async {
      await pumpApp(tester);

      await preencher(tester, {
        'campo-email': 'ana@example.com',
        'campo-senha': 'wrong',
      });
      await tester.tocar(find.text('Entrar'));

      expect(find.text('E-mail ou senha incorretos.'), findsOneWidget);
      expect(find.byType(PaginaPrincipal), findsNothing);
    });

    testWidgets('opens the app with valid credentials', (tester) async {
      await pumpApp(tester, users: InMemoryUserRepository([ana]));

      await preencher(tester, {
        'campo-email': 'ana@example.com',
        'campo-senha': FakeAuthRepository.senha,
      });
      await tester.tocar(find.text('Entrar'));

      expect(find.byType(PaginaPrincipal), findsOneWidget);
    });

    testWidgets('shows and hides the password', (tester) async {
      await pumpApp(tester);
      bool oculta() => tester
          .widget<EditableText>(
            find.descendant(
              of: find.byKey(const Key('campo-senha')),
              matching: find.byType(EditableText),
            ),
          )
          .obscureText;

      expect(oculta(), isTrue);
      await tester.tocar(find.byTooltip('Mostrar senha'));
      expect(oculta(), isFalse);
    });
  });

  group('Google', () {
    testWidgets('asks a new user to confirm the name, then waits for approval',
        (tester) async {
      final users = InMemoryUserRepository();
      await pumpApp(tester, users: users);

      await tester.tocar(find.text('Continuar com Google'));
      expect(find.text('Gil Souza'), findsOneWidget);
      await tester.tocar(find.text('Continuar'));

      expect(find.text('Aguardando aprovação'), findsOneWidget);
      final criado = await users.getById('google-user');
      expect(criado?.role, UserRole.pending);
      expect(criado?.email, 'gil@example.com');
    });

    testWidgets('says nothing when the user cancels', (tester) async {
      await pumpApp(
        tester,
        auth: FakeAuthRepository(falhaDoGoogle: AuthFailure.canceled),
      );

      await tester.tocar(find.text('Continuar com Google'));

      expect(find.byType(PaginaLogin), findsOneWidget);
      expect(find.byIcon(Icons.error_outline), findsNothing);
    });

    testWidgets('explains when it is not configured', (tester) async {
      await pumpApp(
        tester,
        auth: FakeAuthRepository(falhaDoGoogle: AuthFailure.notConfigured),
      );

      await tester.tocar(find.text('Continuar com Google'));

      expect(find.text(AuthFailure.notConfigured.mensagem), findsOneWidget);
    });
  });

  testWidgets('sends a password reset to the email already typed',
      (tester) async {
    final auth = FakeAuthRepository();
    await pumpApp(tester, auth: auth);

    await preencher(tester, {'campo-email': 'ana@example.com'});
    await tester.tocar(find.text('Esqueci minha senha'));
    await tester.tocar(find.text('Enviar link'));

    expect(auth.emailDeRecuperacao, 'ana@example.com');
    expect(find.text('Confira seu e-mail'), findsOneWidget);
  });

  group('sign-up', () {
    const validos = {
      'campo-nome': 'Nova Pessoa',
      'campo-email': 'New@Example.com',
      'campo-senha': 'secret1',
      'campo-confirma-senha': 'secret1',
    };

    Future<void> cadastrar(
      WidgetTester tester,
      Map<String, String> campos,
    ) async {
      await tester.tocar(find.text('Criar conta'));
      await preencher(tester, campos);
      await tester.tocar(find.widgetWithText(FilledButton, 'Criar conta'));
    }

    testWidgets('validates the form', (tester) async {
      await pumpApp(tester);

      await cadastrar(tester, {
        ...validos,
        'campo-nome': '',
        'campo-senha': '123',
      });

      expect(find.text('Digite o nome'), findsOneWidget);
      expect(find.text(AuthFailure.weakPassword.mensagem), findsOneWidget);
      expect(find.text('As senhas devem ser iguais'), findsOneWidget);
    });

    testWidgets('creates a pending user, confirms the email, then waits',
        (tester) async {
      final auth = FakeAuthRepository();
      final users = InMemoryUserRepository();
      await pumpApp(tester, auth: auth, users: users);

      await cadastrar(tester, validos);
      expect(find.text('Confirme seu e-mail'), findsOneWidget);
      expect(auth.linksEnviados, 1);

      await tester.tocar(find.text('Já confirmei'));
      expect(find.textContaining('Ainda não confirmado'), findsOneWidget);
      await tester.tocar(find.text('Enviar de novo'));
      expect(auth.linksEnviados, 2);

      auth.linkAberto = true;
      await tester.tocar(find.text('Já confirmei'));

      expect(find.text('Aguardando aprovação'), findsOneWidget);
      final criado = await users.getById('new-user');
      expect(criado?.role, UserRole.pending);
      expect(criado?.name, 'Nova Pessoa');
      expect(criado?.email, 'new@example.com');
    });

    testWidgets('tells when the email is already in use', (tester) async {
      await pumpApp(tester);

      await cadastrar(tester, {...validos, 'campo-email': 'taken@example.com'});

      expect(find.text(AuthFailure.emailInUse.mensagem), findsOneWidget);
    });
  });

  group('session', () {
    testWidgets('a role gives no access before the email is confirmed',
        (tester) async {
      final auth = FakeAuthRepository(
        conta: const AuthUser(id: 'u1', email: 'ana@example.com'),
      );
      await pumpApp(tester, auth: auth, users: InMemoryUserRepository([ana]));
      expect(find.byType(PaginaPrincipal), findsNothing);

      // Opening the link and coming back to the app is enough.
      auth.linkAberto = true;
      for (final estado in [
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(estado);
      }
      await tester.pumpAndSettle();

      expect(find.byType(PaginaPrincipal), findsOneWidget);
    });

    testWidgets('a promotion shows who waits for approval right away',
        (tester) async {
      final users = InMemoryUserRepository([
        ana,
        const AppUser(
          id: 'u2',
          name: 'Bia',
          email: 'bia@example.com',
          role: UserRole.pending,
        ),
      ]);
      await pumpApp(
        tester,
        auth: FakeAuthRepository(conta: FakeAuthRepository.contaAna),
        users: users,
      );
      expect(find.text('1 pessoa aguarda aprovação'), findsNothing);

      await users.updateRole('u1', UserRole.admin);
      await tester.pumpAndSettle();

      expect(find.text('1 pessoa aguarda aprovação'), findsOneWidget);
    });

    testWidgets('is restored, and approval opens the app by itself',
        (tester) async {
      final users = InMemoryUserRepository([
        ana.copyWith(role: UserRole.pending),
      ]);
      await pumpApp(
        tester,
        auth: FakeAuthRepository(conta: FakeAuthRepository.contaAna),
        users: users,
      );
      expect(find.text('Aguardando aprovação'), findsOneWidget);

      await users.updateRole('u1', UserRole.employee);
      await tester.pumpAndSettle();

      expect(find.byType(PaginaPrincipal), findsOneWidget);
    });

    testWidgets('signing out asks first and returns to the login screen',
        (tester) async {
      final auth = FakeAuthRepository(conta: FakeAuthRepository.contaAna);
      await pumpApp(tester, auth: auth, users: InMemoryUserRepository([ana]));

      await tester.tocar(find.text('Conta'));
      await tester.tocar(find.widgetWithText(OutlinedButton, 'Sair'));
      await tester.tocar(find.text('Cancelar'));
      expect(auth.conta, isNotNull);

      await tester.tocar(find.widgetWithText(OutlinedButton, 'Sair'));
      await tester.tocar(find.widgetWithText(TextButton, 'Sair'));

      expect(auth.conta, isNull);
      expect(find.byType(PaginaLogin), findsOneWidget);
    });
  });
}
