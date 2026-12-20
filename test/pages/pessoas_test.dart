import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inventory_management/models/espaco.dart';
import 'package:inventory_management/pages/pagina_pessoas.dart';
import 'package:inventory_management/pages/pagina_principal.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/test_app.dart';

void main() {
  late InMemoryEspacoRepository espacos;
  late List<Mensagem> enviadas;

  setUp(() {
    espacos = InMemoryEspacoRepository([casa]);
    enviadas = [];
  });

  Future<void> abrir(WidgetTester tester, {bool comoBia = false}) => pumpApp(
        tester,
        home: naSessao(
          (s) => PaginaPessoas(sessao: s),
          usuario: comoBia ? bia : ana,
        ),
        espacos: espacos,
        enviadas: enviadas,
      );

  Future<void> convidar(WidgetTester tester, String email) async {
    await tester.tocar(find.text('Convidar'));
    await tester.preencher({'campo-email-do-convite': email});
    await tester.tocar(find.text('Enviar convite'));
  }

  Espaco atual() => espacos.espacos.single;

  testWidgets('an invitation is recorded and goes out by email',
      (tester) async {
    await abrir(tester);

    await tester.tocar(find.text('Convidar'));
    await tester.tocar(find.text('Administrador'));
    await tester.preencher({'campo-email-do-convite': 'Caio@Example.com'});
    await tester.tocar(find.text('Enviar convite'));

    expect(espacos.convites.single.papel, Papel.administrador);
    expect(enviadas.single.para, 'caio@example.com');
    expect(enviadas.single.assunto, contains('Casa da Ana'));
    expect(find.text('Convites abertos'), findsOneWidget);
    expect(find.text('caio@example.com'), findsOneWidget);
  });

  testWidgets('explains why someone cannot be invited', (tester) async {
    await abrir(tester);

    await convidar(tester, 'bia@example.com');
    expect(find.text(FalhaDeConvite.jaParticipa.mensagem), findsOneWidget);
    await tester.preencher({'campo-email-do-convite': 'caio'});
    await tester.tocar(find.text('Enviar convite'));
    expect(find.text('E-mail mal formatado'), findsOneWidget);
    expect(enviadas, isEmpty);
  });

  testWidgets('an open invitation can be sent again, copied and cancelled',
      (tester) async {
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (chamada) async {
        if (chamada.method == 'Clipboard.setData') {
          copiado = (chamada.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    await abrir(tester);
    await convidar(tester, 'caio@example.com');
    Future<void> opcao(String nome) async {
      await tester.tocar(
        find.byTooltip('Opções do convite para caio@example.com'),
      );
      await tester.tocar(find.text(nome));
    }

    await opcao('Enviar de novo');
    expect(enviadas, hasLength(2));
    await opcao('Copiar convite');
    expect(copiado, contains('caio@example.com'));
    await opcao('Cancelar convite');
    expect(espacos.convites, isEmpty);
    expect(find.text('Convites abertos'), findsNothing);
  });

  testWidgets('the owner changes roles and removes people', (tester) async {
    await abrir(tester);
    expect(find.byTooltip('Opções de Ana Lima'), findsNothing);

    await tester.tocar(find.byTooltip('Opções de Bia Reis'));
    await tester.tocar(find.text('Tornar administrador'));
    expect(atual().membro('u2')?.papel, Papel.administrador);

    await tester.tocar(find.byTooltip('Opções de Bia Reis'));
    await tester.tocar(find.text('Remover'));
    await tester.tocar(find.text('Remover').last);
    expect(atual().membro('u2'), isNull);
    expect(find.text('Bia Reis'), findsNothing);
  });

  testWidgets('participants only see people, and may leave', (tester) async {
    await abrir(tester, comoBia: true);
    expect(find.text('Convidar'), findsNothing);
    expect(find.byTooltip('Mudar o nome do espaço'), findsNothing);

    await tester.tocar(find.byTooltip('Opções de Bia Reis'));
    await tester.tocar(find.text('Sair deste espaço'));
    await tester.tocar(find.text('Sair'));
    expect(atual().membros.single.id, 'u1');
  });

  testWidgets('a space can be renamed', (tester) async {
    await abrir(tester);

    await tester.tocar(find.byTooltip('Mudar o nome do espaço'));
    await tester.enterText(find.byType(TextField), ' Sítio ');
    await tester.tocar(find.text('Salvar'));

    expect(atual().nome, 'Sítio');
  });

  group('someone invited', () {
    Future<void> entrarConvidada(WidgetTester tester) async {
      espacos = InMemoryEspacoRepository([
        casa.copyWith(membros: [ana.comoMembro(Papel.dono)]),
      ]);
      await espacos.convidar(
        espaco: atual(),
        email: bia.email,
        papel: Papel.participante,
        autor: ana,
      );
      await pumpApp(
        tester,
        auth: FakeAuthRepository(conta: FakeAuthRepository.contaBia),
        users: InMemoryUserRepository([bia]),
        espacos: espacos,
      );
    }

    testWidgets('accepts and lands in the shared space', (tester) async {
      await entrarConvidada(tester);
      expect(find.text('Convite para Casa da Ana'), findsOneWidget);

      await tester.tocar(find.text('Aceitar convite'));

      expect(find.byType(PaginaPrincipal), findsOneWidget);
      expect(find.text('Casa da Ana'), findsOneWidget);
      expect(atual().membro('u2')?.papel, Papel.participante);
    });

    testWidgets('may decline and start a space instead', (tester) async {
      await entrarConvidada(tester);

      await tester.tocar(find.text('Recusar'));

      expect(find.text('Convite para Casa da Ana'), findsNothing);
      expect(find.text('O que você quer organizar?'), findsOneWidget);
      expect(atual().membros, hasLength(1));
    });

    testWidgets('is told when the invitation was cancelled', (tester) async {
      await entrarConvidada(tester);
      final convite = espacos.convites.single;

      await espacos.descartar(convite);
      expect(
        () => espacos.aceitar(convite, bia),
        throwsA(isA<ConviteException>()),
      );
    });
  });

  testWidgets('switches between spaces and creates another', (tester) async {
    espacos = InMemoryEspacoRepository([casa, loja]);
    await pumpApp(
      tester,
      auth: FakeAuthRepository(conta: FakeAuthRepository.contaAna),
      users: InMemoryUserRepository([ana]),
      espacos: espacos,
    );
    expect(find.text('Casa da Ana'), findsOneWidget);

    await tester.tocar(find.byTooltip('Trocar de espaço'));
    await tester.tocar(find.text('Loja da Ana'));
    expect(find.text('Loja da Ana'), findsOneWidget);
    expect(find.text('Produtos'), findsOneWidget);

    await tester.tocar(find.byTooltip('Trocar de espaço'));
    await tester.tocar(find.text('Criar outro espaço'));
    await tester.preencher({'campo-nome-do-espaco': 'Sítio'});
    await tester.tocar(find.text('Começar'));
    expect(find.text('Sítio'), findsOneWidget);
    expect(find.byType(PaginaPrincipal), findsOneWidget);
  });
}
